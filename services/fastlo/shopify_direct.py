"""Process one explicitly routed, ready Calapres shipment through Fastlo."""

import argparse
import fcntl
from hashlib import sha256
from http.client import HTTPException
from datetime import datetime, timezone
import json
import os
from pathlib import Path
import re
from time import time
import unicodedata
from urllib.error import HTTPError
from urllib.parse import urlencode
from urllib.request import Request, build_opener

from fastlo_testing import NoRedirect, _json_post, _save_label
from shopify_monitor import CODE, PHONE, SHOP, evaluate, normalize, short_address
from shopify_pilot import Shopify, has_tracking

DIRECT_TAG = "FASTLO-DIRECT"
READY_STAGE = "جاهز للتوصيل"
SPL_LOOKUP = ("https://apina.address.gov.sa/NationalAddress/"
              "NationalAddressByShortAddress/NationalAddressByShortAddress")
QUERY = """
query DirectFastloOrder($id: ID!) {
  shop { myshopifyDomain }
  order(id: $id) {
    id name createdAt updatedAt test tags cancelledAt requiresShipping displayFulfillmentStatus
    fullyPaid
    productionStage: metafield(namespace: "calapres", key: "production_stage") { value }
    shippingAddress { name phone countryCodeV2 address1 address2 city zip }
    customAttributes { key value }
    fulfillmentOrders(first: 2) { nodes { id status supportedActions { action } } }
    fulfillments(first: 10) { id status trackingInfo(first: 10) { company number } }
  }
}
"""
READY_ORDERS_QUERY = """
query DirectFastloReadyOrders($after: String) {
  shop { myshopifyDomain }
  orders(first: 50, after: $after, query: "status:open fulfillment_status:unfulfilled") {
    pageInfo { hasNextPage endCursor }
    nodes {
      id
      productionStage: metafield(namespace: "calapres", key: "production_stage") { value }
    }
  }
}
"""


def ready_to_ship(order):
    return (order.get("productionStage") or {}).get("value") == READY_STAGE


class CalapresShopify(Shopify):
    shop_domain = SHOP

    def ready_order_ids(self):
        after = None
        while True:
            data = self.graphql(READY_ORDERS_QUERY, {"after": after})
            if data["shop"]["myshopifyDomain"] != SHOP:
                raise RuntimeError("Unexpected Shopify store.")
            orders = data["orders"]
            yield from (order["id"] for order in orders["nodes"] if ready_to_ship(order))
            page = orders["pageInfo"]
            if not page["hasNextPage"]:
                return
            after = page["endCursor"]

    def read(self, order_id):
        data = self.graphql(QUERY, {"id": order_id})
        if data["shop"]["myshopifyDomain"] != SHOP:
            raise RuntimeError("Unexpected Shopify store.")
        order = data["order"]
        if not order or order["id"] != order_id:
            raise RuntimeError("The specified order was not found in Calapres.")
        return order


def evaluate_route(order, exclusive_fastlo=False):
    ready = ready_to_ship(order)
    status = evaluate(order, ready=ready)
    reasons = status["review_reasons"]
    status.pop("ready_tag")
    status["ready_to_ship"] = ready
    if not exclusive_fastlo and DIRECT_TAG not in order["tags"]:
        reasons.append("direct_route_not_confirmed")
    if not order["fullyPaid"]:
        reasons.append("not_prepaid")
    if (order.get("shippingAddress") or {}).get("countryCodeV2") != "SA":
        reasons.append("not_saudi_shipping")
    candidates = order["fulfillmentOrders"]["nodes"]
    candidate = candidates[0] if len(candidates) == 1 else None
    if (not candidate or candidate["status"] != "OPEN"
            or not any(a["action"] == "CREATE_FULFILLMENT" for a in candidate["supportedActions"])
            or order["fulfillments"]):
        reasons.append("shopify_fulfillment_unavailable")
    return status, candidate


def fastlo_request(order, reference):
    address = order["shippingAddress"]
    mobile = re.sub(r"[\s()-]", "", normalize(address["phone"]))
    if not PHONE.fullmatch(mobile):
        raise ValueError("Invalid shipping phone.")
    code_status, code = short_address(order)
    if not code:
        raise ValueError("Invalid short address: " + code_status)
    return {"request": {
        "sender_address": {"use_default_address": 1},
        "receiver_address": {
            "receiver_name": normalize(address["name"]),
            "receiver_mobile1": "0" + mobile[-9:],
            "receiver_short_address_code": code,
        },
        "shipment_data": {
            "collect_cash_amount": 0,
            "number_of_pieces": 1,
            "content_description": "Calapres order",
            "reference": reference,
        },
    }}


