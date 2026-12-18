"""Read Calapres orders and report shipping checks without writing to any service."""

import argparse
import json
import os
import re
from urllib.error import HTTPError, URLError
from urllib.request import Request, build_opener

from fastlo_testing import ADDRESS_ATTRIBUTE, NoRedirect
from shopify_pilot import API_VERSION, READY_TAG

SHOP = "unywbe-ub.myshopify.com"
DIGITS = str.maketrans("٠١٢٣٤٥٦٧٨٩۰۱۲۳۴۵۶۷۸۹", "01234567890123456789")
CODE = re.compile(r"(?<!\w)([A-Za-z]{4})[ \t-]?([0-9]{4})(?!\w)")
PHONE = re.compile(r"(?:\+?966|0)5[0-9]{8}")
ONWAN_ADDRESS_ATTRIBUTE = "national_address_short"
ONWAN_VERIFIED = "onwan-address-verified"
QUERY = """
query CalapresShippingMonitor($count: Int!) {
  shop { myshopifyDomain }
  orders(first: $count, sortKey: UPDATED_AT, reverse: true) {
    nodes {
      name test tags cancelledAt requiresShipping displayFulfillmentStatus
      shippingAddress { name phone address1 address2 }
      customAttributes { key value }
    }
  }
}
"""


def normalize(value):
    return (value or "").strip().translate(DIGITS)


def short_address(order):
    address = order.get("shippingAddress") or {}
    allowed = {ADDRESS_ATTRIBUTE}
    if ONWAN_VERIFIED in order["tags"]:
        allowed.add(ONWAN_ADDRESS_ATTRIBUTE)
    dedicated = [normalize(a["value"]).upper() for a in order["customAttributes"]
                 if a["key"] in allowed]
    # Checkout no longer writes a cart attribute. Never join fragments across
    # lines or silently discard a conflicting code from an older cart.
    embedded = {
        letters.upper() + digits
        for field in ("address1", "address2")
        for letters, digits in CODE.findall(normalize(address.get(field)))
    }
    present = set(dedicated) | embedded
    if len(present) > 1:
        return "conflicting", None
    if dedicated and all(re.fullmatch(r"[A-Z]{4}[0-9]{4}", code) for code in dedicated):
        return "dedicated", dedicated[0]
    if dedicated:
        return "dedicated_invalid", None
    if embedded:
        return "checkout", next(iter(embedded))
    return "missing", None


def evaluate(order, ready=None):
    address = order.get("shippingAddress") or {}
    code_status, _ = short_address(order)
    has_name = bool(normalize(address.get("name")))
    phone = re.sub(r"[\s()-]", "", normalize(address.get("phone")))
    has_phone = bool(PHONE.fullmatch(phone))
    if ready is None:
        ready = READY_TAG in order["tags"]
    reasons = []
    if order["test"] or order["cancelledAt"] or not order["requiresShipping"]:
        reasons.append("excluded_order")
    if order["displayFulfillmentStatus"] != "UNFULFILLED":
        reasons.append("not_unfulfilled")
    if not has_name:
        reasons.append("shipping_name_missing")
    if not has_phone:
        reasons.append("shipping_mobile_missing_or_invalid")
    # A candidate still needs independent destination evidence inside ship_order.
    if code_status not in {"dedicated", "checkout"}:
        reasons.append("short_address_" + code_status)
    if not ready:
        reasons.append("waiting_for_readiness")
    return {
        "order": order["name"],
        "shipping_name_present": has_name,
        "shipping_mobile_format_valid": has_phone,
        "short_address_field": code_status,
        "ready_tag": ready,
        "review_reasons": reasons,
    }


def fetch_recent(token, count):
    url = f"https://{SHOP}/admin/api/{API_VERSION}/graphql.json"
    data = json.dumps({"query": QUERY, "variables": {"count": count}}).encode()
    request = Request(url, data=data, headers={
        "X-Shopify-Access-Token": token, "Content-Type": "application/json",
    })
    try:
        with build_opener(NoRedirect()).open(request, timeout=25) as response:
            payload = json.load(response)
    except HTTPError as exc:
        raise SystemExit(f"Shopify read failed (HTTP {exc.code}).") from None
    except URLError:
        raise SystemExit("Shopify could not be reached.") from None
    if payload.get("errors") or not payload.get("data"):
        raise SystemExit("Shopify rejected the monitoring query or blocked required fields.")
    result = payload["data"]
    if result["shop"]["myshopifyDomain"] != SHOP:
        raise SystemExit("Shopify returned an unexpected store.")
    return result["orders"]["nodes"]


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--count", type=int, choices=range(1, 51), default=10,
                        metavar="1-50")
    args = parser.parse_args()
    token = os.environ.get("CALAPRES_SHOPIFY_MONITOR_TOKEN", "").strip()
    if not token:
        parser.error("A Calapres Shopify read-only token is required.")
    print(json.dumps([evaluate(order) for order in fetch_recent(token, args.count)],
                     ensure_ascii=False, indent=2))


if __name__ == "__main__":
    main()
