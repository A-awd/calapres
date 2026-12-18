"""Offline destination proof fixtures. No store, carrier, or messaging access."""
import json
from unittest import TestCase
from unittest.mock import Mock

import onwan_evidence as evidence
from test_checkout import sample


APP = 21
TIME = "2026-12-18T12:00:00Z"


def fixture():
    order = sample()
    order.update(id="gid://shopify/Order/123", createdAt=TIME, updatedAt=TIME,
                 tags=["onwan-address-verified"],
                 customAttributes=[dict(key="national_address_short", value="ABCD1234")])
    order["shippingAddress"].update(address1="1234 Sample Street", address2="ABCD1234, Sample District",
                                    city="Riyadh", zip="12345")
    fields = {"Address1": "1234 Sample Street", "Address2": "ABCD1234, Sample District",
              "Zip": "12345", "City": "RIYADH"}
    def item(key, value):
        return dict(type="key_value_pair", key=[dict(type="text", content=key)],
                    value=[dict(type="text", content=value)])
    content = [item(k, ("updated from Test to " if k == "City" else "added ") + v)
               for k, v in fields.items()]
    body = dict(root_component=dict(content=[dict(type="key_value_list", content=content)]))
    identity = dict(appTitle=evidence.TITLE, attributeToApp=True, attributeToUser=False, createdAt=TIME)
    events = [dict(identity, action="note_attributes_changed",
                   arguments=[["national_address_short"], [], [], "api_client_id", APP]),
              dict(identity, action="changed", arguments=["api_client_id", APP],
                   additionalContent=json.dumps(body))]
    return order, events


class Proof(TestCase):
    def test_record(self):
        order, events = fixture()
        self.assertEqual(evidence.check(order, events, APP), "onwan_record_matched")

    def test_tag_and_attributes_alone_insufficient(self):
        order, events = fixture()
        for history in ([], events[:1], events[1:], [None]):
            self.assertNotEqual(evidence.check(order, history, APP), "onwan_record_matched")

    def test_forged_or_stale(self):
        for change in (dict(attributeToApp=False), dict(attributeToUser=True), dict(appTitle="Other"),
                       dict(arguments=["api_client_id", APP+1]), dict(createdAt="2026-12-18T12:01:00Z"),
                       dict(additionalContent="not json"), dict(additionalContent="{}")):
            order, events = fixture()
            events[1].update(change)
            self.assertNotEqual(evidence.check(order, events, APP), "onwan_record_matched")
        order, events = fixture()
        events.insert(0, dict(action="changed", attributeToApp=False))
        self.assertNotEqual(evidence.check(order, events, APP), "onwan_record_matched")

    def test_each_field(self):
        for key, value in (("address1", "1234 Other"), ("city", "Other"), ("zip", "54321"),
                           ("address2", "ABCD1234, Other"), ("countryCodeV2", "AE")):
            order, events = fixture()
            order["shippingAddress"][key] = value
            self.assertNotEqual(evidence.check(order, events, APP), "onwan_record_matched")
        order, events = fixture()
        order["customAttributes"][0]["value"] = "WXYZ1234"
        self.assertNotEqual(evidence.check(order, events, APP), "onwan_record_matched")

    def test_order_binding(self):
        order, events = fixture()
        shop = Mock()
        snapshot = dict(id=order["id"], updatedAt=TIME, events=dict(nodes=events))
        shop.graphql.return_value = dict(shop=dict(myshopifyDomain=evidence.SHOP),order=snapshot)
        self.assertEqual(evidence.read_evidence(shop, order, APP), "onwan_record_matched")
        for changes in (dict(id="other"), dict(updatedAt="2026-12-18T12:01:00Z")):
            shop.graphql.return_value["order"] = dict(snapshot, **changes)
            self.assertEqual(evidence.read_evidence(shop, order, APP), "order_version_mismatch")
        shop.graphql.return_value = dict(shop=dict(myshopifyDomain="other"), order=snapshot)
        self.assertEqual(evidence.read_evidence(shop, order, APP), "order_version_mismatch")
