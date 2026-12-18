# 0060 — Free national address verification for Fastlo

18 December 2026. The owner explicitly approved substituting proof from the existing
Onwan Free installation for the direct SPL key requirement in [0059](0059-spl-prefill-and-dispatch.md).
This applies only to newly created orders from the activation timestamp onward.
No new subscription, paid upgrades, automatic capture messages, or imports. The current
carrier prices remain subject to the previously approved ceilings. The default dispatch
method without this specific policy still requires SPL verification.

## Where verification happens

The customer can enter a single short address in the native checkout shipping address.
The existing hint is visible on the live Arabic checkout. Shipping address auto-verify
is the sole selected capture path in Onwan setup. The setup screen reports ready while
Features still reports Checkout Shipping Address as Not active. The optional hint was
marked done after checking the actual field, which the app labels Skipped. These
statuses do not establish that a real order will receive an address proof. No new
synthetic orders, repeated provider calls or carrier test labels are needed.

## Shipment conditions

The installed poller uses onwan_free with a private, pinned Shopify app ID, UTC activation
time and initial app usage. Validate the app identity, attribution and timing in Shopify's
order timeline, plus the native address, dedicated code, verified tag and matching
building digits. The two events must describe the same write, within five seconds.
The supported representation is the observed app write of all four address fields and
the short code added to order details. The last 50 events are considered. Missing,
partial, changed or unrecognized evidence holds the order. Do not substitute a plain
tag, the format of a code, or an acceptance response from the carrier. The app's older
captured-address example demonstrates provenance only. It is cancelled and excluded.

The app stops at its free allowance. Apply an independent maximum of 25 Saudi orders
per Riyadh calendar month, including the usage observed at activation. Count orders
from Shopify in creation order. Deny when the free slot cannot be established.
The existing workflow still requires prepayment, physical readiness, one eligible
fulfillment, permitted rates and no previous attempt. Read the order again before
issuing a single Fastlo label and hold if the version or shipment information changed.
Preserve the attempt receipt before the request. Record tracking with notification off.
Never re-submit a reference with a prior attempt. Check the first eligible production
order via existing receipts and tracking readback before reporting end-to-end success.

## Operations

The launch agent reads its private settings each run. The rollback directory is
before-onwan-20261218 in the existing runtime root. Restore settings first to reinstate
the direct SPL gate, then restore the previous worker files. Preserve receipts and keys.
Keep private identifiers and event payloads out of the repository. The local tests
test_free_dispatch and test_onwan_evidence use synthetic data and mocked I/O.
