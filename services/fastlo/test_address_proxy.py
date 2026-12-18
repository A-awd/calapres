"""Synthetic Shopify app proxy and SPL responses. No credentials or outbound traffic."""
import fcntl
import hmac
from io import BytesIO
import json
from pathlib import Path
from tempfile import TemporaryDirectory
import unittest
from unittest.mock import patch, Mock
from urllib.parse import urlencode

import address_proxy as proxy
import shopify_direct as direct
import shopify_dispatch_worker as worker
from test_address_match import response, stored_order


class ProxyTests(unittest.TestCase):
    def setUp(self):
        tmp = TemporaryDirectory()
        self.addCleanup(tmp.cleanup)
        self.root = Path(tmp.name)
        (self.root / 'credentials').mkdir()
        (self.root / 'credentials/proxy-secret').write_text("fixture-signing")
        (self.root / 'credentials/spl-key').write_text("fixture-lookup")
        self.clock = 1800000000
        for target, value in [('address_proxy.ROOT', self.root),
                              ('address_proxy.time', lambda: self.clock),
                              ('shopify_direct.time', lambda: self.clock)]:
            p = patch(target, value)
            p.start()
            self.addCleanup(p.stop)
        p = patch.object(direct, 'build_opener')
        self.resolve = p.start().return_value.open
        self.addCleanup(p.stop)
        self.result = response(Latitude='private', Longitude='private')
        self.resolve.side_effect = lambda *a, **kw: BytesIO(json.dumps(self.result).encode())

    def call(self, data=None, params=None, key=b'fixture-signing', **env):
        body = json.dumps(data if data is not None else {'code': 'ABCD1234'}).encode()
        query = dict(shop=direct.SHOP, path_prefix=proxy.PREFIX, timestamp=str(self.clock),
                     logged_in_customer_id='')
        query.update(params or {})
        canonical = ''.join(f'{k}={query[k]}' for k in sorted(query))
        query['signature'] = hmac.digest(key, canonical.encode(), 'sha256').hex()
        request = {'PATH_INFO': '/proxy/lookup', 'REQUEST_METHOD': 'POST',
                   'CONTENT_TYPE': 'application/json', 'CONTENT_LENGTH': str(len(body)),
                   'wsgi.input': BytesIO(body), 'QUERY_STRING': urlencode(query),
                   'HTTP_X_FORWARDED_FOR': '192.0.2.1'}
        request.update(env)
        result = []
        payload = proxy.application(request, lambda status, h: result.extend([status, dict(h)]))
        self.assertIn('no-store', result[1]['Cache-Control'])
        return int(result[0].split()[0]), json.loads(payload[0])

    def test_valid(self):
        self.assertEqual(self.call(), (200, dict(code="ABCD1234", city="الرياض",
                          address1="1234 شارع الورد، حي النور", zip="12345")))
        self.resolve.assert_called_once()
        gate = (self.root / 'shipments/.spl-gate.json').read_text()
        for value in ('192.0.2.1', 'ABCD1234', 'fixture-lookup', 'fixture-signing'):
            self.assertNotIn(value, gate)

    def test_authentication(self):
        for params in [dict(shop='other.myshopify.com'), dict(path_prefix='/other'),
                       dict(timestamp=str(self.clock-91)), dict(timestamp=str(self.clock+91))]:
            self.assertEqual(self.call(params=params)[0], 403)
        self.assertEqual(self.call(key=b'not-valid')[0], 403)
        self.resolve.assert_not_called()

    def test_protocol(self):
        self.assertEqual(self.call(REQUEST_METHOD='GET')[0], 405)
        self.assertEqual(self.call(CONTENT_TYPE='text/plain')[0], 415)
        self.assertEqual(self.call(CONTENT_LENGTH='129')[0], 400)
        for data in [{}, [], dict(code='A1234'), dict(code='ABCD1234', other='x')]:
            self.assertEqual(self.call(data)[0], 400)
        self.resolve.assert_not_called()

    def test_missing_key(self):
        (self.root / 'credentials/spl-key').unlink()
        self.assertEqual(self.call(), (503, {'error': 'offline'}))
        self.resolve.assert_not_called()

    def test_distinguish_outage_from_unknown_code(self):
        self.result = dict(success=False, totalSearchResults=0, Addresses=[])
        self.assertEqual(self.call()[0], 503)
        self.clock += 6
        self.result['success'] = True
        self.assertEqual(self.call(), (404, {'error': 'missing'}))
        self.clock += 6
        self.result = response(District='')
        self.assertEqual(self.call()[0], 503)

    def test_cooldown_and_dispatch_reserve(self):
        self.assertEqual(self.call()[0], 200)
        self.assertEqual(self.call()[0], 429)
        self.clock += 6
        for _ in range(4):
            self.assertEqual(self.call()[0], 200)
            self.clock += 6
        self.assertEqual(self.call()[0], 429)
        directory = self.root / 'shipments'
        gate = directory / '.spl-gate.json'
        state = json.loads(gate.read_text())
        state.update(previews=50, calls=99)
        gate.write_text(json.dumps(state))
        self.assertEqual(self.call(HTTP_X_FORWARDED_FOR='192.0.2.2')[0], 429)
        self.assertEqual(direct.limited_lookup(directory, 'ABCD1234', 'fixture-lookup',
                         order=stored_order()), 'spl_verified')
        self.clock += 6
        self.assertEqual(direct.limited_lookup(directory, 'ABCD1234', 'fixture-lookup',
                         order=stored_order()), 'spl_rate_limited')
        self.assertEqual(self.resolve.call_count, 6)

    def test_autofill_to_independent_dispatch_check(self):
        status, data = self.call()
        self.assertEqual(status, 200)
        order = stored_order()
        order["shippingAddress"].update({k: data[k] for k in ("address1", "city", "zip")})
        order["customAttributes"][0]["value"] = data["code"]
        shop = Mock()
        shop.ready_order_ids.return_value = ["gid://shopify/Order/1"]
        shop.read.return_value = order

        def record(_, tracking):
            order["fulfillments"].append(dict(status="SUCCESS",
               trackingInfo=[dict(company="Fastlo", number=tracking)]))

        def sweep():
            return worker.sweep(shop, "fixture", self.root / "shipments",
                                {"approved_rate_limits_sar": {}}, "fixture-lookup")[0]

        shop.record.side_effect = record
        with patch.object(worker, "approved_rates", return_value=True), \
                patch.object(direct, "_json_post") as carrier, \
                patch.object(direct, "_save_label") as save:
            carrier.return_value = dict(status_code=200, output=dict(tracknumber="123"))
            self.assertEqual(sweep()["review_reasons"], ["spl_cooldown"])
            carrier.assert_not_called()
            self.clock += 10
            self.assertEqual(sweep()["outcome"], "tracking_verified")
            self.assertEqual(self.resolve.call_count, 2)
            self.assertEqual(sweep()["outcome"], "held")
            shop.record.assert_called_once_with("f", "123")
            carrier.assert_called_once()
            save.assert_called_once()

    def test_busy_gate_does_not_queue_shoppers(self):
        (self.root / 'shipments').mkdir()
        with (self.root / 'shipments/.spl-gate.lock').open('a') as lock:
            fcntl.flock(lock, fcntl.LOCK_EX)
            self.assertEqual(self.call()[0], 429)
        self.resolve.assert_not_called()


if __name__ == "__main__":
    unittest.main()
