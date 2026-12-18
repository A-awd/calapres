"""Read-only Shopify provenance check for an Onwan-written destination.

Never use the tag or a customer-controlled order attribute by itself. Reject
unfamiliar timeline representations rather than infer a missing component.
"""
from datetime import datetime, timedelta, timezone
import json
import re

from shopify_monitor import ONWAN_ADDRESS_ATTRIBUTE, ONWAN_VERIFIED, SHOP, short_address


PROOF_QUERY = """
query CalapresAddressEvidence($id: ID!) {
  shop { myshopifyDomain }
  order(id: $id) {
    id updatedAt
    events(first: 50, reverse: true) {
      nodes {
        createdAt attributeToApp attributeToUser appTitle
        ... on BasicEvent { action arguments additionalContent }
      }
    }
  }
}
"""
TITLE = "Onwan: Saudi National Address"


def _matches_change(event, expected):
    body = json.loads(event["additionalContent"])["root_component"]
    groups = body["content"]
    if len(groups) != 1 or groups[0]["type"] != "key_value_list":
        return False
    seen = set()
    for item in groups[0]["content"]:
        if item["type"] != "key_value_pair":
            return False
        label, = item["key"]
        value, = item["value"]
        key = label["content"]
        if key in seen or label["type"] != "text" or value["type"] != "text":
            return False
        seen.add(key)
        if key not in expected:
            return False
        text = value["content"]
        if text.startswith("added "):
            new = text[6:]
        elif text.startswith("updated from ") and text.count(" to ") == 1:
            new = text.split(" to ", 1)[1]
        else:
            return False
        if new != expected[key] and not (key == 'City' and new.casefold() == expected[key].casefold()):
            return False
    return seen == set(expected)


def check(order, events, app_id):
    """No network calls, writes or shipping decisions. No personal data in results."""
    try:
        return _check(order, events, app_id)
    except (KeyError, TypeError, ValueError, AttributeError, IndexError, OverflowError):
        return "unrecognized_address_evidence"


def _check(order, events, app_id):
    if type(app_id) is not int or app_id <= 0 or ONWAN_VERIFIED not in order["tags"]:
        return "no_verification"
    status, code = short_address(order)
    attrs = [a["value"] for a in order["customAttributes"] if a["key"] == ONWAN_ADDRESS_ATTRIBUTE]
    if status != "dedicated" or not code or attrs != [code]:
        return "unverified_code"
    address = order["shippingAddress"]
    fields = {k: address[k.lower()] for k in ("Address1", "Address2", "City", "Zip")}
    if (address["countryCodeV2"] != "SA"
            or not re.fullmatch(re.escape(code[-4:]) + r" \S.*", fields["Address1"])
            or not re.fullmatch(re.escape(code) + r", \S.*", fields["Address2"])
            or not fields["City"].strip()
            or not re.fullmatch(r"[0-9]{5}", fields["Zip"])):
        return "incomplete_address"
    pair = {}
    for event in events:
        action = event.get("action")
        if action not in ("changed", "note_attributes_changed"):
            continue
        if (event["attributeToApp"] is not True or event["attributeToUser"] is not False
                or event["appTitle"] != TITLE or action in pair):
            return "unattributed_or_later_edit"
        args = event["arguments"]
        if action == "changed":
            if args != ["api_client_id", app_id] or not _matches_change(event, fields):
                return "address_evidence_mismatch"
        else:
            if args != [[ONWAN_ADDRESS_ATTRIBUTE], [], [], "api_client_id", app_id]:
                return "code_evidence_mismatch"
        pair[action] = datetime.fromisoformat(event["createdAt"].replace("Z", "+00:00"))
        if len(pair) == 2:
            if abs((pair["changed"] - pair["note_attributes_changed"]).total_seconds()) > 5:
                return "separate_edits"
            return "onwan_record_matched"
    return "missing_verification_events"


def read_evidence(shopify, order, app_id):
    """Require the same Shopify order version, without storing the timeline."""
    result = shopify.graphql(PROOF_QUERY, {"id": order["id"]})
    snapshot = result.get("order") or {}
    if (result["shop"]["myshopifyDomain"] != SHOP
            or not order.get("updatedAt")
            or snapshot.get("id") != order["id"]
            or snapshot.get("updatedAt") != order["updatedAt"]):
        return "order_version_mismatch"
    return check(order, snapshot["events"]["nodes"], app_id)


# The provider also pauses at its own quota. Count in chronological order so
# a later order cannot displace an earlier one. Query only when ready to ship.
MONTH_QUERY = """
query CalapresFreeOrders($query: String!, $after: String) {
  shop { myshopifyDomain }
  orders(first: 50, sortKey: CREATED_AT, after: $after, query: $query) {
    nodes { id createdAt shippingAddress { countryCodeV2 } }
    pageInfo { hasNextPage endCursor }
  }
}
"""


def _utc(value):
    instant = datetime.fromisoformat(value.replace("Z", "+00:00"))
    if instant.tzinfo is None:
        raise ValueError("Timezone required")
    return instant.astimezone(timezone.utc)


def within_free_limit(shopify, order, policy):
    riyadh = timezone(timedelta(hours=3))
    start = _utc(order["createdAt"]).astimezone(riyadh).replace(
        day=1, hour=0, minute=0, second=0, microsecond=0).astimezone(timezone.utc)
    activation = _utc(policy["approved_from"])
    # The app can count previous imports against the activation month's quota.
    # Use whichever count is more conservative, without adding those orders twice.
    initial = policy["initial_usage"]
    if type(initial) is not int or not 0 <= initial <= 25:
        return False
    query = "created_at:>='" + start.strftime("%Y-%m-%dT%H:%M:%SZ") + "'"
    after = None
    count = 0
    after_activation = 0
    for _ in range(10):
        data = shopify.graphql(MONTH_QUERY, {"query": query, "after": after})
        if data["shop"]["myshopifyDomain"] != SHOP:
            return False
        orders = data["orders"]
        for node in orders["nodes"]:
            if _utc(node["createdAt"]) < start:
                return False
            if (node.get("shippingAddress") or {}).get("countryCodeV2") == "SA":
                count += 1
                if _utc(node["createdAt"]) >= activation:
                    after_activation += 1
                if count > 25 or (start <= activation and after_activation + initial > 25):
                    return False
                if node["id"] == order["id"]:
                    return node["createdAt"] == order["createdAt"]
        page = orders["pageInfo"]
        if not page["hasNextPage"] or not page["endCursor"]:
            return False
        after = page["endCursor"]
    return False


def dispatch_check(shopify, order, policy):
    try:
        if _utc(order["createdAt"]) < _utc(policy["approved_from"]):
            return "before_onwan_activation"
        if ONWAN_VERIFIED not in order["tags"]:
            return "no_verification"
        result = read_evidence(shopify, order, policy["app_id"])
        if result != "onwan_record_matched":
            return result
        if not within_free_limit(shopify, order, policy):
            return "free_allowance_unconfirmed"
        return result
    except (OSError, RuntimeError, ValueError, KeyError, TypeError, AttributeError, OverflowError):
        return "verification_unavailable"
