"""Run offline with the installed worker on PYTHONPATH. No keys or live requests."""
from copy import deepcopy
from io import BytesIO
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch
from urllib.error import HTTPError
from urllib.parse import parse_qs, urlsplit

import shopify_direct as direct
import shopify_monitor as monitor
import test_checkout


def stored_order():
    order = test_checkout.sample()
    order["customAttributes"] = [dict(key=monitor.ADDRESS_ATTRIBUTE, value="ABCD1234")]
    order["shippingAddress"].update(address1="١٢٣٤ شارع الورد، حي النور",
                                    city="الرياض", zip="١٢٣٤٥", address2=None)
    return order


def response(**changes):
    address = dict(ShortAddress="ABCD1234", City="الرياض", BuildingNumber="1234",
                   Street="شارع الورد", District="حي النور", PostCode="12345")
    address.update(changes)
    return dict(success=True, totalSearchResults="1", Addresses=[address])


class AddressMatch(unittest.TestCase):
    def setUp(self):
        self.order = stored_order()
        self.data = response()
        self.shop = Mock()
        self.shop.read.return_value = self.order
        temporary = TemporaryDirectory()
        self.addCleanup(temporary.cleanup)
        self.root = Path(temporary.name)
        for name in ("build_opener", "_json_post", "_save_label", "time"):
            mock = patch.object(direct, name)
            setattr(self, name, mock.start())
            self.addCleanup(mock.stop)
        self.time.return_value = 1000
        self.resolve = self.build_opener.return_value.open
        self.resolve.side_effect = lambda *_a, **_kw: BytesIO(json.dumps(self.data).encode())
        self._json_post.return_value = dict(status_code=200, output=dict(tracknumber="123"))

        def record(fid, tracking):
            self.order["fulfillments"].append(dict(status="SUCCESS",
                trackingInfo=[dict(company="Fastlo", number=tracking)]))
        self.shop.record.side_effect = record

    def dispatch(self, number=1, key="fixture"):
        return direct.ship_order(self.shop, "gid://shopify/Order/" + str(number),
                                 "mock", self.root, exclusive_fastlo=True, spl_key=key)

    def assert_hold(self, reason, **kwargs):
        result = self.dispatch(**kwargs)
        self.assertEqual(result["outcome"], "held")
        self.assertIn(reason, result["review_reasons"])
        self._json_post.assert_not_called()
        self.shop.record.assert_not_called()
        self.assertFalse((self.root / "CAL-DIRECT-1.json").exists())

    def test_stored_address_verified_and_reread(self):
        self.assertRegex(direct.QUERY, r"shippingAddress\s*\{[^}]*\bcity\b[^}]*\bzip\b")
        self.order["shippingAddress"]["address1"] = "1234 شارع  الورد ,حي النور"
        self.assertEqual(self.dispatch()["outcome"], "tracking_verified")
        request = self.resolve.call_args.args[0]
        self.assertEqual(parse_qs(urlsplit(request.full_url).query)["language"], ["A"])
        self.assertEqual(self.shop.read.call_count, 3)
        self.assertEqual(self._json_post.call_args.args[2]["request"]["receiver_address"]
                         ["receiver_short_address_code"], "ABCD1234")
        self.shop.record.assert_called_once_with("f", "123")
        self.assertEqual(self.dispatch()["outcome"], "already_recorded")
        self._json_post.assert_called_once()

    def test_checkout_edits_are_held(self):
        for changes in [dict(address1="5678 شارع الورد، حي النور"),
                        dict(address1="1234 شارع آخر، حي النور"),
                        dict(address1="1234 شارع الورد، حي مختلف"),
                        dict(address1=""), dict(city="جدة"), dict(city=""),
                        dict(zip="99999"), dict(zip=None), dict(address2="5678 شارع آخر")]:
            with self.subTest(changes=changes):
                self.time.return_value += 10
                self.order = stored_order()
                self.order["shippingAddress"].update(changes)
                self.shop.read.return_value = self.order
                self.assert_hold("spl_address_mismatch")

    def test_direct_code_and_optional_location(self):
        self.order["customAttributes"] = []
        self.order["shippingAddress"].update(address1="abcd ١٢٣٤", zip=None, city="جدة")
        self.assert_hold("spl_address_mismatch")
        self.time.return_value += 10
        self.order["shippingAddress"].update(city="الرياض", zip="33333")
        self.assert_hold("spl_address_mismatch")
        self.time.return_value += 10
        self.order["shippingAddress"].update(zip=None)
        self.assertEqual(self.dispatch()["outcome"], "tracking_verified")

    def test_unsupported_or_ambiguous_responses(self):
        for data in [None, [], dict(success=1, totalSearchResults=1, Addresses=[{}]),
                     response(Street=""), response(District=None), response(PostCode=None),
                     response(BuildingNumber="8888"), response(City=["الرياض"]),
                     response(ShortAddressCode="WXYZ1234"), response(ShortAddress=""),
                     dict(response(), totalSearchResults=2), dict(response(), Addresses=[{}, {}])]:
            with self.subTest(data=data):
                self.data = data
                self.assertIn(direct.spl_lookup("ABCD1234", "fixture", self.order),
                              {"spl_address_mismatch", "spl_unconfirmed_response"})

    def test_missing_echo_requires_complete_response_and_matching_building(self):
        del self.data["Addresses"][0]["ShortAddress"]
        self.assertEqual(direct.spl_lookup("ABCD1234", "fixture", self.order), "spl_verified")
        self.data["Addresses"][0]["BuildingNumber"] = 9999
        self.assert_hold("spl_address_mismatch")

    def test_proxy_receives_only_successful_results(self):
        validated = {}
        self.assertEqual(direct.spl_lookup("ABCD1234", "fixture", validated=validated),
                         "spl_verified")
        self.assertEqual(validated, self.data["Addresses"][0])
        rejected = {}
        self.assertEqual(direct.spl_lookup("ABCD9999", "fixture", validated=rejected),
                         "spl_address_mismatch")
        self.assertEqual(rejected, {})
        self.order["shippingAddress"]["city"] = "جدة"
        self.assertEqual(direct.spl_lookup("ABCD1234", "fixture", self.order, rejected),
                         "spl_address_mismatch")
        self.assertEqual(rejected, {})

    def test_order_changes_during_verification(self):
        for changes, reason in [
            (dict(fullyPaid=False), "not_prepaid"),
            (dict(productionStage=None), "waiting_for_readiness"),
            (dict(shippingAddress=dict(self.order["shippingAddress"], city="جدة")),
             "order_changed_during_verification"),
            (dict(customAttributes=[dict(key=monitor.ADDRESS_ATTRIBUTE, value="WXYZ1234")]),
             "order_changed_during_verification"),
        ]:
            with self.subTest(reason=reason):
                self.time.return_value += 10
                self.shop.read.side_effect = [self.order, dict(self.order, **changes)]
                self.assert_hold(reason)
        other = deepcopy(self.order)
        other["fulfillmentOrders"]["nodes"][0]["id"] = "different"
        self.shop.read.side_effect = [self.order, other]
        self.time.return_value += 10
        self.assert_hold("order_changed_during_verification")

    def test_rejected_code_stays_held_and_correction_can_retry(self):
        self.data = dict(success=True, Addresses=[], totalSearchResults=0)
        self.assert_hold("spl_address_not_found")
        self.time.return_value += 86400
        self.assert_hold("spl_address_not_found")
        self.resolve.assert_called_once()
        self.order["customAttributes"][0]["value"] = "EFGH1234"
        self.data = response(ShortAddress="EFGH1234")
        self.assertEqual(self.dispatch()["outcome"], "tracking_verified")

    def test_bad_subscription_blocks_other_orders_until_key_change(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 403, "denied", {}, None)
        self.assert_hold("spl_access_denied")
        self.time.return_value += 86400
        self.assert_hold("spl_access_denied", number=2)
        self.resolve.assert_called_once()
        self.resolve.side_effect = lambda *_a, **_kw: BytesIO(json.dumps(self.data).encode())
        self.assertEqual(self.dispatch(key="new-fixture")["outcome"], "tracking_verified")

    def test_quota_403_holds_until_provider_retry_and_rechecks_address(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 403, "quota",
                                             {"Retry-After": "5400"}, None)
        self.assert_hold("spl_rate_limited")
        self.time.return_value += 5399
        self.assert_hold("spl_rate_limited", number=2)
        self.resolve.assert_called_once()
        self.time.return_value += 2
        self.resolve.side_effect = lambda *_a, **_kw: BytesIO(json.dumps(self.data).encode())
        self.assertEqual(self.dispatch()["outcome"], "tracking_verified")
        self.assertEqual(self.resolve.call_count, 2)
        self._json_post.assert_called_once()

    def test_denial_does_not_retry_for_untrusted_interval(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 403, "denied",
                                             {"Retry-After": "invalid"}, None)
        self.assert_hold("spl_access_denied")
        self.time.return_value += 3600
        self.assert_hold("spl_access_denied", number=2)
        self.resolve.assert_called_once()

    def test_429_respects_longer_server_delay(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 429, "quota",
                                             {"Retry-After": "7200"}, None)
        self.assert_hold("spl_rate_limited")
        self.time.return_value += 7199
        self.assert_hold("spl_rate_limited", number=2)
        self.resolve.assert_called_once()

    def test_bad_request_stops_retries_for_unchanged_address(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 400, "rejected", {}, None)
        self.assert_hold("spl_request_rejected")
        self.time.return_value += 86400
        self.assert_hold("spl_request_rejected")
        self.resolve.assert_called_once()

    def test_shared_cooldown_after_temporary_failure(self):
        self.resolve.side_effect = HTTPError("https://invalid.test", 429, "limited", {}, None)
        self.assert_hold("spl_rate_limited")
        self.time.return_value += 10
        self.assert_hold("spl_rate_limited", number=2)
        self.resolve.assert_called_once()
        self.time.return_value += 301
        self.assert_hold("spl_rate_limited")
        self.time.return_value += 301
        self.assert_hold("spl_rate_limited")
        self.assertEqual(self.resolve.call_count, 2)

    def test_carrier_error_never_replays(self):
        self._json_post.side_effect = HTTPError("https://invalid.test", 400, "bad request", {}, None)
        with self.assertRaises(HTTPError):
            self.dispatch()
        self.time.return_value += 600
        self.assertEqual(self.dispatch()["outcome"], "reconcile_existing_attempt")
        self._json_post.assert_called_once()
        self.shop.record.assert_not_called()


if __name__ == "__main__":
    unittest.main()
