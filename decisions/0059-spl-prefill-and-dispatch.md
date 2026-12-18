# 0059 — Short address prefill and final shipment verification

18 December 2026. Requested by the owner. Only the worker safeguards are installed.
The storefront implementation is disabled and has not been published.

## Customer experience

The current Basic store uses native Shopify checkout. Shopify limits
[custom address completion at checkout](https://shopify.dev/docs/apps/build/checkout/delivery-shipping/address-autocomplete/build-autocomplete)
to Plus. For the requested equivalent, the proposed flow opens one prompt on checkout
from either cart form. The customer enters the short code once. After a signed lookup,
the browser submits a selected, one-time Saudi address to Shopify, saves the code as a
cart attribute and continues with the original checkout button. Preserve line updates.
A missing service or exhausted quota permits manual entry. Manual checkout clears any
previous short code. Neither path waives the pre-dispatch check.

## Deployment boundaries

- Leave the theme option `calapres_address_enabled` off until verified. Preserve
  the active theme and backup. Reconcile against the current live cart files first.
- The signed [Shopify app proxy](https://shopify.dev/docs/apps/build/online-store/app-proxies)
  requires `write_app_proxy`, absent from the checked shipping app. Map
  `/apps/calapres-address` to an authenticated HTTPS origin at `/proxy` and serve
  `address_proxy.application` with access limited to the lookup route. No host
  or route has been exposed. The proxy must use its own matching app signing secret
  (`proxy-secret`) and the server-side `spl-key`. Isolate access to those two
  credentials and the shared quota files. Never grant the web process access to carrier
  credentials, Admin credentials, order receipts or labels. Disable address, request body
  and forwarded-header logging. Require a trusted ingress that sanitizes client IPs.
- Confirm [Development](https://api.address.gov.sa/products) on the correct profile,
  and verify eligibility, response fields and error behavior with a public sample before
  enabling. Allow 100 calls per month and one per five seconds across both consumers.
  The initial safeguards limit previews to 50 per month and five per visitor per hour.
  Reserve quota for the final lookup. Count any external test calls against remaining
  allowance before rollout. The provider enforces the final quota.
- Independently verify the order's final destination. Conflicts, edited addresses,
  ambiguous results, unavailable lookup, a missing key, changed readiness or prior
  carrier attempts stop dispatch. Re-read the Shopify order after the lookup.
  A successful Fastlo testing response alone cannot demonstrate address validity.

## Checks

Run the isolated Python tests with the installed worker dependencies on PYTHONPATH
and use Shopify theme check. Repeat signed positive, negative, manual fallback, changed
destination and duplicate prevention checks against the final deployment. Do not create
a real shipment to prove readiness. Verify the first legitimate eligible order using
the carrier receipt and the matching tracking record in Shopify.

## Retry behavior confirmed 18 December 2026

[SPL response codes](https://api.address.gov.sa/addressgeocode) and the
[Azure API Management quota policy](https://learn.microsoft.com/en-us/azure/api-management/quota-policy)
identify 403 as a possible quota response. When a 403 includes a numeric Retry-After
interval, defer all lookups for at least that interval. Also respect longer intervals on
429 or 503. A 401 or a 403 without a valid interval remains blocked until a credential
change. In every case, a fresh successful destination check is required before dispatch.