def _text(value):
    """Normalize typography only. Never guess similar street names or city aliases."""
    if not isinstance(value, str):
        return ""
    text = unicodedata.normalize("NFC", normalize(value)).casefold()
    return re.sub(r"\s*[,،]\s*", ",", " ".join(text.split()))


def _digits(value):
    if type(value) is int:
        return str(value)
    return _text(value)


def _address_matches(order, code, address, building, city):
    shipping = order["shippingAddress"]
    _, chosen = short_address(order)
    if chosen != code:
        return False
    lines = [_text(shipping.get(k)) for k in ("address1", "address2")]
    entered = [line for line in lines if line]
    city_input = _text(shipping.get("city"))
    zip_input = _text(shipping.get("zip"))
    postcode = _digits(address.get("PostCode"))
    if city_input and city_input != city:
        return False
    if zip_input and (not re.fullmatch(r"[0-9]{5}", postcode) or zip_input != postcode):
        return False
    # A code typed directly at checkout is itself the destination. A code stored
    # in cart attributes alone cannot override a subsequently edited address.
    if entered and all(CODE.fullmatch(line) for line in entered):
        return True
    street = _text(address.get("Street"))
    district = _text(address.get("District"))
    if not (street and district and city_input and zip_input):
        return False
    expected = f"{building} {street},{district}"
    # A separate line containing the same code is harmless. Any other
    # unexplained address text requires review before code-only dispatch.
    detailed = [line for line in entered if not CODE.fullmatch(line)]
    return detailed == [expected]


def spl_lookup(code, key, order=None, validated=None, *, retry_policy=None):
    if not key:
        return "spl_key_missing"
    if not isinstance(code, str) or not re.fullmatch(r"[A-Z]{4}[0-9]{4}", code):
        return "spl_address_mismatch"
    query = urlencode({"format": "json", "language": "A", "encode": "utf8", "shortaddress": code})
    request = Request(f"{SPL_LOOKUP}?{query}", headers={
        "Accept": "application/json",
        "api_key": key,
    })
    try:
        with build_opener(NoRedirect()).open(request, timeout=8) as response:
            result = json.load(response)
    except HTTPError as error:
        # Azure APIM uses 403 with a retry interval when a quota is exhausted.
        # No other denial may unlock the gate without a credential change.
        if error.code in (403, 429, 503):
            interval = str((error.headers or {}).get("Retry-After", "")).strip()
            if re.fullmatch(r"[0-9]{1,9}", interval):
                if retry_policy is not None:
                    retry_policy["seconds"] = int(interval)
                if error.code == 403:
                    return "spl_rate_limited"
        if error.code in (401, 403):
            return "spl_access_denied"
        if error.code in (400, 422):
            return "spl_request_rejected"
        if error.code == 429:
            return "spl_rate_limited"
        return "spl_unavailable"
    except (OSError, ValueError, HTTPException):
        return "spl_unavailable"
    if not isinstance(result, dict):
        return "spl_unconfirmed_response"
    addresses = result.get("Addresses")
    if result.get("success") is True and addresses == [] and str(result.get("totalSearchResults")) == "0":
        return "spl_address_not_found"
    if (result.get("success") is not True or not isinstance(addresses, list)
            or len(addresses) != 1 or str(result.get("totalSearchResults")) != "1"):
        return "spl_unconfirmed_response"
    address = addresses[0]
    if not isinstance(address, dict):
        return "spl_unconfirmed_response"
    echoes = [_text(address[k]).upper() for k in ("ShortAddress", "ShortAddressCode")
              if k in address]
    building = _digits(address.get("BuildingNumber"))
    city = _text(address.get("City"))
    if not re.fullmatch(r"[0-9]{4}", building) or not city:
        return "spl_unconfirmed_response"
    if building != code[-4:] or any(echo != code for echo in echoes):
        return "spl_address_mismatch"
    if not echoes and not (_text(address.get("Street")) and _text(address.get("District"))
                           and re.fullmatch(r"[0-9]{5}", _digits(address.get("PostCode")))):
        return "spl_unconfirmed_response"
    if order is not None and not _address_matches(order, code, address, building, city):
        return "spl_address_mismatch"
    if validated is not None:
        validated.update(address)
    return "spl_verified"


