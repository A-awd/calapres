"""Offline Onwan-only dispatcher checks. No real order or carrier calls."""
from copy import deepcopy
from pathlib import Path
from tempfile import TemporaryDirectory
from unittest import TestCase
from unittest.mock import Mock, patch

import onwan_evidence as evidence
import shopify_direct as direct
import shopify_dispatch_worker as runner
from test_onwan_evidence import APP, TIME, fixture


class FreeDispatch(TestCase):
    def setUp(self):
        self.order, self.events = fixture()
        self.shop = Mock()
        self.shop.ready_order_ids.return_value = [self.order["id"]]
        self.shop.read.return_value = self.order
        self.policy = dict(app_id=APP, approved_from="2026-12-18T11:55:00Z", initial_usage=0)
        self.settings = dict(onwan_free=self.policy, approved_rate_limits_sar={})
        work = TemporaryDirectory()
        self.addCleanup(work.cleanup)
        self.directory = Path(work.name)
        self.proof = dict(id=self.order["id"], updatedAt=TIME, events=dict(nodes=self.events))
        self.month = [dict(id=self.order["id"], createdAt=TIME, shippingAddress=dict(countryCodeV2="SA"))]

        def graphql(query, variables):
            response = dict(shop=dict(myshopifyDomain=evidence.SHOP))
            if query == evidence.PROOF_QUERY:
                return dict(response, order=self.proof)
            self.assertEqual(query, evidence.MONTH_QUERY)
            self.assertIn("2026-11-30T21:00:00Z", variables["query"])
            return dict(response, orders=dict(nodes=self.month, pageInfo=dict(hasNextPage=False)))

        self.shop.graphql.side_effect = graphql
        for target, member in [(runner, "approved_rates"), (direct, "_json_post"),
                               (direct, "build_opener"), (direct, "_save_label"),
                               (direct, "spl_dispatch_check")]:
            p = patch.object(target, member)
            setattr(self, member, p.start())
            self.addCleanup(p.stop)
        self.approved_rates.return_value = True
        self._json_post.return_value = dict(status_code=200, output=dict(tracknumber="321"))

        def record(fid, tracking):
            self.order["fulfillments"].append(dict(status="SUCCESS",
                trackingInfo=[dict(company="Fastlo", number=tracking)]))
        self.shop.record.side_effect = record

    def run_one(self):
        result = runner.sweep(self.shop, "fixture", self.directory, self.settings)[0]
        self.spl_dispatch_check.assert_not_called()
        return result

    def held(self, reason):
        result = self.run_one()
        self.assertEqual(result["outcome"], "held")
        self.assertIn(reason, result["review_reasons"])
        self._json_post.assert_not_called()
        self.shop.record.assert_not_called()

    def test_exactly_one_request_after_fresh_proof(self):
        self.month[:0] = [dict(self.month[0], id=str(i)) for i in range(24)]
        result = self.run_one()
        self.assertEqual(result["outcome"], "tracking_verified")
        self.assertEqual(result["address_check"], "onwan_record_matched")
        req = self._json_post.call_args.args[2]["request"]["receiver_address"]
        self.assertEqual(req["receiver_short_address_code"], "ABCD1234")
        self.shop.record.assert_called_once_with("f", "321")
        self.order["fulfillments"].clear()
        self.assertEqual(self.run_one()["outcome"], "reconcile_existing_attempt")
        self._json_post.assert_called_once()

    def test_quota(self):
        self.month[:0] = [dict(self.month[0], id=str(i)) for i in range(25)]
        self.held("free_allowance_unconfirmed")

    def test_existing_usage(self):
        self.policy["initial_usage"] = 4
        self.month[:0] = [dict(self.month[0], id=str(i)) for i in range(21)]
        self.held("free_allowance_unconfirmed")

    def test_new_month(self):
        self.policy.update(initial_usage=25, approved_from="2026-11-15T00:00:00Z")
        self.assertEqual(self.run_one()["outcome"], "tracking_verified")

    def test_protect_older_orders(self):
        self.policy["approved_from"] = "2026-12-18T12:00:01Z"
        self.held("before_onwan_activation")

    def test_changed_during_validation(self):
        for changes in (dict(updatedAt="2026-12-18T12:00:05Z"),dict(tags=[]),dict(customAttributes=[])):
            other = deepcopy(self.order)
            other.update(changes)
            self.shop.read.side_effect = [self.order, self.order, other]
            self.held("order_evidence_changed")

    def test_provider_error(self):
        self.shop.graphql.side_effect = RuntimeError("unavailable")
        self.held("verification_unavailable")

    def test_wrong_source(self):
        self.events[1]["attributeToApp"] = False
        self.held("unattributed_or_later_edit")

    def test_rate_block(self):
        self.approved_rates.return_value = False
        self.assertEqual(self.run_one()["outcome"], "rate_outside_approval")
        self._json_post.assert_not_called()
        self.shop.record.assert_not_called()

    def test_no_new_permission_from_missing_config(self):
        self.settings.pop("onwan_free")
        self.held("spl_key_missing")

    def test_eligibility(self):
        self.order["fullyPaid"] = False
        self.held("not_prepaid")
        self.order["fullyPaid"] = True
        self.order["productionStage"] = None
        self.held("waiting_for_readiness")
