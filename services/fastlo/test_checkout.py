"""Run with PYTHONPATH set to the installed Calapres worker. Uses no credentials."""
import json
from io import BytesIO
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import Mock, patch

import shopify_monitor as monitor
import shopify_direct as direct
import shopify_dispatch_worker as worker


def sample():
    return dict(name="test", tags=[], test=False, cancelledAt=None,
                requiresShipping=True, displayFulfillmentStatus="UNFULFILLED",
                fullyPaid=True, productionStage=dict(value=direct.READY_STAGE),
                customAttributes=[], fulfillments=[],
                shippingAddress=dict(countryCodeV2="SA", name="Test",
                                     phone="0500000000", address1="abcd١٢٣٤"),
                fulfillmentOrders=dict(nodes=[dict(id="f", status="OPEN",
                    supportedActions=[dict(action="CREATE_FULFILLMENT")])]))


class Checkout(unittest.TestCase):
    def setUp(self):
        self.order = sample()
        self.shop = Mock()
        self.shop.ready_order_ids.return_value = ["gid://shopify/Order/1"]
        self.shop.read.return_value = self.order
        self.directory = TemporaryDirectory()
        self.addCleanup(self.directory.cleanup)
        for name in ("worker.approved_rates", "direct.build_opener",
                     "direct._json_post", "direct._save_label"):
            module, attr = name.split(".")
            mock = patch.object(globals()[module], attr)
            setattr(self, attr, mock.start())
            self.addCleanup(mock.stop)
        self.approved_rates.return_value = True

    def sweep(self, key="fixture"):
        return worker.sweep(self.shop, "fixture", Path(self.directory.name),
                            dict(approved_rate_limits_sar={}), key)[0]

    def respond(self, code):
        data = dict(success=True, totalSearchResults=1,
                    Addresses=[dict(ShortAddress=code, BuildingNumber="1234", City="Test")])
        self.build_opener.return_value.open.return_value = BytesIO(json.dumps(data).encode())

    def test_checkout(self):
        for a, b in [("abcd١٢٣٤", ""), ("", "العنوان، ABCD 1234"),
                     ("ABCD-1234", "abcd۱۲۳۴")]:
            self.order["shippingAddress"].update(address1=a, address2=b)
            self.assertEqual(monitor.short_address(self.order), ("checkout", "ABCD1234"))

    def test_hold(self):
        for a, b in [("ABCD", "1234"), ("ABCDE1234", ""), ("ABCD12345", ""),
                     ("ABCD1234", "EFGH1234"), ("", "")]:
            self.order["shippingAddress"].update(address1=a, address2=b)
            self.assertEqual(self.sweep()["outcome"], "held")
        self._json_post.assert_not_called()

    def test_legacy(self):
        for code in ("ABCD1234", "EFGH1234", "invalid"):
            self.order["customAttributes"] = [dict(key=monitor.ADDRESS_ATTRIBUTE, value=code)]
            if code == "ABCD1234":
                self.assertEqual(monitor.short_address(self.order), ("dedicated", code))
            else:
                self.assertEqual(self.sweep()["outcome"], "held")

    def test_missing_key(self):
        self.assertEqual(self.sweep(None)["review_reasons"], ["spl_key_missing"])
        self._json_post.assert_not_called()

    def test_mismatch_and_backoff(self):
        self.respond("WXYZ1234")
        for _ in range(2):
            self.assertEqual(self.sweep()["review_reasons"], ["spl_address_mismatch"])
        self.build_opener.return_value.open.assert_called_once()
        self._json_post.assert_not_called()

    def test_spl_outage(self):
        self.build_opener.return_value.open.side_effect = TimeoutError()
        self.assertEqual(self.sweep()["review_reasons"], ["spl_unavailable"])
        self._json_post.assert_not_called()

    def test_payment_and_readiness(self):
        for changes in [dict(fullyPaid=False), dict(productionStage=None), dict(test=True)]:
            self.order.update(sample())
            self.order.update(changes)
            self.assertEqual(self.sweep()["outcome"], "held")
        self._json_post.assert_not_called()

    def test_rates(self):
        self.approved_rates.return_value = False
        self.assertEqual(self.sweep()["outcome"], "rate_outside_approval")
        self._json_post.assert_not_called()

    def test_tracking_and_no_duplicate(self):
        self.respond("ABCD1234")
        self._json_post.return_value = dict(status_code=200, output=dict(tracknumber="123"))
        def record(fid, tracking):
            self.order["fulfillments"].append(dict(status="SUCCESS",
                trackingInfo=[dict(company="Fastlo", number=tracking)]))
        self.shop.record.side_effect = record
        self.assertEqual(self.sweep()["outcome"], "tracking_verified")
        self.shop.record.assert_called_once_with("f", "123")
        payload = self._json_post.call_args.args[2]["request"]
        self.assertEqual(payload["receiver_address"]["receiver_short_address_code"], "ABCD1234")
        self.order["fulfillments"].clear()
        self.assertEqual(self.sweep()["outcome"], "reconcile_existing_attempt")
        self._json_post.assert_called_once()


if __name__ == "__main__":
    unittest.main()