def _save_hold(path, state):
    temporary = path.with_suffix(".tmp")
    temporary.write_text(json.dumps(state), encoding="utf-8")
    temporary.replace(path)


def spl_dispatch_check(code, key, hold_path, order=None):
    if not key:
        return "spl_key_missing"
    # A corrected address invalidates its old hold, even if the code is unchanged.
    shipping = (order or {}).get("shippingAddress") or {}
    fields = [_text(shipping.get(k)) for k in ("address1", "address2", "city", "zip")]
    digest = sha256(json.dumps([key, code, fields]).encode()).hexdigest()
    if hold_path.is_file():
        hold = json.loads(hold_path.read_text(encoding="utf-8"))
        if hold["lookup"] == digest and (hold.get("retry_at") is None or time() < hold["retry_at"]):
            return hold["reason"]
    result = limited_lookup(hold_path.parent, code, key, order=order)
    if result == "spl_unconfirmed_response":
        _save_hold(hold_path, {"lookup": digest, "reason": result, "retry_at": time() + 3600})
    if result in ("spl_address_not_found", "spl_address_mismatch", "spl_request_rejected"):
        _save_hold(hold_path, {"lookup": digest, "reason": result})
    return result


def limited_lookup(directory, code, key, *, order=None, validated=None, visitor=None):
    """Share SPL's 5s cooldown across storefront and dispatch on the same host."""
    gate = directory / ".spl-gate.json"
    key_id = sha256(key.encode()).hexdigest()
    with gate.with_suffix(".lock").open("a") as lock:
        try:
            fcntl.flock(lock, fcntl.LOCK_EX | (fcntl.LOCK_NB if order is None else 0))
        except BlockingIOError:
            return "spl_cooldown"
        state = json.loads(gate.read_text()) if gate.is_file() else {}
        if state.get("key_id") != key_id:
            state = {}
        if state and (state["retry_at"] is None or time() < state["retry_at"]):
            return state["reason"]
        month = datetime.fromtimestamp(time(), timezone.utc).strftime("%Y-%m")
        if state.get("month") != month:
            state.update(month=month, calls=0, previews=0, visitors={})
        if state["calls"] >= 100:
            return "spl_rate_limited"
        if order is None:
            # Reserve capacity for final independent pre-shipment validation.
            if not visitor or state["previews"] >= 50:
                return "spl_rate_limited"
            bucket = state["visitors"].get(visitor, [])
            bucket = [ts for ts in bucket if time() - ts < 3600]
            if len(bucket) >= 5:
                return "spl_rate_limited"
            state["visitors"][visitor] = bucket + [time()]
            state["previews"] += 1
        state["calls"] += 1
        state.update(key_id=key_id, retry_at=time() + 5, reason="spl_cooldown")
        _save_hold(gate, state)
        retry_policy = {}
        result = spl_lookup(code, key, order, validated, retry_policy=retry_policy)
        cooldown = dict(state, retry_at=time() + 5, failures=0)
        if result == "spl_access_denied":
            cooldown.update(reason=result, retry_at=None)
        elif result in ("spl_rate_limited", "spl_unavailable"):
            attempts = state.get("failures", 0) + 1
            delay = (300, 3600, 86400)[min(attempts - 1, 2)]
            delay = max(delay, retry_policy.get("seconds", 0))
            cooldown.update(reason=result, retry_at=time() + delay, failures=attempts)
        _save_hold(gate, cooldown)
        return result


def ship_order(shopify, order_id, fastlo_key, output, exclusive_fastlo=False, spl_key=None,
               *, onwan=None):
    reference = "CAL-DIRECT-" + order_id.rsplit("/", 1)[1]
    output.mkdir(parents=True, exist_ok=True, mode=0o700)
    receipt_path = output / (reference + ".json")
    with (output / (reference + ".lock")).open("a") as lock:
        fcntl.flock(lock, fcntl.LOCK_EX)
        order = shopify.read(order_id)
        status, candidate = evaluate_route(order, exclusive_fastlo=exclusive_fastlo)
        existing = json.loads(receipt_path.read_text()) if receipt_path.exists() else {}
        tracking = existing.get("tracking")
        if tracking and has_tracking(order, tracking):
            return {"outcome": "already_recorded", "tracking": tracking}
        if existing:
            return {"outcome": "reconcile_existing_attempt", "tracking": tracking}
        if status["review_reasons"]:
            return dict(status, outcome="held")
        payload = fastlo_request(order, reference)
        code = payload["request"]["receiver_address"]["receiver_short_address_code"]
        verified_destination = dict(order["shippingAddress"])
        verified_fulfillment = candidate["id"]
        if onwan is not None:
            from onwan_evidence import dispatch_check
            address_check = dispatch_check(shopify, order, onwan)
            verified = address_check == "onwan_record_matched"
        else:
            address_check = spl_dispatch_check(code, spl_key, output / (reference + ".spl.json"), order)
            verified = address_check == "spl_verified"
        if not verified:
            return dict(status, outcome="held", review_reasons=[address_check])
        # Verify the order is still eligible immediately before the carrier request.
        current = shopify.read(order_id)
        current_status, candidate = evaluate_route(current, exclusive_fastlo=exclusive_fastlo)
        if current_status["review_reasons"]:
            return dict(current_status, outcome="held")
        if (onwan is not None and (current.get("updatedAt") != order["updatedAt"]
                                  or current["tags"] != order["tags"]
                                  or current["customAttributes"] != order["customAttributes"])):
            return dict(current_status, outcome="held", review_reasons=["order_evidence_changed"])
        if (candidate["id"] != verified_fulfillment
                or current["shippingAddress"] != verified_destination
                or short_address(current)[1] != code):
            return dict(current_status, outcome="held", review_reasons=["order_changed_during_verification"])
        # Preserve an attempt even if the carrier accepts the request and the response is lost.
        with receipt_path.open("x", encoding="utf-8") as receipt:
            json.dump({"reference": reference, "outcome": "carrier_attempt_started"}, receipt)
            receipt.flush()
            os.fsync(receipt.fileno())
        opener = build_opener(NoRedirect())
        response = _json_post(opener, "add_shipment", payload, fastlo_key)
        details = response.get("output") or {}
        tracking = str(details.get("tracknumber", ""))
        if str(response.get("status_code")) != "200" or not tracking.isdecimal():
            return {"outcome": "carrier_response_requires_review", "reference": reference}
        accepted = {"reference": reference, "tracking": tracking, "outcome": "carrier_accepted",
                    "address_check": address_check}
        temporary_path = receipt_path.with_suffix(".tmp")
        with temporary_path.open("x", encoding="utf-8") as receipt:
            json.dump(accepted, receipt)
            receipt.flush()
            os.fsync(receipt.fileno())
        temporary_path.replace(receipt_path)
        label_path = output / (reference + ".pdf")
        try:
            _save_label(opener, details.get("waybill_url"), label_path)
        except OSError:
            pass
        shopify.record(candidate["id"], tracking)
        if not has_tracking(shopify.read(order_id), tracking):
            raise RuntimeError("Fastlo accepted the shipment; verify tracking before any retry.")
        return dict(accepted, outcome="tracking_verified", label_saved=label_path.is_file())


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("order", nargs="?", help="Numeric Shopify production order ID")
    parser.add_argument("--scan-ready", action="store_true",
                        help="Find open orders at the Ready for delivery production stage.")
    parser.add_argument("--credentials", type=Path, required=True)
    parser.add_argument("--output", type=Path)
    parser.add_argument("--ship", action="store_true",
                        help="Issue a real one-piece label after confirming the Fastlo sender and exclusive routing.")
    args = parser.parse_args()
    if args.scan_ready == bool(args.order):
        parser.error("Supply either an order ID or --scan-ready.")
    if args.order and not re.fullmatch(r"[0-9]{1,20}", args.order):
        parser.error("Use a Shopify numeric order ID.")
    if args.ship and not args.output:
        parser.error("--ship requires a persistent --output directory for shipment receipts.")

    def credential(name):
        return (args.credentials / name).read_text(encoding="utf-8-sig").strip()

    shopify = CalapresShopify(credential("shopify-client"), credential("shopify-secret"))
    order_ids = shopify.ready_order_ids() if args.scan_ready else ("gid://shopify/Order/" + args.order,)
    fastlo_key = credential("fastlo-key") if args.ship else None
    spl_key_path = args.credentials / "spl-key"
    spl_key = credential("spl-key") if args.ship and spl_key_path.is_file() else None
    for order_id in order_ids:
        if args.ship:
            result = ship_order(shopify, order_id, fastlo_key, args.output, spl_key=spl_key)
        else:
            result, _ = evaluate_route(shopify.read(order_id))
        print(json.dumps(result, ensure_ascii=False))


if __name__ == "__main__":
    main()
