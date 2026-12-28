## 2026-12-28 — The iPhone app is redrawn around the shop's own photographs

[Decision 0063](decisions/0063-iphone-app-trust-design.md). Only on the branch claude/ios-app. main, the live
theme and the store settings are unchanged. The owner rejected the shop layout below ("looks like a scam"),
approved new drawings the same day, and every page of the app now follows them. Six campaign photographs are in
this public code with the owner's permission. Payment, prices and stock rules are untouched.

Tested: commit 6090830. The Release build for iPhone, the live store contract, 27 unit and live store tests and
both shopping walkthroughs passed, and the pictures of the screens were compared with the drawings.

Open: right after launch the clock is black over the home photograph, and over the empty cart when the app opens
there. On every later page it is white. The trial run of 6d67255 showed the cause: Router itself says light, because
the first layout counts the photograph as scrolled away for a moment and the change back never arrives. PhotoPage now
tells Router straight from the measurement. That change is NOT built or tested yet: it goes with the next run, and
01-home must be looked at. The earlier attempts and the trial code are out again. On 6d67255 the Release build, the
live store contract, 27 tests and the purchase walkthrough passed.

Not tested: the checkout page, Apple Pay, a real iPhone and VoiceOver. No checkout was opened and no order placed.

Next: the owner looks at the pictures of the running app, and answers what proves the perfumes are original, how
long a perfume takes to arrive, and whether to show the establishment's name. TestFlight needs a new signed build
and an app record. Publication needs the owner's approval of that version.

## 2026-12-28 — The iPhone app is laid out as a shop

[Decision 0062](decisions/0062-iphone-app-store-layout.md). Only on the branch claude/ios-app. main, the live
theme and the store settings are unchanged. The owner approved the drawing on 2026-12-27, and every page of the
app now follows it. Payment, prices and stock rules are untouched.

Tested: commit c37cc06. The Release build for iPhone, the live store contract, 28 unit and live store tests
and both shopping walkthroughs passed, and the pictures of 41 screens were looked at and compared with the drawing.

Not tested: the checkout page, Apple Pay, a real iPhone and VoiceOver. No checkout was opened and no order placed.

Next: the owner looks at the pictures of the running app. The signed build of 2026-12-25 shows the old design, so
TestFlight needs a new one, and App Store Connect still has no app record. Publication needs the owner's approval
of that version.

## 2026-12-24 — Native iPhone app, approved design built and running in the simulator

[Decision 0061](decisions/0061-native-iphone-app.md). The app is only on the branch claude/ios-app.
main, the live theme and the store settings are unchanged. The owner approved every screen and
allowed the photographs of those screens in this public code. All of them are now built in SwiftUI.

Tested: the Release build for iPhone, the live store contract, 27 unit and live store tests and
the walkthrough from typing a name to an emptied cart passed on commit 71ad393. The search, More and
favourites walkthrough and the pictures of 32 screens come from commit 1cca003. A commit whose message
contains [shopping only] repeats just the purchase walkthrough.

Fixed on the way: a perfume removed from the cart returned to it. The app loaded checkout ahead
and Shopify keeps such a checkout as the cart was then. Checkout is no longer loaded ahead. That
this was the cause is concluded from the documentation and from the test passing without it.

Not tested: the checkout page, Apple Pay, a real iPhone, VoiceOver and asking for more than the
store has. No checkout was opened and no order was placed. The clock is
now white over the opening photograph and with the engraving sheet open, and dark on the other tabs.
Cause, seen in the running app: the start screen kept its own copy of whether the photograph is
showing and passed it on when it changed. While the first layout settled the copy went false and
back to true, only the first change was passed on, and the window was set to light. The value now
lives only in Router. The window style code and the navigation bar's scheme are removed.
Also fixed there: iOS 27 laid a pale veil under the logo, and the page stopped short of its last
lines, so the WhatsApp row could not be reached. Checked on an iPhone 18 Pro simulator with iOS 27.2,
in light and dark mode: 27 unit and live store tests and both walkthroughs passed. Not seen on a real
iPhone, nor on iOS 26 since this change.
The badge colour is fixed and seen.
Eleven of 14 perfumes have no studio scene, and the Rouge Sarây scene must be redone.

TestFlight: com.calapres.app is registered under the owner's team, and a signed 1.0.0 (1) from commit
efa061b was built on the owner's Mac for internal testing only. Its upload stopped on 2026-12-25 because
App Store Connect has no app record yet. The owner approved the record and a test-only upload.

Next: the owner creates the app record, then the same build is uploaded. Merge this branch into
claude/ios-app when the owner agrees. Publication needs the owner's approval of that version.

## 2026-12-18 — Onwan Free policy installed for new Fastlo orders

The owner approved only the existing free verification path, superseding the prior
direct-only condition for new orders. [Decision 0060](decisions/0060-free-address-proof.md).
The installed worker first reported connected with onwan_free at 16:56:32 UTC. The
previous configuration and worker are preserved in before-onwan-20261218. No ready
orders, live waybills, customer messages, additional subscriptions or upgrades.
All 16 new tests passed, including on the installed modules. The worker retains the
prepaid and ready conditions, rechecks the current order, prevents duplicate attempts
and holds unsupported or incomplete evidence. No direct SPL key is configured.

Onwan setup retained only shipping address auto-verify. The plan showed 4 of 25
used, so at most 21 more can qualify this month. The Features page still says Not
active for that route. Treat automated capture as unconfirmed. Do not create a test
shipment. On the first legitimate new eligible order verify the actual address events,
carrier receipt, waybill and matching Shopify tracking. Preserve historical orders.

## 2026-12-18 — Read-only Shopify address evidence

The existing free app can write a structured address to Shopify. Its dashboard shows
a 25 Saudi-order monthly limit and says functions pause at the limit. Capture by
shipping address is unselected. No configuration, billing, theme or shipment change.

The standalone reader in services/fastlo/onwan_evidence.py matched the app's attributed
address and code writes on a cancelled archived example. It rejects a tag alone,
another app, missing fields, mismatched destinations and changed order versions.
Use only the pinned app ID from the independently identified historical event.
Five new offline tests passed. No new order, carrier test, outreach or live label.
This evidence establishes a prior Shopify write, not a fresh direct SPL response.

Keep the existing dispatch guard. The owner asked about free usage. Replacing the
direct lookup with the existing free app's evidence requires a decision. No upgrade
or new subscription. Do not dispatch a historical fixture or re-run earlier experiments.

## 2026-12-18 — Authenticated SPL check and Fastlo testing receipt

Both official developer portals were authenticated as Calapres. The Development link
returned the product list with no subscription action. Profile had no subscriptions.
Wait for the API details page to settle before reading it. The initial missing-API
message cleared and the short address console required a subscription key. There is
no verified key to install. No further password handoff is pending.

The private preview passed at 393px and 1440px with a public sample, simulated SPL and
isolated real Shopify carts. Both checkouts received the expected address, retained the
short code and displayed Fastlo. The live store continues directly to native checkout.
The checked shipping app lacks write_app_proxy. No production proxy or prefill release.

The installed sweep ran against a synthetic order, simulated SPL and a test-only Fastlo
transport. One testing label was received and its tracking and reference matched the PDF.
Readback confirmed the receiver and reference. Two repeat checks produced no additional
label. No live fulfillment, production waybill, payment or customer message. Provider
cooldown handling was then updated with a rollback. All 32 isolated tests passed using
the installed worker. The next live poll was connected with no ready orders and no SPL key.

Next follow [0059](decisions/0059-spl-prefill-and-dispatch.md) when the self-service
subscription control or an active key is available. Keep the final SPL check in force.
Do not rotate authentication or switch another store's connection.

## 2026-12-18 — SPL address prefill and Fastlo safeguards

[Decision 0059](decisions/0059-spl-prefill-and-dispatch.md). The installed direct worker now
checks the final address and order again, with rollback available. All 29 isolated Python tests
passed against the installed dispatch code. The live rate check passed. The poll was connected,
with no ready orders and no SPL key. No production label was created.

The prefill theme and proxy remain unpublished. The signed-in SPL account showed no subscription
and no working Development activation control. The alternate portal still needs authentication.
The shipping app lacks the proxy scope and no HTTPS endpoint is deployed. Leave checkout direct.
In a private Chromium preview with a simulated SPL response, an isolated Shopify cart at 393px
reached native checkout with the expected address and retained the code. At 1440px Shopify
throttled cart reads. The separate manual fallback reached checkout with two items. All 30
offline interactions across 320, 393 and 1440px passed. No purchase or customer contact.

Next verify access to Development and the real successful and negative responses. Bind the
tested key to the protected worker, recheck its status and deploy the signed route before
enabling the theme. Recheck desktop prefill and the actual provider before release.

## 2026-12-18 — Fastlo checkout address and SPL gate

The direct worker now reads a single unambiguous short code from either Shopify delivery
address line or the legacy attribute. Malformed legacy attributes and conflicts remain on
hold. The worker still requires prepayment, explicit readiness, approved rates, an eligible
fulfillment and successful SPL verification before any live label. No parallel dispatch.
The updated monitor was deployed with rollback. All nine isolated tests passed on the
installed worker (run `python3 -B services/fastlo/test_checkout.py` with the existing worker
directory on PYTHONPATH). The live rate check passed and a separate synthetic Fastlo
testing request returned a tracking number and PDF. No live shipment or Shopify write.
The worker polls every ten seconds but has no SPL credential. Next verify the existing
developer subscription, test a public sample before installing a working key and check
the worker again. No production end-to-end success has been demonstrated.

## 2026-12-18 — Address entry only at checkout

The owner chose one address entry at Shopify checkout. The published drawer and full cart now use a single native checkout POST without an address prompt or a separate address save. This supersedes the cart code requirement below. Keep the existing pre-shipment address verification. Confirmed the delivery fields on the live checkout from the drawer with two burners and from the full cart with a fragrance at mobile and desktop widths. No order or payment.

## 2026-12-18 — Short address and fragrance checkout

Removed the sourcing notice on product and collection pages, the corresponding property on new lines and the label in both cart views. No pricing, inventory or fulfillment change. A fifth letter can be removed by selecting it. The normal Shopify cart POST saves the code while entering checkout. Verified on the published store with a fragrance and separately with two burners. The address code persisted on the cart but did not prefill address1 at checkout. Keep shipping verification in place. No order or payment.

## 2026-12-18 — Fragrances available to order

Owner approved the per-size display, five previously unpriced sizes and ordering all 15 variants. Verified the eight edited files against the active Shopify theme before publishing. The inventory policy allows orders while stock remains zero. Product pages disclose sourcing before dispatch. No other prices changed. Cloud run 63286 confirmed all 15 variants priced and orderable. Chromium checked all sizes on the storefront, both Coromandel selections without a reload and a real Gris Dior test cart through the cart page. No order, payment or shipment. See decision 0058. Next verify the scheduled 03:00 Riyadh collection and fulfilment readiness. Verify the actual shop domain before writes.

## 2026-12-17 - Calapres

[Decisions, trials and continuation](docs/handoffs/2026-12-17-continuity.md) - 30 brands, 52 records, 49 sources. No verified wholesale onboarding. Check agency scope from public evidence only. No outreach, repricing, release or address-check bypass.

## 2026-11-22 — موقع القوالب ومعاينة Acrylic في iCloud

مسار العمل للقالبين ومعاينة Acrylic هو `عمل/تجارة/Calapres/Ai-Work/Design-to-Cut/2026-11-22-calapres-design-originals`. تضم الوجهة حزمة نماذج المعاينة العاملة بإخراج نسبي إلى `renders/` داخل مجلدها. راجع [دليل الاستمرار](./docs/handoffs/2026-11-12-calligraphy-mashq-continuation.md) للوصول إلى نماذج العمل والنسخ المؤرخة.

# Calapres current state

## تسليم للمتابعة محليًا على الماك الجديد، 13 نوفمبر 2026

[التسليم المفصل ونقطة التوقف](docs/handoffs/2026-11-13-calapres-new-mac-local-continuation.md).
طلب المالك الحفظ وتجهيز الانتقال فقط. لم تُنشأ محادثة ولم تُنسخ الأصول أو تُنقل أو
تُحذف، ولم يُستأنف التنفيذ. يحفظ التسليم تقدم edce092 الأحدث: نجاح مثبت Corel على
الجديد دون إثبات أول تشغيل/تفعيل، والعرض الحي لـr2 على القديم فقط، وفرق وحدات SVG
الخام عن المصدر المليمترّي. لا تعاد خطوات من سجلات أقدم ولا يُفترض أن Corel يحدّث
المعاينة آليًا. بقي تنسيق الجلسات ومسار بذور SVG الأحدث غير متحققين.

جرد القراءة أكد تطابق 38 أصلًا ونسخها المحلية في iCloud، وسلامة أرشيف r2 وملفاته
الخمسين. سجلّا HTML وZIP الخاصان ما زالا بالإصدار1؛ جرد خاص جديد يجمع المواقع
والبصمات دون إعادة تجميع الوسائط. مزامنة iCloud وتطابق الجديد وحفظ r2 فيه غير
متحققة. المستودع المحلي القديم المختلف وملفاته غير المتتبعة حُفظت كما هي.
المالك يفتح المستقبل يدويًا برسالة الافتتاح؛ عليه التحقق من الجهاز والمجلد وقراءة
المصادر والأصول والأدوات قبل التنفيذ. لا Easy Life أو تشغيل ليزر أو شراء أو إرسال أو نشر.

## Design-to-cut environment in progress; Corel installer completed — 2026-11-13

Owner authorized saving current progress without Easy Life. [Current environment, live proof and remaining gates](docs/research/2026-11-13-design-cut-environment-progress.md). This later execution checkpoint supersedes the earlier research-only/no-install and unavailable-live-preview statements for the actions recorded here; all dated history remains. The ordinary conversation terminal is on the old M2/8GB Mac. Guarded new-Mac readback confirmed M6/32GB/macOS 27.2.1 and about 144 GB free; existing Blender 5.2.4 and LightBurn 2.2.01 were preserved without reinstall. The official notarized universal CorelDRAW 2026 desktop bootstrap ran on the new Mac, No Serial/Trial was selected, the owner entered the password locally, and the installer reported successful completion. Actual Corel first launch, account/trial activation and EULA gates remain unverified; no purchase or new subscription.

A real in-app-browser r2 preview rendered on the old Mac through temporary local serving: white product, extruded default A, 40×61.8589 mm and 4.5 mm thickness; runtime reported 755 matched vertices and about 0.00007 mm maximum deviation. This is observed rendering/digital geometry evidence, not artistic or manufacturing approval. Unitless editable SVG sources do not have the same X/Y mapping as the physical-mm r2 paths; do not silently stretch or treat them as canonical mm. Three proof-matched mm import-review seeds and a manifest are being prepared privately with originals preserved. A separate 50×50 mm calibration path exists; actual Corel→SVG→LightBurn scale proof remains pending. Corel SVG edits do not yet update the r2 3D proof automatically.

Remote control timed out twice and was recovered; concurrent GUI changes have an unproved cause, with an owner coordination question pending. Continue only after coordination and verify actual Corel readiness, selected-artwork identity and the bounded mm round-trip. Final cut/assembly/LightBurn deliverables follow owner choice and scale verification. No general name/logo workflow, laser connection/transfer/frame/fire, storefront/customer send, Mashq renewal, Easy Life or overall completion is claimed.

## Mac vector-editor setup brief prepared — 2026-11-13

[Verified CorelDRAW/LightBurn setup and workflow brief](docs/research/2026-11-13-coreldraw-mac-lightburn-setup-brief.md).
Owner requested instructions for another conversation, not execution here.
Verified the Mac desktop trial route, distinguished the web/App Store options and
confirmed SVG/AI transfer on Mac with the direct Corel macro documented for Windows.
Existing r2 artwork/proof remains unapproved. No software download/install/purchase,
account or license action, new design approval, LightBurn import or machine/store operation.

## Calapres workstreams reconciled; proof interface corrected — 2026-11-12

[Active work and next actions](docs/handoffs/2026-11-12-calapres-active-work.md).
Repeated owner summaries were reconciled with current sources, without restarting
the lettering work or adopting a shipping alternative. Existing three lettering
drafts remain unapproved; interface r2 fixes bounded numeric input and persistent
model-load errors, with targeted code-behavior checks passed and live in-app rendering
still unavailable. Same artwork/base geometry and private version history preserved.
Calapres mailbox-wide review at 11:46 Riyadh found no newer matching incoming
OTO/Mwwared reply after the verified 11 November send. Keep Onwan Free and the
partial-building-field diagnosis; no new test/Sync/send is justified by this review.
No final cutting approval, LightBurn import, laser/store or original-project/iCloud write.
## Offline acrylic lettering review — 2026-11-12

[Current bounded progress and validation limits](docs/handoffs/2026-11-12-acrylic-lettering-review.md).
Three new editable curve directions, same-path extruded proofs and numbered mm references
are private visual drafts pending owner selection. Existing v8-derived geometry retained;
older v2c-only instructions are historical. Geometry checks passed; narrow features remain
subject to fabrication review. In-app UI testing was blocked by local-file browser policy,
native Blender crashed during Metal startup, and writes to the original project folder were
denied. Independent private review deliverables exist; no new BLEND, original-folder/iCloud
write, manufacturing approval, LightBurn import or laser/store action is claimed.



## Calligraphy, current 3D proof and Mashq cancellation handoff — 2026-11-12

[Detailed continuation and evidence limits](docs/handoffs/2026-11-12-calligraphy-mashq-continuation.md).
Newer local Blender templates, three preview revisions and v8-based interactive proof exist;
do not restart from the older v2c-only packet. Arabic monogram aesthetics remain rejected and
unapproved. CorelDRAW is proposed, not purchased/installed here; current Apple trial length is
unverified. Mashq Studio auto-renewal was canceled through its official Stripe portal on
11 November; service ends 3 December 2026. Do not repeat cancellation. Mail filtering remains
advice only. Preserved 38 exact active files privately with hash readback; cloud upload, complete
external Blender dependencies and old attachment coverage remain unverified. Native local-thread
creation is unavailable; draft-link fallback only, no new receiver submission claimed.



## Shipping/address handoff preserved; local receiver draft link prepared — 2026-11-12

Owner invoked Handoff. [Compact continuation](docs/handoffs/2026-11-12-shipping-address-continuation.md)
and [material knowledge record](docs/handoffs/2026-11-12-shipping-address-knowledge.md) preserve
market/accounting history, consequential tests/failures, reversals, vendor messages and exact
current boundary. Last live result remains11November: three address fields fixed, building
still wrong, Onwan Free, synthetic1012 cleaned up. The approved571-word reply and two images
were SENT once at11:09 in ticket125612; do not recreate a draft or resend. No12November mailbox
review or new experiment was performed.

Read-only history was reviewed in bounded chronological ranges; private originals and exact
artifacts copied/hash-verified locally, with explicit original-image and cloud-sync limits.
No native local-thread management tool is available. A documented desktop new-local-composer
link and verified local continuation file are prepared; receiver creation/submission/readback
NOT performed or claimed. Private receipt binds source cutoff/publication to this delivery status.
No source rename/archive/delete, Easy Life, vendor/customer send, plan/access/production change
or shipment occurred during handoff. After opening/submitting the prepared local continuation,
review newer vendor replies first; any new reply needs full owner review before Send.

## Laser/3D handoff refreshed — 2026-11-12

[Compact continuation and delivery limits](docs/handoffs/2026-11-12-laser-3d-continuation.md).
Owner reports an existing new receiving chat; its identity/submission is unverified and no native
local thread tool is available. Do not create duplicate receivers. v2c private archive hash was
rechecked unchanged; still an unapproved visual draft, no new implementation or laser/store action.
Preserve newer Calapres work and source chat. Existing original/source/cloud gaps remain explicit.


## Owner-approved OTO reply sent with two images — 2026-11-11

Owner explicitly changed the preceding draft-only instruction to «ارسلها انت» for the exact
prepared reply. Sent once at11:09 Riyadh in the same ticket125612 conversation, solely to
support@tryoto.com. Before Send, verified unchanged571-word text and two completed synthetic
comparison images. Sent-folder reopening and the outgoing message's own headers confirm sender,
recipient, date, subject, full text match and both attachments. No duplicate/scheduled send.
[Dispatch proof and scope](docs/research/2026-11-11-oto-reply-sent.md).

This supersedes earlier owner-will-Send/draft-pending state for this exact reply only. Dispatch
is not receipt, technical assignment or a completed building fix. No new test, Sync, subscription,
access, production change, customer message or shipment. Keep Onwan Free and await a specific
remaining-building correction; future replies still need owner review/approval. Do not resend.

## OTO reply draft saved and reopened; owner will Send — 2026-11-11

Owner completed Gmail reauthentication. Live OTO9November16:32 reply verified from the official
support sender, signed tryoto.com, with ticket125612; link to older308330 remains unconfirmed.
Created native in-thread Reply draft only, sole support@tryoto.com recipient, unchanged subject.
Full571-word Arabic text thanks the partial repair, documents synthetic1012/remaining building
mis-map, requests supported automatic first-import/update correction and explains the value
for national-address automation/Shopify merchants using the same field format.

Exactly two synthetic comparison images finished uploading. Navigated to Drafts and reopened:
new3436-character text matches exactly; normal Gmail quote retained, both attachments present,
no upload progress, RTL confirmed. Draft remains open; NOT sent or scheduled.
[Draft proof/scope](docs/research/2026-11-11-oto-reply-draft.md). Private URL/body/hashes/evidence
are saved privately. Owner reserved Send; do not send/recreate or treat this as technical
acceptance. No plan, settings, address retest, Sync or shipment change. Onwan remains Free.

## Owner requested in-thread reply draft only; Gmail reauthentication pending — 2026-11-11

Owner explicitly requested preparing the complete reply and two comparison images as a draft
in the existing OTO ticket email conversation; he will send it himself. This authorizes draft
creation/attachments only, not Send. Expanded the private text with thanks for the three repaired
fields, the remaining building error preventing full automation, and possible benefit for
Shopify merchants using the same address format without claiming market-wide impact.

Full571-word text and both original image hashes are verified privately. Gmail info@calapres.com
requires reauthentication in the single Codex in-app tab. The password interface is ready for
local owner entry; no password/OTP was requested in chat or stored. No actual Gmail draft or
attachment has yet been saved, and no message was sent. The email thread/recipient still need
live verification after login. Continue the authorized draft then verify persisted body and
exactly two attachments, leave it for owner Send, and preserve Onwan Free/current test evidence.

## OTO repair retested once; building mapping still fails — 2026-11-11

Owner supplied an OTO repair announcement. A single app-origin post-order retest on existing
Onwan Free used public sample RCTB4359, without messages, payment, label, Sync or middleware.
The genuine Onwan write updated Shopify; OTO now correctly updates the detailed address,
dedicated short code and postcode12627. Building still wrongly contains all of address2
(`RCTB4359, Al Dhubbat Dist.`) instead of4359. Full acceptance remains failed.

Synthetic1012 was cancelled/voided/archived with notification unchecked and one item restocked;
paidSAR0. No permanent deletion or paid renewal. OTO cancellation propagation was not reread.
Current live Onwan Free and messages off, OTO auto-shipment off were checked before testing.
No production theme/checkout publication or settings change. Post-order proof does not establish
pre-checkout UX or carrier label correctness. [Result and limits](docs/research/2026-11-11-oto-partial-fix-retest.md).
A complete updated reply and two synthetic-only images are proposed privately, NOT sent; owner
approval and current email-thread verification required. Earlier unsent escalation drafts are
superseded for this technical result. Await a specific building correction before another test.

## Owner requested real mesh relief and retained customization/cutting — 2026-11-02

Owner reaffirmed the purpose is an actual3D internal tool: Arabic names or uploaded SVG logos
as independent protruding acrylic on the slanted product face, adjustable4.5mm thickness, plus
mm-scale cutting paths and alignment jigs for LightBurn. A flat photo composite does not replace
this scope. Owner explicitly authorized continuing the same Claude Blender chat with real
geometric ornament relief, keeping known dimensions, tool chain and prior versions.

Sent message27 through the same single Codex in-app tab; Opus5.5 Max remains selected. Requested
v6 from existing v5 analysis without repeating image/camera research. Convert actual extracted
pattern into applied/exported mesh relief (not normal/bump or unapplied displacement); provisional
0.3mm relief depth remains an estimate and must be adjustable. Keep highest surface within nominal
outer envelope and recess grooves inward to preserve100/70mm widths and125/95mm heights.
Preserve2+2 mabkhara count/provisional layout, independent acrylic, SVG holes, Arabic shaping,
cut-only SVG and jig alignment; do not include body ornament in acrylic cut files. Confirm with
one Arabic-name case and one available SVG logo/design without inventing the Calapres wordmark.
Do not claim a finished UI if delivered tool is CLI scripts only.

Required evidence: same-camera v5/v6 comparison, clay render with textures/normals off, wireframe
or side section with relief depth in mm, actual BLEND/GLB reimported with relief geometry,
per-product dimension audit and bounded name/SVG cutting checks. No laser operation, store,
installation, purchases, permissions or schedules. V6 delivered and reviewed; see delivery update below.

V6 delivery update: Claude message28 completed actual mesh relief, bounded name/SVG cases,
BLEND/GLB/script, clay-before/after, textured comparisons, wireframe/section and cut examples.
Downloaded `mabkhara_v6_relief.zip` via same in-app tab, CRC and safe extraction verified.
ZIP SHA256 `9093ddf1cc8a673de4f814af6aafe28834bb09acb6d28291c23210c290efdcbe`.
Verified private destination `عمل/تجارة/Calapres/Ai-Work/التسليم/2026-11-02-mabkhara-blender-v6/`;
original ZIP and extracted originals at `package/mabkhara_v6/`. Local save/readback verified;
cloud-server/second-device sync not established. Prior versions preserved. No local installation
or execution of downloaded scripts, laser, storefront, payment or permission change.

Codex inspected actual clay comparison: v5 face flat when textures disabled, v6 relief visible;
inspected name/SVG/cut sheet: connected readable Arabic name عبدالرحمن, generic v1 SVG ring/star
fixture with real holes (NOT Calapres wordmark). Producer checks: name66x13.967mm,6 parts/1 hole;
SVG46x45.999mm,2 parts each1 hole; calibration50mm, jig pocket offset0, cut contains acrylic only,
both designs inside safe area. Small name dots~1.8x2mm need physical cut trial before fabrication
acceptance; no trial authorized or performed. Tool is CLI scripts, NOT a completed graphical UI.
Producer used Python bpy5.2.3; equivalent standalone Blender invocation documented but untested.

Independent Codex read-only decode of actual4632088-byte GLB found5 relief mesh nodes and projected
actual vertex positions onto the dominant local face normal with node scale: ~0.30064mm depth
(span includes float/normal precision); confirms geometry independent of material effects.
Check saved privately as `codex_glb_geometry_check.json`. Producer reimport confirms same relief;
total111700 triangles. Decorated mabkhara2/plain2 retained; opposite placement provisional.
Relief in separate MB_Decoration_relief collection; highest cells on outer envelope, grooves
inward0.3mm, parameter --decor-depth. Depth estimate remains unmeasured, colour/contrast not exact.

Producer dimension audit incl relief, excluding tray: heights125mm incl foot/rim and95mm to lid;
tops70x70; widest99.983/99.985mm on0.1mm scan, finer scan99.997/99.994 reported; unchanged fromv5.
Acrylic4.5mm, min/max0.05/4.55 above face. Earlier rounded-edge shrink was corrected and rebuilt
before final checks/renders. Foot, tray, box layout and95mm versus pull-tab105.286 interpretation
remain provisional; no100% physical fidelity claim. New inference must not override known dims.
Next: owner reviews delivered v6/clay/cut examples; any later UI or fabrication work is separate.

Next: inspect actual geometric result and preserve artifacts in a new verified private folder.


## New physical reference photos received; Claude v5 requested — 2026-11-02

Owner supplied actual `صور المبخرة.zip` from iCloud root after authorizing upload to the
existing Claude Blender conversation. It contains23 DNG originals (IMG_3188..IMG_3210), not9.
Verified ZIP CRC, preserved original ZIP and all23 RAW files, made full-resolution JPEG copies
with built-in macOS sips quality90, no retouching. Manifest with original/JPEG hashes saved privately.
Verified destination: `عمل/تجارة/Calapres/Ai-Work/التسليم/2026-11-02-mabkhara-new-reference/`.
ZIP SHA256 `f96e0f4bd97179dd6eb8beeabd19bdcec5837cbe792ff83c19d1b18c9a0ec265`.
Local readback verified; cloud-server/second-device synchronization not established.

Reused one Codex in-app tab, same Claude chat78667554-0b35-4c81-89b0-db7032477c34.
Uploaded19 JPEGs in message21; Claude explicitly confirmed all19 open with none failed.
Uploaded remaining IMG_3207..3210 in message23 with bounded v5 instruction; actual sent message
and ongoing response visible. This supersedes earlier statements that newer reference photos
were unavailable. The23-photo set is new owner-supplied evidence, not proof of identity to every
one of the earlier nine compressed attachments.

Request: use new cream-product photos for shape, actual motif, leather, stitching, bowl and tray;
retain125/95mm heights,100x100/70x70mm dimensions and4.5mm independent acrylic; preservev4 and
all originals. Deliver original/v4/v5 same-angle comparison, ornament close-up, four-face2+2 check,
per-product dimension audit, BLEND/GLB/script/ZIP. Do not force dimensions to fit camera estimates
or claim100% fidelity/calibrated colour. Box95-to-lid versus pull-tab interpretation remains open;
face placement only confirmed if new photos establish it. No manufacturing/store/laser/purchase,
permission or scheduled task. v5 production/review completed; see delivery update below.

V5 delivery update: Claude confirmed all23 images open. Initial analysis ran over32 minutes
without a model; Codex stopped the repetitive analysis and sent message25 directing immediate
bounded build from existing analysis, preserving unresolved v4 assumptions. Message26 completed
v5 and actual comparison files. No model/subscription/permission setting was changed.

Downloaded actual `mabkhara_v5.zip` via same in-app tab. ZIP CRC, safe extraction, GLB header/
declared length, BLEND presence and unchanged acrylic cut paths independently checked locally.
ZIP SHA256 `c431134fe10e9527ffe3768a44b3c52f65c7a9b77e1dfee9230311b18c737a92`.
Saved ZIP plus original package under verified private destination
`عمل/تجارة/Calapres/Ai-Work/التسليم/2026-11-02-mabkhara-blender-v5/`.
Package includes BLEND, cream GLB, script, audit/comparison table and three comparison PNGs.
Reference index lists23 names but source JPEGs themselves are NOT bundled in the v5 ZIP;
all23 actual DNG/JPEG originals remain preserved in the separate new-reference folder above.
Local save/readback verified; server/second-device sync not established.

Codex visually inspected actual overall, decoration-close-up and four-side PNGs: v5 replaces
old blurred tile with clear octagonal/interlaced pattern, cream surface, thread between dark holes;
four-side sheet shows2 patterned/2 plain. Producer also adds16-hole bowl grille, smaller lid tab
and rounder panel edges. v4 and v5 use same render camera/lights; actual photo at left is only a
reference at a DIFFERENT camera angle, not a registered silhouette match. Refuse100% fidelity.

Producer evaluated-mesh audit (not physical acceptance): mabkhara125mm incl rim, box95mm to lid,
tops70x70, widest sections99.983/99.985mm (nominal100; about0.02mm difference), acrylic4.5mm.
Pattern is colour/bump TEXTURE, not geometric relief; photo's handmade stitches are more wavy,
contrast/colour differ. Foot and left/right patterned placement remain provisional; box face
layout, tray and lid thickness unchanged/unconfirmed. Pull-tab top105.286mm excludes95mm lid
height. Photo cell/proportion analysis is assumption-dependent; do not adopt its final categorical
claim that a single cell measurement proves owner height/base wrong. Known dimensions remain
constraints; only specific unresolved details may need later clarification. Next: owner reviews
actual before/after images; do not restart scanning/device research, broaden edits, cut or publish.



## Owner correction: one-off geometry, existing dimensions, Opus Max continuation — 2026-11-02

Owner clarified this is one-time product geometry preparation, not recurring capture. Do not
recommend scanner purchases or professional scanning as a prerequisite. He already gave dimensions
in the same Claude web conversation: messages1/3 specify mabkhara125mm, box95mm, bottom100x100mm,
top70x70mm; message10 explicitly includes the foot in total height. Message1 says stitch area,
detailed depths and lid were not measured. Existing dimensions must be used before asking again.

Opened and read those actual messages through the same in-app tab. Current model selector verified
Opus5.5 Max; sent an authorized bounded audit/improvement request in message19. Require per-product
world-space geometry checks, not overall tray/set bounding box or SVG self-consistency alone;
compare owner values/before/after and deliver only real fixes in v4 while preserving earlier files.
Do not force unmeasured visual details into claimed measurements. The v3 script interprets100mm
as the widest section above the foot, with foot_bottom82mm estimated; this interpretation is not
proof the owner measured that location. Audit/review completed; see the v4 delivery update below.
No new device, purchase, subscription, permission, laser operation, Shopify change or monitor.
The nine new photographs still have not reached Claude. Do not claim Max fills missing evidence.


Delivery update — v4 completed and downloaded through the same in-app tab. Actual ZIP CRC,
safe extraction and local readback verified. Preserved ZIP plus original package under
`عمل/تجارة/Calapres/Ai-Work/التسليم/2026-11-02-mabkhara-blender-v4/`.
ZIP `mabkhara_v4_audited.zip`, SHA256
`b8e58d11ee3041c09b9e8c0cc1ecc64814835dab3b3de38431dd37b46ce3d19d`.
BLEND, GLB, script, given/v3/v4 table, dimensioned PNG/PDF views and photo comparison delivered.
Previous versions retained. Local save verified; server upload/second-device sync not established.

Producer evaluated-mesh audit reports mabkhara height126.10 ->125.00mm including metal rim,
widest section101.45 ->100.00mm, top71.60 ->70.00mm. Box lid73 ->70mm and widest section
98.42x99.67 ->100x100mm; height95mm remains to lid top, excludes pull tab108.29mm.
Cause: earlier dimensions applied to skeleton before projecting panels, rim and edge rounding.
These are producer audit results, not independent physical acceptance. Codex inspected actual
comparison PNG: visible height/proportion, texture and colour mismatch remains; not 100% fidelity.
Claude's camera fitting suggests photo dimensions differ, but this is inference dependent on
picked points/camera/shape assumptions, NOT proof owner measurements are wrong or that100mm
measurement location is settled. Do not adopt its categorical conclusion without physical evidence.
Foot, lid, bowl, stitching and tray remain estimated; v4 foot changed from~81 to~71mm estimated.
Mabkhara two patterned/two plain retained, opposite placement provisional; box distribution unconfirmed.
Nine newer cream photos still not received by Claude. Max did not resolve missing references.
Next: review v4 comparison and resolve only specific remaining ambiguities before accepting fidelity;
do not request all known dimensions again, buy scanners, cut, publish or activate operations.

## Physical capture recommendation for mabkhara fidelity — 2026-11-02

Research/advice only after owner asked whether buying a scanner or iPhone LiDAR can guarantee
100% resemblance. No device/app purchase, installation, service order or new Claude message.
Apple Object Capture docs describe multi-angle photogrammetry; LiDAR can help low-texture areas,
but reflective surfaces and repeated/symmetric patterns remain challenging. Do not promise a
phone LiDAR capture resolves the leather relief/stitching/metal bowl at manufacturing accuracy.
Professional example verified on manufacturer's site: Artec Spider II blue-light scanner claims
up to 0.05 mm accuracy and resolution, not guaranteed whole-workflow accuracy on this product.
Proposed route: supplier CAD if available, otherwise professionally captured geometry plus
close-up calibrated texture/color photography and measured dimensional checks. Define acceptable
error per use (visual/AR versus cutting/manufacturing); do not use an untestable 100% claim.
For one product, evaluate a scan service on the actual sample before buying hardware. No local
service provider, quote, scanner purchase or acceptance tolerance was selected/approved.

Sources read: https://developer.apple.com/documentation/realitykit/capturing-photographs-for-realitykit-object-capture ; https://developer.apple.com/videos/play/wwdc2023/10191/ ; https://www.artec3d.com/portable-3d-scanners/artec-spider .

## Mabkhara physical-reference correction and Claude Blender continuation — 2026-11-02

Owner confirmed the mabkhara has exactly TWO decorated side faces and TWO plain side faces.
This is a product-fidelity constraint; adjacent/opposite placement is not confirmed. Do not
apply it to the separate box without its own evidence. Nine owner reference images are visible
in the source chat; their supplied temporary paths are absent from this Mac, so attempted Claude
uploads failed and were removed from the draft. Do not claim these originals reached Claude or
were independently archived/synced. Do not substitute inferred imagery for those originals.

Owner authorized continuing the existing Claude web chat:
https://claude.ai/chat/78667554-0b35-4c81-89b0-db7032477c34 . This is the Blender design conversation,
not the prior Claude Code connectivity handoff. Reused one Codex in-app browser tab. Sent exact
owner correction plus image descriptions and an explicit disclosure of failed image uploads.
Claude's visible Blender inspection reports v2c actually had three decorated faces and one plain.
The v3 inspection reports front/back plain and left/right decorated; this opposite placement is
provisional and configurable. First four-view render visibly agrees with the 2+2 count, but showed
floating stitching from the hidden box. Claude is rebuilding after splitting stitching by product;
updated files and corrected final render remain pending at this checkpoint. Preserve v1/v2/v2c.

Do not claim 100% photo/manufacturing fidelity: new originals have not reached Claude, motif/color
still rely on older references, several dimensions remain estimated, and physical measurement
ambiguities remain. No production publication, cutting, shipment, payment, permission change,
new monitor, Easy Life or Captain activation. Next: finish and inspect Claude's corrected v3
four-view render and actual BLEND/GLB/package; preserve delivered artifacts in verified project
Ai-Work storage, keeping local save distinct from confirmed cloud upload.

Delivery update: Claude completed v3, re-rendered after the stitching fix, and delivered the
ZIP, BLEND, beige GLB, script, final four-view sheet and a low-resolution alternate-layout sheet.
Codex downloaded the actual ZIP through the same in-app tab, verified ZIP CRC and local readback,
and inspected the delivered four-view PNG: exactly 2 plain/2 decorated faces, no floating box
stitching. The packaged verification JSON reports the same per-face assignment; this is producer
verification, not independent manufacturing acceptance. All four panel faces carry stitching.

Locally saved under verified iCloud project path:
`عمل/تجارة/Calapres/Ai-Work/التسليم/2026-11-02-mabkhara-blender-v3/`.
ZIP: `mabkhara_v3_two_patterned_sides.zip`;
SHA-256 `eaddc4b1c09b9c771cc2608497fc908e87241890b2550e4a3d6af0aae4cd7803`.
Extracted originals retained under `package/`; actual render
`package/out_v3/mabkhara_four_sides_v3.png`, BLEND and GLB alongside it.
Local existence and byte identity verified; server upload/second-device sync not established.
No old version was removed. The new nine source images remain unavailable as local files.

Current limit: 2+2 correction is delivered, full resemblance is NOT approved. Default decorated
left/right is provisional; alternate left/back can be selected. Motif remains low-resolution
from the OLD oblique source and cream color from new photos is not matched. Box kept unchanged
(3 decorated/1 plain) because owner correction explicitly named only the mabkhara. Do not claim
this box distribution is correct. Panel relief and several dimensions remain estimates.
Next: make the nine new owner photographs available to the same Claude conversation, then replace
motif/color and settle face placement from evidence without rerunning the completed 2+2 repair.

## Laser/acrylic and product3D continuity imported — 2026-11-02

Owner requests merging the separate LT630/3D conversation into existing Calapres continuity.
[Detailed record](docs/handoffs/2026-11-02-lt630-acrylic-3d-merge.md) and
[coverage/originals ledger](docs/handoffs/2026-11-02-lt630-acrylic-3d-evidence.md).
Actual product operation is through-cut acrylic names/logos glued to leather; model125/95mm
heights and100/70mm widths are owner-supplied, squaredepth/foot/panel/tray details estimated.
Latest v2c Blender/GLB/sourceSVG package is privatelyretained under approvedAi-Work/التسليم;
owner's exact-fidelity requirement remains unmet. No mobileviewer, Shopify3Dpublication,
configurator or order-to-laserautomation was implemented. Next: detailed straight productphotos
and measurements, then continue existingdraft; keep single-burner offer/otherCalapreswork intact.
Historical laserconnection is not readiness: powerfault/extraction/interlock status unknown;
no firing until physicallyverified. Sourcechat remains deletion-unsafe:64originalpaths unavailable,
earlier exhaustiveassistant/toolreview incomplete, cloud uploadunverified. Nochatmerge/deletion,
storemutation or EasyLife invocation from this preservation.


## Transfer to Claude Code at owner request — 2026-11-01

Owner explicitly requested delivery of the current problem to Claude. The full bounded technical
handoff was sent to authenticated, locally installed Claude Code; its successful reply confirmed
the objective, only actual repair, evidence limits, outstanding update/restart verification, and
safety boundaries. No repair execution occurred during the receipt turn. Local resumable session:
`67fe3d38-9d8d-458c-ae45-84c69cc506b0`. Mobile/Desktop Claude UI synchronization was not verified.

Detailed packet and receipt: [Claude connectivity transfer](docs/handoffs/2026-11-01-claude-codex-connectivity-transfer.md).
Do not treat this transfer as resolution or as deletion readiness. Owner has not confirmed the
manual update/restart steps. Preserve ongoing work and proceed from the exact pending action.

## Official connectivity research and live diagnostic — 2026-11-01

Owner requests the correct root remedy, without substituting remote desktop or claiming a 100% guarantee. Official Remote connections and troubleshooting docs reviewed. Both desktop/mobile should be current; host must remain awake/online and Remote Control enabled. Signing out disables Remote Control without removing pairings. For a stuck terminal, reopen its panel first; restart the desktop app only after active chats finish. Do not reset pairings, delete profiles or change networking speculatively.

The desktop-bundled CLI is 0.166.0-alpha.5.1. Its supported `doctor --network-only` succeeded: config loaded, no proxy environment, provider HTTP reachable, Responses WebSocket upgraded successfully (HTTP 101). Full read-only doctor: 21 OK, zero failed checks; desktop app-server initialized, installation and databases healthy. Thread inventory warnings (missing DB entries / duplicates) are not proven connectivity causes; no cleanup attempted. Ephemeral background-server idle is not proof of a broken desktop host. These are current checks, not proof that an intermittent outage is permanently fixed.

Previously corrected computer-use executable path remains the only demonstrated repaired defect. No app restart/update, pairing change, security change or external diagnostic upload performed. Native desktop-app UI control remains denied by tool safety; do not bypass. Next practical action: check for desktop/mobile updates, then fully quit/reopen the desktop app after active work ends, and verify the existing phone connection plus browser and terminal. If the prolonged outage returns, correlate its exact timestamp and error with app logs and use official feedback/support; do not promise a permanent fix without that evidence.

Sources: https://learn.chatgpt.com/docs/remote-connections ; https://learn.chatgpt.com/docs/reference/troubleshooting ; https://learn.chatgpt.com/docs/changelog

## Owner correction: root connectivity diagnosis, not remote-desktop substitution — 2026-11-01

Owner explicitly paused phone remote-desktop setup: investigate why Codex host/browser/terminal
connections stop while Mac remains running. Do not ask him to install Screens as the root fix.
Phone Tailscale peer did become online and direct ping succeeded; phone GUI remains untested.

Read-only app logs revealed a concrete computer-use MCP startup failure (file not found).
Existing user config command was a relative bundle path with cwd="."; target signed executable
exists under ~/.codex/computer-use. Corrected ONLY that existing entry's command and cwd to
absolute existing locations. Restricted local backup retained under ~/.codex/backups; no config
contents/secrets copied to GitHub. Isolated stdio MCP initialize after correction returned a
successful response, then that diagnostic child was stopped. This fixes the demonstrated launch
path defect; it does NOT establish permanent repair of browser routing or remote host access.

Only today's app diagnostic logs are available. They show 15 pubsub closes, each followed by
transport reopen within roughly5–11seconds; local app-server connected at startup with no
subsequent logged disconnect transition. No recent app crash report. Sleep already disabled,
current Wi-Fi signal strong and no configured HTTP proxy. Wired USB Ethernet link had a
self-assigned address; no network settings changed and no causal attribution made. Missing
browser route/frame errors are distinct from pubsub/host/terminal state. No crash or long host
outage cause established from this run. Do not conflate short recovered streams with the owner's
reported long outage. No app restart, private worker, security change or desktop-control bypass.

Next dependency: owner asked for approximate time and displayed error of the last long outage
that required waiting to return home; correlate if retained logs cover it. If outside retained
logs, explain evidence gap rather than inventing cause or calling this complete. Existing
browser recovery procedure remains available but is not the permanent root-cause resolution.

## Browser disconnection recovery and independent access pending — 2026-11-01

Owner is on mobile and requires recovery without waiting to return home. Reproduced stale
browser.user-unavailable error, then recovered via supported cua_repl.js_reset followed by
getTab of the existing in-app browser2/tab2. Returned to OTO pricing and read rendered account
content successfully; marked the same tab for handoff. No extra tab or external browser.
For this exact error, perform that recovery before asking owner to visit desktop. A stale tool
binding is not proof the Mac or browser is offline. Do not kill/restart the app or clear browser
profile/cookies to recover a tool binding. If another failure occurs, use documented
browser-troubleshooting guidance and current inventory; do not loop unchanged retries.

Read-only OS diagnosis: AC system/display/disk sleep already disabled and keepawake assertion
present. No sleep setting changed. Current-thread app logs include missing route/frame and CDP
errors; no permanent application fix established. App UI access to com.openai.codex was denied
by Computer Use safety; no alternative UI-control bypass attempted. Version read from local
metadata; no update/restart was performed. Existing Tailscale was Running/online and existing
macOS Screen Sharing service was enabled. Read-only protocol connection to loopback and this
Mac's existing private Tailscale interface succeeded (RFB banner). No new listener, credentials,
sharing permissions, firewall rule, public tunnel, daemon or worker was configured.

Independent phone-to-Mac GUI access remains untested. No iOS peer was listed in current
Tailscale status; owner asked asynchronously whether Tailscale is installed/logged in on phone.
Next: connect the owner's phone through the existing private network and use a compatible Mac
screen-sharing client; owner enters credentials locally. Do not claim end-to-end recovery or
permanent resolution before successful phone GUI access. Historical OLEEL payment inspection
remains pending, separate from this connectivity blocker. Captain and Easy Life stay stopped.

## Shipping fee scenarios verified and calculated — 2026-11-01

Aramex OTO wallet can use Free; a paid subscription is not mandatory for that route.
Fastlo own-contract bridge needs Launch+. Verified monthly Launch50/100/250 tiers and
separate overage; OTO-rate labels are unlimited per plan table. Private exact-source and
rounded volume/mixed-carrier scenarios saved in existing iCloud shipping comparison folder.
Do not publish private Fastlo commercial rates or claim a final VAT-normalized winner.
[Pricing evidence and limits](docs/research/2026-11-01-fastlo-own-contract-versus-oto-wallet.md).
No subscription, wallet funding, shipment or order executed.

## Customer-choice carrier requirement inspected live — 2026-11-01

Owner requires visible carrier-brand choice at checkout. Live Shopify plan: Basic; General
profile has two free-domestic manual tiers, no carrier choices. Unsaved calculated-rate dialog
reported no carriers/apps available for the zone; discarded. Existing-cart checkout preview
showed only free domestic delivery; no contact entry, cart change, order or payment. Preview
URL carried a theme-preview parameter; live admin independently confirms configured rates.
Named manual choices are feasible; automated OTO checkout rates/service mapping unproved.
Do not upgrade or restrict to Fastlo based on assumption. Preserve physical-ready manual labels.
[Evidence and limitations](docs/research/2026-11-01-oto-carrier-inventory.md).

## OTO checkout options clarified — 2026-11-01

Carrier availability inside OTO is separate from customer-facing Shopify checkout options.
Named manual rates are supported by Shopify; automatic live OTO carrier-rate publication was
not established from the connected-channel form. Do not promise all 21 calculator services at
checkout or assume a named rate automatically selects/books its carrier. Sources and limits in
[OTO inventory](docs/research/2026-11-01-oto-carrier-inventory.md). Read-only; form canceled.

## OTO complete carrier inventory read — 2026-11-01

Live own-contract catalog contained 433 integration cards (not distinct Saudi wallet carriers).
Riyadh→Riyadh prepaid synthetic calculator result contained 21 services across 15 brands;
carrier filter confirmed the same list. Full catalog and route limitations are recorded in
[carrier inventory](docs/research/2026-11-01-oto-carrier-inventory.md). No activation or purchase.

## Additional owner-requested verification — 2026-11-01

Verified the live Free account can preview both Launch and Growth courier prices without
subscribing. For the same synthetic Riyadh-to-Riyadh prepaid 5kg/20cm-cube sample, neither
paid-plan preview returned Fastlo. Both previews showed other courier prices and upgrade
buttons; none was clicked. This rules out claiming a subscription is necessary merely to
inspect those previews, but does not prove worldwide or account-independent Fastlo absence.

A Jeddah text entry followed by Show shipping prices retained Riyadh as the result destination;
therefore no accepted intercity quote or intercity availability conclusion is claimed. Fastlo
remains visibly listed in the own-contract catalog, whose banner requires Launch or above.
Clicking its name did not expose a new pricing detail. One focused official-domain search
returned no result. The remaining gap is an explicit OTO-wallet Fastlo quote or authoritative
availability confirmation, not payment for access to the calculator. No purchase, plan change,
label, shipment, order, funding, integration or message was made.

Owner correction: use the supplied offer as the comparison baseline; do not block this price
comparison on its historical validity. No operational adoption of that offer is implied.

## Fastlo direct contract versus OTO wallet comparison investigated — 2026-11-01

Owner supplied a private OLEEL-addressed Fastlo offer and requested the same-carrier comparison:
direct Fastlo transport plus OTO bridge versus Fastlo purchased from OTO wallet. Offer is dated
Feb5 with seven-day validity; no current applicability or transfer to Calapres assumed. Original,
exact rates and calculations are privately preserved/hash-verified. Do not publish commercial
quote amounts or confuse incoming orders with permission to issue labels.
OTO Free-account price calculator returned no Fastlo row for the explicit Riyadh→Riyadh prepaid
5kg/20cm-cube sample. Fastlo was present under own-contract Shipping Partners, requiring Launch+.
No universal availability/absence claim, other-carrier substitution or intercity quote. Jeddah
input was not accepted as a selected city and the edit was canceled. Current own-contract bridge
pricing is tiered monthly plus overage, not a remembered universal per-label amount. Exact VAT
and same-carrier wallet rate remain unproved, so no final savings conclusion is justified.
[Research and next data gate](docs/research/2026-11-01-fastlo-own-contract-versus-oto-wallet.md).
No vendor send, label, shipment, wallet, plan, contract activation, order or mapping change occurred.
Captain/Easy Life stay stopped; preserve prepaid/manual physical-readiness release constraints.

## Complete Respond inquiry submitted with owner's explicit authority — 2026-11-01

Owner directed sending all questions using his designated Gmail. Official Email us form was
submitted once with that address as reply contact and the storefront's public business phone.
No direct vendor mailbox was verified; the owner was told this is a form submission, not Gmail
Sent mail. Exact pre-submit body readback confirmed 12 sections / 7,274 characters. The official
post-submit thank-you confirmed acceptance; human receipt, ticket and email reply are unproved.
The full text and screenshot are privately saved/read back; personal sender address and inbox
contents are excluded here. [Delivery record and full topic checklist](docs/handoffs/2026-11-01-respond-complete-inquiry-sent.md).
Next gate is the written response plus technical evidence against all 12 sections; no monitor,
subscription, trial, integration, migration, customer message or billing change was created.
Captain remains paused and Easy Life stopped. Preserve all current operations.

## Provider-owned Shopify notification path is a hard selection gate — 2026-11-01

Owner rejects recreating a user-maintained middleware path for Shopify order WhatsApp templates.
Require ready-made provider-supported order events, personalization, approved-template sending,
status/failure visibility and recovery responsibility. API/webhooks internally do not disqualify
a provider-maintained connector; mere documented integration or Meta template approval does not
prove transactional delivery. Respond's reviewed Shopify recipe uses Zapier and does not pass
this gate. No final platform selection or Advanced purchase is justified yet.

Owner reports seeing Respond approved in Shopify; exact page/badge remains unidentified and link
was requested. Focused search and App Store results did not establish Respond's own listing; no
universal absence claim or substitution of similarly named apps. Shopify's Built for Shopify guide
covers performance/design/integration, not guarantee of the exact notification path.
Historical Oct26 handoff records failed messages and owner-reported absent confirmation, but no
complete execution/error proof of middleware as cause; primary-vs-shipping phone was a hypothesis.
A separate old delivered owner canary is limited evidence, not acceptance of real new-order flow.
No retest, send, account change, install, subscription, migration or shipment occurred. Captain
remains paused and Easy Life stopped. [Requirement and evidence](docs/research/2026-11-01-native-order-notification-requirement.md).

## Owner prioritizes provider-maintained native integrations — 2026-11-01

Owner wants ready-made supported integration rather than custom intermediary maintenance; do not
sell Salesforce as an Advanced benefit for his use. Current native HubSpot documentation was
read: Growth+ supports viewing/editing selected contact properties and contact-field sync from
HubSpot updates/creation, with email/phone matching and setup. It is not proof of full CRM object,
Shopify order or personalization sync; no private HubSpot account was inspected or connected.
The reviewed official Shopify recipe uses Zapier, not proof of a native Shopify-certified app or
accepted letter/card integration. No universal absence claim is made. Native versus custom is
about provider implementation/maintenance responsibility, not whether APIs exist internally.
Respond remains conditional, not adopted; Advanced is not justified by HubSpot alone. No setup,
subscription, send, install or migration occurred. Captain and Easy Life remain stopped.
[Native integration fit](docs/research/2026-11-01-respond-native-shopify-hubspot-fit.md).

## Exact Growth versus Advanced feature matrix read — 2026-11-01

Owner asked for the substantive plan differences. The current official pricing comparison's
rendered check/minus cells were read directly in one Codex in-app tab. Both include ten users,
text AI Agents, Workflows, advanced reports, Developer API, n8n/Zapier/Make, HubSpot, MCP, export
and call recording/transcription/summary. Do not present these as Advanced-only.
Advanced adds Multiple Workspaces (numeric allowance unproved), HTTP Requests Step, Webhook Events,
AI Agents for voice calls, Salesforce, phone/email masking and SAML SSO; base AI credits double
from 10,000 to 20,000 at the 1,000 MAC tier. AI answering calls is distinct from shared call
recording/summary. Developer API access is distinct from HTTP calls inside the workflow/agent.
This is a feature/eligibility comparison, not proof of smarter Arabic or exact Shopify fields.
No subscription, send, setup, plan change or migration occurred. Captain and Easy Life remain
stopped. [Exact Arabic matrix](docs/research/2026-11-01-respond-growth-vs-advanced-exact.md).

## Current Chatwoot plan and Respond multi-brand economics verified — 2026-11-01

Read-only live Chatwoot billing and its payment portal confirm Business Cloud with one paid
seat. Exact recurring charge, renewal and paid-invoice summary are in private iCloud delivery;
no billing-session URL, payment method or invoice identifier is stored here. No billing action,
renewal change, cancellation, payment, customer send, Captain activation or migration occurred.

Respond Advanced supports multiple Workspaces under an Organization subscription and ten included
users at the published base tier. A numeric included Workspace allowance was not established;
do not promise five or unlimited Workspaces. Channel documentation explicitly limits each
Organization to five WhatsApp API Channels; more requires support, and Meta limits are separate.
MAC/AI and users are organization-level shared allowances, not a fresh allocation per brand.
Separate Organizations have independent subscriptions. Chatwoot is also multi-channel/per-seat;
brand count alone does not prove Respond savings. Current public Advanced monthly pricing is
near nine Chatwoot Business paid seats before taxes, usage, Meta and implementation differences.

A newly read official comparison article explicitly advertises Arabic human live-chat/call
support, revising the prior absence-of-documentation finding. It says 24/5 in prose but 24/7 in
its table; do not promise Arabic 24/7. Written coverage and escalation remain acceptance gates.
Respond's current plan/brand fit remains conditional on exact Shopify personalization, isolation,
Workspace allowance, aggregate usage, human support and complete exit. Captain remains paused;
Easy Life stopped. [Multi-brand economics and source details](docs/research/2026-11-01-respond-multibrand-economics.md).

## Respond.io acceptance checked: personalization, Arabic support, exit — 2026-11-01

Owner requested a focused read-only check without subscription or channel movement. Public docs
were read in one Codex in-app tab. Shopify Orders access returned a current-account permission
error, so actual order field names/storage and live letter/card text were not inspected. No
account switch, permission change or customer data transfer occurred. Do not claim live readback.

The documented Shopify recipe syncs contacts/order events via Zapier using email; it does not
prove exact item personalization is exposed to humans or AI. AI HTTP skill can read external JSON
but publishing requires Advanced/Enterprise/eligible Legacy and it has no OAuth flow/token refresh.
Potential customized integration is not a ready-made accepted solution or authorization to build.
Respond.io advertises 24/7 human and AI support on every plan; human Arabic support hours and
technical escalation are not confirmed. A translated website is not proof of Arabic staffing.

The migration guide explicitly addresses offboarding to another BSP with the same number and
credit-line release, but account model/WAME and our current number/WABA ownership were not checked.
Do not delete channels, change 2FA or follow a generic migration sequence. Export covers contacts,
conversations and messages; 365 days is a per-request date range, seven days is download validity.
Neither is a retention period. Actual media files, enduring links, destination import and workflow
portability remain unproved. Published terms require an independent content copy and do not
guarantee backup recovery. Written account-specific exit terms and a usable export sample are
needed before commitment; no absolute ownership/zero-loss guarantee is asserted.

Respond.io remains a candidate, not purchase-ready for Calapres's exact requirements. Next gate:
provider demonstration of exact letter/card data with order/item identity and access controls,
written Arabic human support coverage, implementation/maintenance ownership and same-number plus
full-history/media exit. No vendor/customer send, trial, subscription, integration, installation,
export test, order, shipment, setting or permission change occurred. Captain stays paused and
Easy Life stopped. [Arabic findings and acceptance checklist](docs/research/2026-11-01-respond-shopify-arabic-support-exit-gates.md).

## Provider maturity and operational responsibility compared — 2026-11-01

Owner clarified that vendor/company quality, mature operations, support, development and
reliability matter beyond chatbot intelligence and price. New public research in one Codex
in-app tab reviewed independent company reporting plus first-party support/SLA, changelogs
and incident histories. Intercom is assessed as the most established general helpdesk ecosystem;
respond.io is the first long-term fit candidate for Calapres's social B2C operations. This is a
research recommendation, not vendor adoption or proof of superior Arabic or financial solvency.

Respond.io has recent independently reported funding and active product releases; its October
status history includes WhatsApp delivery/inbox and reporting incidents. Intercom has explicit
support targets (not guaranteed) and a 99.8% monthly SLA with exclusions; its US status history
includes Shopify/Fin incidents. Chatwoot remains actively developed with a good published Cloud
availability window; self-hosted operational responsibility and our exact deployment remain
unverified. Unifonic's historical institutional backing does not prove the current agent product
or a Calapres-specific support obligation. Vendor uptime figures are not comparable across
contractual targets, marketing claims, scopes and measurement windows.

Respond.io's third-party BSP deprecation article contains conflicting historical dates despite
a 2026 page date; do not treat it as a new October event or an actionable migration instruction.
Verify channel setup, number ownership and exit route before any contract. No subscription,
trial, connection, migration, upload, vendor/customer send, installation or setting change occurred.
Captain remains paused and Easy Life stopped. Keep Chatwoot operationally unchanged pending an
approved decision. Next gates remain Arabic evidence, exact Shopify personalization, channel
eligibility, written human support/escalation and complete data/media exit.
[Arabic company/platform assessment and source limitations](docs/research/2026-11-01-support-provider-maturity-reliability.md).

## Independent user evidence reviewed, Chatwoot added; no migration justified — 2026-11-01

This supersedes the provisional Fin-first recommendation in the next historical section.
Independent authored reviews were read in Shopify App Store and TrustRadius, and user reports
in Chatwoot GitHub issues. Gartner Unifonic review detail required signup, which was not done.
Blocked review sites/search snippets/AI summaries were not treated as full user evidence.
Respond.io reviews include incentivized entries and duplicate-contact/media complaints; Shopify
merchants report useful Fin order data and mixed update reliability. Neither proves Saudi Arabic
superiority. Chatwoot issue #14853 is an open Captain V2 scenario-language report, not an Arabic
benchmark or a diagnosis of Calapres. Historical backup request #9527 separates database backup
from portable exit; current deployment ownership/backups were not verified in this research.

Recommendation: retain Chatwoot for now, with Captain still paused. This does not endorse its
current response quality or promise a repair. Respond.io is a candidate for channel operations;
Fin is a candidate for Shopify support. Unifonic's Arabic claim lacks independently verified
comparable evidence in the sources accessible here. No alternative is adopted. Data ownership,
complete export, destination import, channel identity and workflow portability remain separate.
[Arabic evidence review and decision limits](docs/research/2026-11-01-independent-support-platform-review.md).
Next decision gate is evidence of Saudi ambiguity handling, exact Shopify personalization data,
and usable full-history/media exit before any subscription or channel migration. No account,
trial, vendor/customer message, data upload, setting, installation, permission, migration or
production test occurred; Easy Life remains stopped. Preserve all previous operational work.

## Long-term messaging platforms compared; no migration adopted — 2026-11-01

Owner requested deep research comparing respond.io, Fin/Intercom and Unifonic on Arabic,
Shopify, data rights and exit portability without a subscription or channel move. Public official
sources were reviewed in one Codex in-app tab; no accounts, trials, customer data uploads,
channel/Shopify connections, vendor/customer messages, payments or permission changes occurred.

Research now provisionally favors Fin for Service / Intercom for native Shopify support and
explicit conversation-plus-attachment export documentation. This revises the earlier informal
respond.io-first preference, not the approved production architecture. Arabic Saudi performance
has not been benchmarked. Fin's Ecommerce shopping role excludes Social in its reviewed FAQ;
Fin Memory documents Messenger/email only, so neither is credited as a proved WhatsApp capability.
Native TikTok DM for Fin/Unifonic was not established. If all three ready-made channels are a
hard requirement, respond.io remains the closer channel candidate, with AI suitability unresolved.

Respond.io documents a 20-message AI context limit and lack of quoted-message/internal-comment
visibility; these directly affect ambiguous-question use. Its Shopify recipe uses Zapier/email,
while real-time HTTP skills require a qualifying plan and tailored integration. Intercom provides
native order data but custom personalization fields/attachments and actual WhatsApp identity/memory
still need acceptance. The reviewed Intercom WhatsApp FAQ contains prior-account deletion wording;
never execute it or call migration safe without a supported preservation/rollback path.

Data ownership, raw export, destination import and AI/workflow portability are separate. Intercom
permits some de-identified Fin model training with a documented opt-out; third-party model training
restrictions do not mean Intercom itself cannot train. Respond.io says messages/customer data are
not used for model training and supplies its DPA on request. Unifonic retains customer data rights
for the customer but public full-history/media exit proof remains incomplete; no provider is
certified suitable for Saudi requirements merely by a marketing statement or hosting region.

[Arabic assessment, primary sources and unexecuted acceptance criteria](docs/research/2026-11-01-respond-fin-unifonic-long-term-assessment.md).
Recommendation is research only. No actual channel account eligibility, commercial quote, model
quality or export/import round-trip was tested. Captain stays paused and Easy Life stopped.
Preserve the latest address alternatives, Onwan Free and all earlier work. Next gate is proof of
Saudi Arabic, personalization fields, channel coverage, account-preserving WhatsApp onboarding,
training controls and complete data exit before any new subscription or migration decision.

## Independent address routes investigated; no architecture adopted — 2026-10-29

The owner asked for a correct method even without relying on current vendors. SPL officially
provides short-code address lookup. A merchant-owned pre-checkout app could use SPL and Shopify's
prefill capabilities, but a secure app backend and independent shipping mapping require new
architecture/access/commercial approval; a public theme cannot safely hold the secret key.
Cart personalization and accelerated paths are unaccepted, so no drop-in code is claimed.

New alternative: Shopify-hosted Flow on Grow+ supports HTTP responses, parsing, stored Secrets
and orderUpdate. It can support post-order address correction without Onwan/n8n/private server,
but does not prefill checkout for the customer. Exact OTO auth/cross-channel access/orderId and
late-update behavior remain unproved; an upgrade alone is not a fix. No credentials, plan,
channel, server, app, send, test/Sync or shipment was created/changed.
[Independent route evidence and gates](docs/research/2026-10-29-independent-address-routes.md).
Keep Onwan Free/renewal off and existing constraints; proposed company messages remain unsent.

## Address alternatives researched; no replacement adopted — 2026-10-29

Onwan is not compulsory. Current primary sources confirm Enwany and Saudi Address Pro as
alternatives with different capabilities, but no reviewed source proves the complete current
Basic→full address→correct OTO structured fields/update path. Enwany's publisher lists OTO and
all-plan support, but derives a code from an existing address after order creation. Saudi Address
Pro advertises code-first SPL autofill, while Basic applicability and OTO mapping remain unproved.
Zoketo's older address article is not enough to overcome current feature/account compatibility
uncertainty. Do not treat another app listing or a paid upgrade as a tested connector repair.

[Candidate evidence and limits](docs/research/2026-10-29-onwan-alternatives-assessment.md).
Keep Onwan Free and paid renewal stopped. No install, plan change, send, new account/access,
customer-account switch, fixture, Sync, label or shipment occurred. Prior company replies remain
proposed and unsent. Next gate is a supported customer journey and OTO mapping, not a blind retest.

## Vendor replies checked; full proposals await owner approval — 2026-10-29

Read-only search across the verified mailbox, including separate conversations and spam/trash,
from22October returned four relevant threads. Latest OTO reply remains27October13:57 Riyadh;
Mwwared direct reply remains23October19:24 plus its20:22 transcript. Current full bodies/headers
confirm no new field specification, correction or firm ETA. OTO promises review; Mwwared's
identified SAR0-extra modification awaits OTO requirements. Do not infer inability to repair.

Prepared complete unsent Arabic proposals: technical escalation in the latest OTO email thread,
and a coordination/format/cost/Free-plan clarification in Mwwared's existing in-app chat. No CC,
new attachments, send, direct vendor introduction or access grant occurred. The owner must approve
each full message and destination before dispatch. Keep Onwan Free/paid renewal stopped and all
native-only/no-customer-message/no-shipment boundaries. No repeated fixture or Sync.
[Scope, conclusion and approval gate](docs/research/2026-10-29-vendor-replies-and-proposed-escalation.md).

## Metricool renewal review blocked by browser access — 2026-10-29

Owner asked about the next bill and whether cancellation would prevent the upcoming charge;
no cancellation or subscription change was authorized. Current Codex in-app inventory had no
tabs, and two single-tab attempts to open the known native plan page timed out on webview
attachment. Troubleshooting was read; no external browser or service/API fallback was used.
Fresh live plan, renewal, pending-charge and cancellation fields remain unverified.

The private 27 October receipt was actually reopened from verified Ai-Work and is explicitly
dated evidence, not a fresh billing readback. Previously inspected official policy described
end-of-cycle cancellation/downgrade and benefits through that boundary; it is not a cancellation
receipt, refund promise, no-debt guarantee or proof renewal is stopped. Exact billing figures,
renewal date, account identifiers and portfolio details stay private.

Metricool is shared across brands; preserve all content and the existing Calapres library/report.
A lower plan can affect API eligibility and brand capacity. No plan, renewal, payment, access,
content, send or scheduling change occurred. Captain remains paused and Easy Life stopped.
[Access limit, evidence and next gate](docs/research/2026-10-29-metricool-renewal-readback-blocked.md).
Next: restore IAB access and read actual native billing/terms. Only after explicit owner choice,
perform the exact account-wide cancellation and verify final renewal status before claiming
a future charge is prevented. Preserve the separately completed Onwan Free change.

## Onwan returned to Free; paid renewal stopped — 2026-10-29

The owner explicitly approved returning Onwan to Free now, keeping the app installed, and checking
Shopify renewal and outstanding charges. Select Free was applied once. Onwan subsequently shows
Free Plan with the25-order allowance; it remains installed and accessible. Native Shopify app
billing now reads `Plan expires Oct 30`, replacing the prior auto-renewing free-trial wording.
The native Plan page no longer displays Onwan in recent paid subscriptions. The previous Growth
period is scheduled to end30October; do not claim that date has already passed.

The post-change upcoming bill shows no Onwan charge line; only separate transaction fees are
present. This confirms no outstanding Onwan charge is visible in the inspected bill, not that the
whole Shopify bill is zero or that all possible unposted usage has been audited. No payment,
uninstall, new access, vendor/customer message, address retest, Sync or shipment occurred.
This explicit owner instruction supersedes the historical keep-Growth direction in0050.
[Executed billing evidence](docs/research/2026-10-29-onwan-renewal-review.md#owner-approved-free-downgrade-executed).
Keep Free while awaiting a supported native address correction; any future paid plan needs a new
owner decision. Preserve the original experiments and existing no-middleware boundaries.

## Native marketing report availability checked read-only — 2026-10-29

Owner requested actual account availability and how to compare Shopify reporting with Metricool,
without changing settings. Authenticated native Growth → Attribution exposes populated Performance
and Path to purchase views. The date filter was set to 27 September–26 October 2026, the same calendar
period as the existing private Metricool PDF; Shopify timezone was not independently verified and
this is not a fresh Metricool audit. Current model is Last non-direct click with a visible 30-day window; the menu also exposes Last click, First click,
Any click and Linear. All/Marketing/Paid/Organic controls and channel/campaign breakdowns are visible.

Ad spend/ROAS/CPA/CAC columns displayed unavailable marks in the inspected period, so populated
paid reporting or complete cost ingestion is not established. Several Unknown traffic rows have
no diagnosed cause. Path summaries are available, but small-sample/test-order limits prevent a
trustworthy customer-funnel or marketing-success conclusion. Owner-paid experimental orders were
not globally removed from reports by the daily-work Orders view. Social clicks, store sessions,
attributed orders and provider event receipts remain distinct evidence; cross-platform attributed
revenue must not be summed as real total revenue or subscription ROI.

The full performance_by_marketing_channel report opened; Export/Print and Add dimension controls
were visible. Its combined-dataset dimension menu did not verify UTM dimensions. A native query
warning dates changed session/search calculations to 21 September 2026; the comparison period spans
that change. The Sessions KPI explicitly filters human sessions while the channel table query
does not have the same filter; do not sum/equate those views or infer a marketing-only decrease.

Later Reports-library navigation was blank, reload timed out and browser runtime recovery reused
the sole IAB tab. Final Growth/Attribution return displayed 504 Gateway Time-out / nginx. This bounded
service failure blocks further library/UTM inspection, not access eligibility or a tracking diagnosis.

Full-report built-in date filtering showed unsaved query changes; Save as was not used and no
report/configuration was saved. No campaign, connection, pixel, permission, privacy, billing,
content, send, purchase or order change occurred. Captain remains paused; Easy Life remains stopped.
Private metrics/evidence stay outside GitHub. [Availability, limits and paired-review use](docs/research/2026-10-29-marketing-reports-live-availability.md).
Next safe action once available: read-only existing acquisition/UTM reporting and timezone check,
matched-period comparison with calculation/filter limits, and separation of test records before
sales conclusions. Agree future UTM names with approved content; this cannot repair historical
attribution and does not authorize settings changes, publishing or new tracking infrastructure.


## Onwan renewal reviewed; no cancellation performed — 2026-10-29

Authenticated native Shopify confirms the Growth trial ends30October, then approximately SAR109
per30days before tax/FX and plus usage. No Onwan line is present in the upcoming bill inspected;
no cancellation penalty is displayed in the reviewed views. Onwan offers a SAR0 Free plan with
limited/manual features. These observations are not a vendor waiver of any possible past charges.
Recommend Free before renewal while the official address correction remains pending, but await
an explicit owner decision: the previous keep-Growth instruction has not been silently reversed.
No billing change, uninstall, vendor/customer message, retest, Sync or shipment occurred.
[Billing evidence and next gate](docs/research/2026-10-29-onwan-renewal-review.md).
After approval verify native Shopify renewal/subscription state, not only the app's Free badge.

## Metricool prepared for Calapres content and analysis — 2026-10-27

Owner requested useful existing-plan Metricool configuration for Calapres and selected both
content preparation and analysis as the priority. General, Facebook and Instagram caption
instructions were saved and independently verified byte-exact after reload; the suitable
existing TikTok instructions were preserved. The brand identity, CR seal, engagement ratio100
and Asia/Riyadh planner timezone were not changed. Owner-review language is prompt guidance,
not a newly enforced publication-approval mechanism.

Three text ideas were saved in native Posts library for the product, personalization and bridal
gifts. Each has an internal note identifying the required original asset and owner review.
Fresh reload and a later return both showed three In progress items; assignment remained
Unassigned, networks blank, no media attached and no publication date/schedule. These are
private preparation ideas, not approved or publication-ready visual posts. No review/send or
publishing action was performed, and the historical MCP five-read allowlist was not expanded.

Saved a reusable Calapres — Content & Performance report template with Summary, Facebook,
Instagram, TikTok, Google Ads and TikTok Ads; unconnected sections were excluded. The first
two chart colors use44271B/DFD4C3 and the title identifies Calapres. Native Metricool logo and
default backgrounds remain; this is not a full custom-branded/white-label report. A later fresh
Reports view retained the template selection and monthly email delivery off. The original
English PDF for27September–26October was generated, downloaded unchanged and reviewed as an
eight-page native artifact; Arabic is not available in the inspected native export languages.

Private analytics and an Arabic interpretation are stored only under verified Ai-Work/التسليم/
2026-10-27-metricool-configuration with the native PDF, exact AI before/after record, three
caption/asset briefs, screenshot and readback receipt. The report suggests an audience/target
geography mismatch and no new content in the period; it does not prove fake followers,
conversion receipt, sales or subscription ROI. Do not publish raw account analytics, report URLs,
financial details or private assets in GitHub.

[Decision0056](decisions/0056-calapres-metricool-content-and-analysis-setup.md),
[applied configuration and recovery](docs/operations/metricool-content-and-analysis-setup.md),
[declarative contract](docs/operations/metricool-content-and-analysis-setup.contract.json).
Next content work is selection of actual approved original media and owner review of the three
text/visual pairs before any scheduling. Platform-specific tagged links can be prepared then
for measurement in the existing GA4/Shopify setup; no new website pixel was installed.
Billing/renewal, paid add-ons, other brands, OAuth permissions/connections, LinkedIn reconnect,
new tracking, customer/staff messages, campaigns and automatic publication remain unchanged.
Captain stays paused; Easy Life stays stopped. One existing working in-app tab only was reused.

## Metricool subscription fit reviewed; no billing change — 2026-10-27

Owner asked about the value of the existing Metricool subscription. Authenticated billing was
read privately and confirmed that it is an account shared across multiple brands, rather than
a Calapres-only purchase. Financial details and payment identifiers are excluded from this
repository. The private readback receipt is saved under verified Ai-Work/التسليم/
2026-10-27-metricool-fit-review; it is a review for the owner, not allocation of the shared bill
to Calapres. No retired marketing project or new financial record was activated.

Current Calapres planner List for28September–27October displayed no scheduled posts; this is
bounded to that brand/view/date range and does not audit the other brands or all-time usage.
The historical decision0036 integration permits five read operations and excludes publishing
and writes. Connectivity alone is not evidence of a running content/marketing workflow.

Official Metricool plan documentation reserves API access for Advanced, while Starter lacks
it and Free supports one brand. A downgrade could therefore remove the current read integration's
API eligibility; it must not be treated as a price-only change. Cancellation/downgrade guidance
was read, but no plan, renewal, payment, connection, permission or content change was submitted.
The next action is the owner's choice between retaining a defined multi-brand/API use, reducing
plan scope or stopping paid renewal. Do not cancel an account-wide subscription by treating it
as exclusive to Calapres or enable publishing merely to justify an existing cost.

[Sanitized fit review and plan-impact references](docs/research/2026-10-27-metricool-subscription-fit-review.md).
Captain remains paused and Easy Life stopped; no customer send, post, campaign or automation
was created. One existing Codex in-app working tab was reused; the owner's other tab was untouched.

## Old Ads cart signal: latency plausible, send failure not established — 2026-10-27

Owner requested diagnosis without retesting or advertising. Official Google guidance gives a
3–24-hour conversion-reporting window; it is not a verified last-event-signal refresh SLA.
At16:48:11 Riyadh only17min29sec had elapsed since the existing16:30:42 add, and the later
16:54:03 clock was23min21sec after it. A direct-navigation diagnostic without a qualifying ad
interaction may not appear as an attributed Ads conversion. The conditional ten-minute
high-volume/Unverified guidance and48-hour new-action guidance do not establish deadlines
for this single event on the pre-existing8August manual action.

Independent Ads Manage -> View event snippet readback confirmed exact send_to
AW-10837488053/KORbCLqxk94cELXj268o matches the native published destination. The snippet
generator's default Page-load option is an installation example, not a saved broad URL rule.
Nothing was installed or saved. Current Shopify Google pixel shows Server + Web / Data Always
On; Google & YouTube overview has three Active connections, six Approved offers and no visible
tracking connection/migration warning. Current cookie-banner selection is31 European regions;
Saudi Arabia was unselected. The region dialog was cancelled. These are current configuration
observations, not the prior session's consent or a transport receipt; historical Saudi-banner
notes must not be promoted into a current blocking diagnosis.

No wrong-label, disabled-pixel or disconnected-app cause was observed. Reporting latency remains
plausible, but the specific cause of the old23October signal is unresolved. No historical
collector request/response is retained; the browser console buffer held current Help UI errors,
not prior storefront transport evidence. Actual send failure is neither established nor ruled
out, and exact Ads receipt/count-once flags remain false. Do not claim waiting status or a zero
attributed report proves loss, and do not infer double sending from Server + Web capability.

[Diagnosis, current readback and official sources](docs/research/2026-10-27-google-ads-cart-signal-diagnosis.md).
A later requested read-only checkpoint after28October16:30:42 Riyadh is reasonable after24hours,
not a promise of a refreshed signal, an attributed count or a per-hit ledger. No automatic
monitor, test, ad activation/click, storefront visit, goal/source/count change, consent change,
installation or permission action was performed. Captain remains paused and Easy Life stopped.
All prior event-only correction evidence, historical ambiguity and newer work remain preserved.

## Latest cart-add Ads receipt remains unconfirmed — 2026-10-27

Owner requested a fresh read-only Ads check of the latest native add at16:30:42 Riyadh, with no
retest or ad activation. Refreshed the correct existing manual action7713642682 and explicitly
selected Today27October2026 so reporting included the test day. The action remained Enabled,
Secondary, Count Every and excluded from the account-default goal; All conversions remained0.
Its exact status popover still showed last event signal23October2026 at5:56PM, rather than a
new27October signal. Ads display timezone was not independently established in this check; the
older date is nevertheless earlier than the test day. Old wrong action954369731 stayed Removed.

This is no positive Ads receipt/count-once evidence for the latest add. It also does not prove
that the event was lost: last-signal status and attributed All conversions are not a raw per-hit
ledger. Keep actual Ads per-hit receipt and exact-once attribution flags false, while retaining
the previously verified native one-add result and event-only correction. No source/count/goal,
tag, campaign, budget or permission setting was saved, and no storefront test, ad click,
checkout, order or purchase was performed. No future activity or reporting time is promised.

[Fresh readback and limits](docs/research/2026-10-27-google-ads-latest-cart-receipt-check.md).
Private native screenshot/readback receipt are saved and read back under verified Ai-Work/
التسليم/2026-10-27-google-ads-latest-cart-receipt-check. The earlier correction and all newer
project work remain preserved. A later authorized read-only status check or ordinary genuine
activity may provide newer evidence; do not generate a new test or activate advertising to
force report counts. Captain remains paused; Easy Life remains stopped.

## Google Ads cart source corrected to the native event — 2026-10-27

Owner-authorized correction is applied and independently reopened. The sole native Google &
YouTube Added to cart destination is the pre-existing Google Shopping App Add To Cart action
7713642682, whose Ads source is a manually configured event. The incorrect broad Page-load
Arabic action954369731 is now recoverably Removed; fresh Ads reload retained its historical row
and showed the manual replacement Enabled. No new action, Count/goal/attribution change or
history deletion was used. This supersedes only0054's prior cart destination/source choice.

Fresh Shopify settings reopening verified the single linked-account destination, additional
custom ID/label unchecked, all six other mappings unchanged, and existing Merchant/Ads/GA4
connections, Google tags, measurement and Enhanced conversions retained. The published native
add_to_cart configuration now exposes exactly one Ads label AW-10837488053/KORbCLqxk94cELXj268o
plus the separate GA4 destination; the old f2qDCMONiscDELXj268o label and legacy GTM container
were absent from inspected script text. The two previously saved exact domain rules were not
changed. Legacy GTM was not installed or activated.

A bounded post-change native Google & YouTube Pixel Helper check recorded only page_viewed and
product_viewed at16:30:21 Riyadh, then exactly one product_added_to_cart after one actual button
press at16:30:42. The original plain-product cart quantity was restored to one; removal appeared
at16:33:43. No checkout, order, purchase, ad activation or synthetic tracking call was performed.
This establishes the tested native event and configured path, not an individual Ads transport
receipt or attributed count-once guarantee. The fresh manual Ads detail still displayed waiting
for conversions; exact Ads receipt and provider deduplication remain unverified.

[Decision0055](decisions/0055-event-only-google-cart-conversion.md),
[configuration, acceptance and bounded recovery](docs/operations/google-cart-event-only-correction.md),
[declarative contract](docs/operations/google-cart-event-only-correction.contract.json).
Private screenshots and readback receipt are saved and read back under verified Ai-Work/
التسليم/2026-10-27-google-cart-event-only-correction. Existing Captain pause, Flows, OTO correction,
private print originals and all unrelated work remain intact. One working Codex in-app tab was
reused; the owner's other tab remained untouched. Next useful evidence is ordinary genuine
Ads tag activity/reporting; do not create an order, activate ads, replay events, switch Count to
One or repeat acceptance merely to force a number into a report.

## Google Ads cart receipt check — specific test remains unproven — 2026-10-27

Read-only inspection of Ads action954369731 found a recent event signal at27October14:10,
matching the minute of the existing page view14:10:25 and cart add14:10:46. It does not uniquely
identify the cart add. The former Google Shopping App Add To Cart action last showed23October
17:56. Today27October displayed0 All conversions for both. Both are Secondary, Count Every,
and excluded from the account-default goal; no counting/goal/source setting was changed.

A material additional configuration concern was observed: the migrated existing action represents
Page load / URL begins with calapres.com, with an empty suffix in the inspected rule. The native
single-destination mapping does not exclude this independent URL path. Runtime overlap or a
particular duplicate conversion was not established. Diagnostics/Webpages exposed no per-hit
ledger that can prove this exact add arrived/counts once. Keep Ads-receipt/provider-dedup flags
false while retaining the verified native one-add result, saved domains and migration outcome.

[Inside-Ads evidence and precise limits](docs/research/2026-10-27-google-ads-cart-receipt-check.md).
Only the reporting date/pagination/navigation view changed; no extra cart test, order, purchase,
ad activation, rule Save, Count/Primary/Secondary toggle, goal/campaign or permission change.
The event panel was cancelled without field edits. Existing Google & YouTube and legacy GTM
remain preserved. Newer main's OTO reply-coverage correction is retained unchanged.
Next bounded work is a precise review/correction of the broad URL rule and its recovery path;
do not manufacture attribution, repeat the add or switch Count to One merely to reassure.


## Corrected OTO reply coverage: separate13:57 message — 2026-10-27

The owner identified a starred OTO email received today at13:57 Riyadh in a separate Re-prefixed
conversation. Authenticated inbox/message details confirm it; the earlier no-new-reply claim
checked only the old thread and was incomplete. The new full reply repeats the acknowledgment,
not an accepted specification, repair or ETA. Body reference308330 and footer ticket125612 are
both preserved; their relationship is unconfirmed. [Correction and evidence](docs/research/2026-10-27-oto-separate-starred-reply-correction.md).

Future authorized checks must search the mailbox/sender/subject/references and inspect new
separate conversations, rather than infer global absence from the old thread. No automatic
monitoring, outbound message or repeated test was created. Await actual native specifications;
keep Growth, native-only boundaries and owner approval of complete future company replies.

## Native Google cart migration and exact domains applied — 2026-10-27

Owner explicitly authorized the remaining add-to-cart migration, the two domains and overlap
prevention while preserving Google & YouTube and prohibiting old GTM installation. Migrated the
existing AW-10837488053/f2qDCMONiscDELXj268o action. Migration initially added a second native
cart destination; corrected Added to cart to the single existing linked Arabic action, with no
additional custom destination. Fresh settings readback preserves the other six event mappings.

Exactly matches rules for calapres.com and unywbe-ub.myshopify.com were saved and verified after
fresh reload/reopen. Overview no longer showed the migration warning/button, with all three
native connections Active and all six offers Approved. Last explicit wizard view was2/3 with
No tags to migrate; no manual OK/Complete or3/3 receipt is claimed.

Published native pixel-manager configuration exposed one Ads add-to-cart label plus the separate
GA4 destination. One bounded native Google Pixel Helper test produced one product_added_to_cart
for one plain-product addition; the owner's pre-existing cart quantity was restored to one.
No checkout/order/payment, historical replay or manual tracking event. Actual Google Ads receipt,
provider transport deduplication and purchase attribution remain separate/unverified evidence.
No broad zero-duplication guarantee is inferred from five loader nodes or a bounded native test.

[Decision0054](decisions/0054-native-google-cart-migration-and-domains.md),
[exact configuration, acceptance and recovery](docs/operations/google-native-cart-migration-and-domains.md),
[declarative contract](docs/operations/google-native-cart-migration-and-domains.contract.json).
Private readback screenshots and receipt are retained under verified Ai-Work/التسليم/
2026-10-27-google-tag-migration. Existing app permissions/connections, native capture-phase cart
fix, legacy GTM, Captain pause, Flows, OTO and media remain intact. One working IAB tab only;
the owner's other tab was untouched. No code, campaigns, privacy permissions or templates changed.
Next evidence, if needed, is ordinary provider receipt during natural use; do not repeat the
completed add test or generate a purchase merely to obtain another checkpoint.


## Google services and legacy GTM — read-only audit — 2026-10-27

Live Google & YouTube settings confirmed the business account and Merchant/Ads/GA4 connections.
Merchant Center independently showed six approved offers, no limited/disapproved/pending offers;
GA4 showed recent nonzero activity. Native installed Google tags and the Google app pixel are
present. These do not prove purchase acceptance, deduplication or attributed Google Ads conversions.
Ads connection is Active, but its direct banner says no ads are serving (campaigns/ad groups
paused or removed); do not infer current spend from its old overview date range.

Legacy GTM-PX2N44V exists with version 3 Live (8 August 2026), 11 tags and no pending changes,
but diagnostics say No Recent Data / never detected. Its GA4/Ads destinations overlap the native
app's destinations. Do not reinstall/publish it on the strength of an Install button, or claim
that the whole Google setup is absent. Public homepage DOM has native Google IDs and no observed
legacy GTM ID; this is not complete cross-frame/network event proof.

The live migration wizard is 1/3 complete and offers one old Ads add-to-cart action, not a proven
purchase fix. No migration checkbox or submit action was used. The current Ads Google tag also
reports suggested cross-domain configuration for the two Calapres domains; no domain was accepted,
removed or saved. Product Studio is an optional free image tool, not a warning; no use or image
change. Magnific-only media direction remains. Curated suggestions are general, not disapprovals;
GTIN requires an assigned correct identifier and must not be invented.

[Accounts, exact candidates, diagnostics and boundaries](docs/research/2026-10-27-google-services-and-gtm-audit.md).
Only one working Codex in-app tab was reused; the owner's second tab was left untouched.
No configuration, campaign, data access, tag installation/deletion/migration, template update,
GTM Preview/Submit, purchase, customer message or shipping action. Captain and all Flows preserved.
Next only on owner selection: review the exact add-to-cart migration/domain configuration and
prepare acceptance/rollback before a change; inspect proven duplicate paths before any removal.


## Required fields confirmed; returning-customer Flow activated — 2026-10-27

Owner selected idea 5 and dropped missing-data idea 1 after checking the published form.
Empty and whitespace-only engraving text and selected physical-card messages were blocked;
the existing cart was preserved and no storefront edit, order or checkout was needed.
This is observed product-form validation, not a universal server-validation claim.

Native `كالابريز — تمييز العميل العائد` is now **Active** (workflow
`01a17ccd-e467-77c0-86c1-30d8de633825`, saved version `01M5YDR47RQXJ1QV73W3ASAYJW`).
Order paid -> eligible customer/non-test/non-cancelled/not already tagged -> query at most two
same-customer paid/partially-refunded orders excluding cancelled/native tests/`تجريبي` -> count >= 2
-> customer tag `عميل-عائد` -> current-order tag `عميل-عائد` -> internal store-mailbox notice.
No customer send, reward, finance, shipment or historical replay. The marker is not an atomic
exactly-once delivery guarantee; review failures manually, especially email failure after tagging.

Native simulations verified one real purchase stays below threshold and the tagged owner test
is excluded. No action/email was executed by those simulations. First natural qualifying repeat
execution, actual tag writes and actual mailbox receipt remain unverified. Reopened list: six
entries, this new Active flow plus four prior Active flows and the unused Inactive draft.
Captain stays paused, OTO and existing operational fields/flows remain unchanged.

[Decision 0053](decisions/0053-native-returning-customer-classification.md),
[configuration, evidence and rollback](docs/operations/shopify-flow-returning-customer.md) and
[declarative contract](docs/operations/shopify-flow-returning-customer.contract.json).
Private activation proof/field-check receipt are retained under verified Ai-Work/التسليم/
2026-10-27-returning-customer-flow; no customer identifiers or screenshots are published here.
Next: observe the first naturally occurring eligible repeat purchase and separately confirm
internal-mail receipt; do not recreate tests or replay old orders to force evidence.
This supersedes the earlier research-only selection status for ideas 1 and 5 only.


## Published Flow ideas — research only — 2026-10-27

Owner requested research/explanation only; no workflow/template was created, imported, changed or
run. Native list readback confirmed current four Active flows and the unused Inactive draft.
[Published ideas and Calapres fit](docs/research/2026-10-27-shopify-flow-published-ideas.md) prioritizes
structured engraving/card completeness in existing review, a custom-order cancellation stop-work
notice, a single daily priorities digest, low-stock threshold alerts and internal returning-customer
recognition. These are recommendations/adaptations, not selected implementation or proven delivery.
Shipping-event/review automation remains conditional on actual OTO events; hold/release and payment
variants have separate risks. Preserve current flows, Captain pause and all existing boundaries.

## Orders daily focus and TikTok preview correction — 2026-10-27

Read-only review selected existing undelivered view1599521751296 and verified its not-Delivered,
not-Canceled and not-تجريبي filters; view/layout/order settings were not changed. Use this saved
view for daily focus; Orders sidebar All was not replaced. No native documented per-row/order-number
colour control was found. TikTok was an unpinned Preview with Pin to page for all staff available;
it disappeared on navigation, matching official preview behavior. Previous one-time-setup wording
must not be read as completed global pinning or proof of TikTok data in every order.
[Evidence and boundaries](docs/research/2026-10-27-orders-focus-and-tiktok-block-preview.md).
Preserve Captain's pause, fields/Flows, history and OTO writeback limits. No pin/install or test replay.

## Native Orders age — bounded in-app feasibility check — 2026-10-27

Read-only inspection in one Codex in-app tab found no supported verified persistent-column route
in the exposed browser capabilities; arbitrary extension installation remains unproved. Native
Orders date cells exposed localized text without a complete timestamp. Order details exposed a
full displayed date/hour/minute, but canonical exact `createdAt` and its zone were not verified;
`processedAt` may differ. [Result and limits](docs/research/2026-10-26-native-orders-age-column.md#bounded-codex-in-app-feasibility-check--2026-10-27).
No development, installation, DOM injection, API credential/scope change, live operational write or
repeated historical test. Same-page rendering and canonical timestamp-read remain separate gates;
no implementation is approved. Preserve existing operating state and the diverged local checkout.

## Closing Handoff repaired — original print files recovered — 2026-10-27

Owner explicitly authorized reopening the existingClaudeconversation and saving original files.
Recovered23originals unchanged (11uniquePDFs,3ZIPs,2HTMLtemplates,7PNGs) plus41verified extracted
archive members into approved privateAi-Work/التسليم/2026-10-26-shopify-support-handoff/
أصول الطباعة - استرجاع 2026-10-27. Byte/hashreadback passed. Current six-page three-colour card
has logos on all6pages,105×148mmtrim and3mmbleed; wrong/missing-logo/older versions are separate.
All required originals and previous handoff evidence showed cloud upload complete. Four redundant
new image/manifest copies were temporarily pending, then their targeted follow-up passed as well:
all199checked private files uploaded with no error. No unique original is missing.
[Recovery, inventory, limits and source coverage](docs/handoffs/2026-10-27-print-originals-recovery.md).
This supersedes the26October missing-originals gate; the dated history below remains preserved.
Current source title remains unknown/cosmetic. No chat was created/renamed/deleted or messaged.

Preserve26October operating evidence: Captain paused,12native fields,2Flowconfigurations and
savedundeliveredview; simulation does not prove actual email/24hdelivery. OTOwriteback unproved,
no label; paid owner tests remain, support rejected deletion. Same-page age extension remains
unbuilt/unapproved; no external browser. Packaging files are retained concepts, not factory dielines.
No store/customer/runtime change in this recovery. Resume from latest sources and owner's next
direction; do not recreate completed work, install extensions or issue shipments automatically.

## Explicit closing Handoff — source reviewed, required design originals missing — 2026-10-26

The owner explicitly requested Handoff. Actual current Codex source1–15799 was reviewed
chronologically, including material actions/failures/corrections; compactions/memory only indexed
it. No current-source message interval was unavailable. The predecessor conversation is outside
this source boundary. Current display title remains unknown; no title was invented or chat changed.
[Detailed semantic record](docs/handoffs/2026-10-26-customer-service-shopify-packaging-closeout.md)
and [coverage/originals ledger](docs/handoffs/2026-10-26-customer-service-shopify-packaging-evidence.md).

Current operating truth: Captain stays paused;12native internal order fields,2Active native Flow
workflows and undelivered view1599521751296 remain saved. Flow tests are simulation, not actual
email receipt/24h completion. OTO import observed, tracking/Delivered writeback unproved; no label.
Paid tests1001–1003 remain; support rejected deletion, no refund/cancel workaround.1008–1010
were removed only from Admin. Latest order-age same-page research remains unbuilt/unapproved;
IAB extension compatibility unknown. Preserve existing implementation and one-IAB/no-switch rules.

Exact received images and linked evidence/prompt are independently retained in the approved
private Ai-Work/التسليم/2026-10-26-shopify-support-handoff folder, with byte/hash readback.
Required-originals gate still fails: latest corrected logo-bearing six-page gift-card PDF and
unique external design PDF/vector originals have no independent retained copies. Screenshots
are not those originals; morning logo-free ZIP and wrong two-page ivory PDF are superseded.
Retain the chat. Repair by recovering actual originals through approved access and verifying files;
no external chat navigation/recreation was performed during closing. No new live task, app,
extension, permission, payment, label, message or Easy Life run is authorized by this Handoff.

## Same-page order-age research — 2026-10-26

Owner requested apps/methods that add age inside the original Orders table. No ready-made
same-page age-column product was verified. Official native extension targets do not expose
custom Orders columns. Orderline explicitly uses a separate screen; Better Admin/Power-Up
list local enhancements but do not document age. A custom browser content script can potentially
modify the same page locally, subject to actual full timestamp and compatibility testing.
This is a development proposal, not implemented/verified operation, not a shared store setting
or Shopify mobile feature. IAB tab binding was stale and old browser inventory empty; no external
browser/new tab/extension installation/access expansion was attempted. Existing flows/view remain
unchanged. No owner approval for extension development/installation is inferred from research.
See [evidence and boundaries](docs/research/2026-10-26-native-orders-age-column.md).
Next only upon owner direction: prepare a bounded local extension design and verify timestamp/
browser support before promising same-page operation; preserve one-IAB/no-browser-switch rules.

## Native review/follow-up and undelivered view activated — 2026-10-26

Owner explicitly authorized application. Native Flow now has two new Active workflows:
`كالابريز — مراجعة الطلب المدفوع ومتابعته بعد 24 ساعة` (01a179a9-a15f-7924-9ff2-6b64eca6f2c3)
and `كالابريز — تنبيه تعطل الأتمتة` (01a179a4-9d74-78c3-9b5a-36da89df2baf).
The first excludes native/owner-tagged tests and canceled orders, adds a review tag, sends an
internal store-mailbox alert, defaults empty approval while preserving existing value, waits24h
then alerts once if still paid/noncanceled/unfulfilled. No customer-send, shipment/payment action
or historical live replay. Error alert is native Admin with once/version/30-day deduplication.
Existing marketing workflows unchanged. An unused official logistics-template draft remains
Inactive and is named `مسودة غير مستخدمة — لا تفعّل`; do not activate it.

Native simulation: real-order eligibility true; tagged owner-test false; empty approval default
and nonempty review preservation previewed; numeric order link/recipient rendered correctly;
follow-up true for unfulfilled paid order and false for completed order. These are simulation
results, not actual inbox receipt or a completed24-hour run. Both new workflow Active states
were independently read back in the reopened list.

Saved view `الطلبات التي لم تُسلّم`, ID1599521751296, excludes native Delivered/Canceled and
تجريبي, retaining unknown delivery state; two real unfulfilled records shown. Existing views
preserved, Orders sidebar default unchanged. It relies on accurate native delivery status.

Read-only OTO: import observed;7 pending,0 awaiting pickup/in transit/on hold/delivered/returned;
3 canceled fixtures remain, total10. Both current real unfulfilled records Assigned to Warehouse,
no tracking links. Auto-create shipments and checkout rates remain Off. Store mailbox verified.
No mapping control in inspected embedded settings. Tracking/Delivered writeback cannot be proved
without an existing genuine shipment; no label, Sync, funds, account change or message was made.
Next: observe the first separately approved real shipment and compare its tracking/event writeback,
without issuing duplicate labels. Keep native address-contract ticket308330 separate.
[Decision0052](decisions/0052-native-shopify-review-followup-and-queues.md),
[exact settings, tests and rollback](docs/operations/shopify-flow-order-review.md).

## Shopify Flow / OTO tracking research and work-queue limits — 2026-10-26

Read-only research plus native Orders/View actions inspection; no new Flow, saved view,
shipping label, customer message, app or permission change. OTO has an official native Shopify
connector, but this store's tracking/status writeback remains unproved. Check existing shipment
and connector Status mapping/Integration Logs before claiming Delivered sync. Keep manual
label release after physical readiness and the pending native address-contract boundaries.

Proposed phased workflows: paid-order review, one delayed internal follow-up, daily urgency
queue, cautiously gated fulfillment, proven carrier delivery update, error alert, low stock,
risk review and recorded returns. Current Flow trigger catalog has no native order-metafield-
updated trigger; approval selection alone is not immediate automation. Error alerts deduplicate
once per workflow version/30days and do not prove business delivery.

Saved undelivered view is supported; All remains the documented default. Inspected All and
custom view action menus expose no Set as default/pin action. Direct saved-view link is a usable
entry, not a changed Orders-sidebar default. Unfulfilled and Open/Archived are not substitutes
for delivery status; retain unknown/in-transit and validate split shipments before excluding.
See [research and proposed priorities](docs/research/2026-10-26-shopify-flow-oto-order-queues.md).
Next: implement only upon owner direction; validate OTO writeback with an existing shipment,
then build the real undelivered queue without new label/customer sends or repeated fixtures.

## Native order operations fields added and verified — 2026-10-26

Owner explicitly approved all five proposed order-page improvement groups, starting with
customization approval. Created twelve merchant-owned ORDER metafield definitions under
`calapres`, pinned them globally and reordered approval/text/design first, then production,
occasion/promised dates, delivery details and gift preparation. Reloaded definitions confirms
all twelve; real order #1007 and a second existing order #1006 display all twelve in that order.
No app, fee, storefront/theme change, new order, customer send, shipping or payment action.
Storefront API access was turned off on the internal fields; Customer Account API remains No access.

Started actual customization review on #1007 with `بحاجة إلى مراجعة` and copied its original
requested engraving text into the requested-text field. Added one internal comment explaining
the variant/request discrepancy. Original variant, line-item properties, price, payment and
fulfillment state were preserved. Reload readback confirms status and text persist. No approval,
occasion/deadline, design image, gift instruction, courier identity or delivery date was invented.
All other new values remain empty. Definitions expose editable fields across existing/future
orders; they do not auto-populate or enforce an approval/production gate. Production and delivery
fields are internal manual tracking and remain separate from Shopify fulfillment/delivery status.
The approval, production and delivery-method definitions support order-list filtering (three of
five supported definitions). No automatic messages, booking, label creation, CRM/n8n or Captain
changes. [Decision0051](decisions/0051-native-order-operations-fields.md) and
[staff guide/schema](docs/operations/order-page-fields.md).

Next: staff verify actual customization agreement, attach final image and record genuine approval;
fill other fields only from verified information. Any automation or enforcement is separate work.


## Private-courier deliveries recorded; Shopify deletion refusal confirmed — 2026-10-26

Owner reported #1004 and #1005 were already delivered by private courier without labels and
explicitly authorized recording this. Updated each native Shopify fulfillment manually with
empty tracking and Notify customer unchecked, then Mark as delivered. Verified each now shows
Paid / Fulfilled / Delivered and auto-Archived, with internal timeline comment stating previous
private-courier delivery, no tracking/label, owner confirmation, and unknown actual delivery date.
Shopify records the administrative update date as 2026-10-26; this is not evidence of the original
physical delivery date. No shipping label, payment/refund, or shipping-confirmation send requested.
#1004 fulfillment6570004611328; no invented tracking or carrier delivery event. #1005 separately
verified delivered plus saved comment. A transient timeout while posting #1004 comment was
resolved by checking absence, retaining the draft, posting once and verifying one saved comment.
Onwan also reacted on the live orders; no Onwan settings were changed.

Owner also explicitly requested replying to Shopify Support. Human advisor Yan confirmed all
#1001–#1003 used a live gateway and cannot be permanently deleted from admin/reports, with no
exception at any support level. He called it a platform restriction and offered cancellation
without refund plus archive, or archive alone. Those alternatives were NOT applied. Replied
once acknowledging confirmation, requesting all three remain unchanged, asking for case/chat
reference and logging product feedback. Verified outbound reply; no reference or feedback
registration confirmed yet. Earlier possible-support-exception ideas are superseded by this
human confirmation. No cancellation/refund on #1001–#1003. Next: read actual reference if Yan
replies; do not repeat deletion attempts or recreate the deleted address fixtures.


## Yan clarification answered under owner instruction — 2026-10-26

Shopify advisor Yan asked whether two owner test orders should be removed without refunds,
then checked whether the owner was present. Owner explicitly instructed reply. Sent one English
clarification naming THREE orders #1001, #1002 and #1003; requested permanent Admin/report
removal and review of any internal exception while retaining mandatory payment/tax records.
No refund/cancellation/other order modification was requested or authorized. Verified the complete
outbound text in chat and cleared composer. No substantive decision or technical escalation yet.
Next: read Yan's actual answer in the same live Shopify Help chat; do not resend or assume success.


## Owner-approved paid-order deletion request sent to Shopify Support — 2026-10-26

Owner explicitly approved sending the complete reviewed Arabic draft. Sent it once in the
authenticated Calapres Shopify Help conversation; message appeared in conversation history and
composer cleared. The request names #1001–#1003, explains owner payment tests and requests
internal review of actual Admin/report deletion with required transaction records retained.
It expressly prohibits refunds/cancellation/order changes without separate approval.
Clicked Connect to route to a human advisor. The UI then showed Chat with Yan / Live,
an explicit Support Advisor joined event and Yan's Shopify support greeting. The approved
request is visible in the same chat. No substantive human decision, ticket/reference,
accepted engineering escalation, exception or deletion is proved. Proof screenshot saved
locally as shopify-deletion-request-sent.png. The earlier unsent-draft
checkpoint is historical and superseded by this verified dispatch. Next: read actual advisor
reply in this same conversation; do not duplicate the send or assume deletion is possible.


## Paid-order deletion research; support draft awaits approval — 2026-10-26

Owner again requested actual deletion of #1001–#1003. Refreshed official REST Order,
GraphQL orderDelete and deletion-guide evidence: an order that interacted with an online
payment gateway cannot be deleted by the documented interface/API. No documented support
exception was found; cancellation/refund is not a proved route and was not attempted.
Opened authenticated Shopify Help on the Calapres account. Its human-chat surface showed
Waiting in queue and an initial automated greeting. Prepared an Arabic draft asking the
internal orders team to review possible official deletion/correction with required payment
records retained. The text is only in the message composer, NOT sent. No human answer,
case reference, accepted escalation or deletion exception is confirmed. No order or financial
change. Next: obtain owner approval for the exact draft before sending to Shopify Support;
then report the actual answer without promising an unsupported exception.


## Three address test orders permanently deleted from Shopify Admin — 2026-10-26

After showing the irreversible deletion warning and explicitly naming #1008, #1009 and #1010,
the owner confirmed. Deleted these three canceled, archived, zero-paid draft-origin orders
through each native Delete order confirmation. Final unfiltered Orders list contains exactly
seven orders #1001–#1007; #1008–#1010 are absent. No customer notification, payment, refund,
shipment or fulfillment action occurred. #1001–#1003 remain because their real-payment order
type is not deletable under Shopify's documented rules. The prior six-order hiding checkpoint
is historical: only the three older tagged orders remain in the saved-view exclusion.
Shopify's native warning explicitly says an internal tax record is retained; this is irreversible
Admin deletion, not erasure of all Shopify databases or third-party OTO copies. Existing private
and sanitized address-test evidence remains historical; do not repeat deleted fixtures by default.
Next: do not promise deletion of the remaining paid orders; any Shopify support exception
requires confirmation from Shopify, not an app/API bypass claim.


## Selected experimental orders hidden from working view — 2026-10-26

Owner selected six orders and explicitly accepted hiding as the outcome. Verified selection:
#1001, #1002, #1003, #1008, #1009 and #1010. Applied existing `تجريبي` tag to those six
only (first three already had it). Saved Shopify order view `الطلبات الفعلية`, ID1599012307200,
with query `-tag:تجريبي`. Reload proved only #1004–#1007 are present. The filter is a saved
view, not permanent deletion or a global removal from All/reports. No refund, cancellation,
fulfillment, deletion, customer send or payment change was performed. Selected test records
and earlier OTO/address evidence remain recoverable. Next: use this saved view for daily work;
newly tagged experimental orders are excluded by its filter.


## Captain temporarily paused by owner — 2026-10-26

The owner explicitly requested a temporary stop of Chatwoot Captain. In authenticated Calapres
account 179973, disconnected assistant 2187 from WhatsApp inbox 128058, TikTok inbox 128033,
and Instagram inbox 128031. After reloading its Connected Inboxes page, the UI showed
**No Connected Inboxes**. This is a reversible assistant attachment change; the assistant,
knowledge, scenarios and channel inboxes were preserved. No customer messages were sent.
No n8n, Shopify or notification settings were changed. Previously recorded active attachment
states below are historical and superseded by this pause. Do not reconnect automatically.
Next: manual staff follow-up; restore these three attachments only on fresh owner instruction.


## OTO ticket308330 confirmed; specifications pending — 2026-10-26

Authenticated email received today at08:46 Riyadh acknowledges the comparison images/details
and explicitly confirms ticket308330. OTO says it will refer the case to its Shopify connector
technical team, including shipping/billing sources, short-code support and post-import updates.
It will provide specifications, steps and an expected duration after technical confirmation,
before retesting or general changes. A completed technical handoff, specification, ETA and fix
are not yet proved. [Acknowledgment evidence](docs/research/2026-10-26-oto-ticket-308330-acknowledgment.md).

No outbound message or store test/Sync/change occurred. Next: inspect the actual technical
response and show any further complete reply for owner approval. Keep Growth and native-only/
no-customer-message/no-shipment/no-new-access boundaries; no automatic monitoring was created.

## Approved complete OTO reply and three images sent — 2026-10-25

The owner explicitly approved the complete displayed reply, three proposed images and sending
inside the existing OTO email conversation. One reply was sent at13:52 Riyadh from the Calapres
business mailbox to `support@tryoto.com` only. The sent message's sender, recipient, timestamp,
same-thread context, full approved body and exactly three approved attachment names were verified.
The body matched the approved text with whitespace normalized; file hashes matched the approval
manifest before upload. No duplicate send, CC or other attachment. Private evidence is preserved.

The previous approval-pending entry below is historical and superseded by this verified dispatch.
No new technical reply, field contract, correction or integration-engineer assignment is claimed.
Next: inspect OTO's actual response, then show the next complete proposed company reply for owner
review. Convey concrete accepted requirements to Mwwared only after receipt. No redundant Mwwared
message, store test/Sync, configuration, access, payment, customer send or shipment occurred.
Keep Growth and native-only boundaries. No automatic follow-up was scheduled.
See [the review and dispatch addendum](docs/research/2026-10-25-oto-reply-evidence-review.md).

## OTO replied; complete evidence reply awaits owner approval — 2026-10-25

Authenticated Calapres mail review confirms a human OTO Customer Support reply today at12:59
Riyadh requesting Shopify/OTO field screenshots for technical review. No native specification,
fix, confirmed case reference or integration-engineer assignment was supplied. Mwwared's latest
direct reply remains23October19:24: it awaits OTO's required format and confirms SAR0 additional
for the identified correction. No newer vendor change was observed in the reviewed mailbox scope.

The owner's latest instruction is to show complete proposed replies and obtain approval before
sending. A complete OTO reply plus three fresh synthetic-only screenshots is prepared privately,
not sent or uploaded. No redundant Mwwared message is recommended until actual OTO requirements.
Read [the review and proposed next step](docs/research/2026-10-25-oto-reply-evidence-review.md).

The screenshots are fresh read-only inspection of the preserved canceled fixture, justified by
OTO's request; no test or Sync was repeated. Shopify shipping/short code remain complete; OTO's
wrong building, empty code/postcode and old composite address remain. Billing still has the old
synthetic placeholder, raising a source-selection question without establishing root cause.
Keep Growth/native-only/no-customer-message/no-shipment/no-new-access boundaries. Next: owner
approval of the exact OTO reply and three attachments, then one verified send in the existing thread.

## Owner-authorized OTO technical email sent — 2026-10-24

The owner explicitly switched OTO communication to email and requested sending. This supersedes
the earlier OTO chat-only restriction for the same bounded address task. One message was sent
from the Calapres business mailbox to official `support@tryoto.com` at 10:11 Riyadh, verified by
Gmail's sent confirmation and the sent copy's sender, recipient, subject and body. No Mwwared CC,
attachments, customer data, new access, paid work or store change. No prior experiment was repeated.

The email requests a connector specialist/reference, exact native Shopify source fields/formats,
first-import and later-update behavior, and any supported correction on the existing channel. It
states Mwwared's confirmed SAR0-additional correction offer and uses public synthetic evidence.
No reply, reference, human assignment, supported contract or fix was observed at this checkpoint.
Next: read the actual response, relay confirmed requirements through Mwwared's approved app chat,
then test one concrete supported change. Keep Growth and native-only/no-messages/no-shipments.
No automatic follow-up was scheduled. [Email evidence summary](docs/research/2026-10-24-oto-email-escalation.md).

Earlier chat-only and no-email statements below are historical observations, superseded by this
explicit owner channel change; they do not prohibit the now-authorized OTO email follow-up.

## Native contract request cannot reach an OTO specialist yet — 2026-10-24

The owner explicitly authorized obtaining OTO's native Shopify field specification through chat,
relaying it to Mwwared for the SAR0-additional modification, and testing the corrected actual
Onwan→Shopify→OTO path. Preserve no-customer-message/no-shipment/no-middleware boundaries.

Fresh authenticated chat inspection confirms the old conversation was closed with no escalation
or open follow-up. A new direct specialist request was sent. The assistant confirmed no specialist
is available and, after an explicit registration request, said it cannot register or confirm a
follow-up and has no reference. No native field contract, human handoff or queue exists.
Do not tell the owner the request is registered, a specialist is working on it, or fields were sent
to Mwwared. The exact technical request is prepared and preserved, not an approved specification.

The official current schedule and live assistant agree on Sunday–Thursday09:00–18:00 Riyadh,
Friday/Saturday off. Next normal staffed period after Saturday24October is Sunday25October09:00;
this is not an appointment. No unattended monitor or scheduled follow-up was created.

No new order/address test, configuration, access, key, paid work, customer send or shipment.
Resume the same bounded chat when staffed, obtain exact Shopify source paths/formats plus
first-import/update behavior, relay real requirements, then test the actual vendor correction once.
Do not substitute generic createOrder API names or guess output formatting.
See [attempt status](docs/research/2026-10-24-oto-field-contract-attempt.md) and
[prepared request](docs/research/2026-10-24-oto-native-field-request.md).

## Mwwared confirms no extra modification charge; OTO specification pending — 2026-10-24

Read [the vendor email confirmation](docs/research/2026-10-24-mwwared-email-confirmation.md).
The owner asked to read Mwwared's replies. Authenticated Calapres mail readback of the direct
reply and chat transcript confirms the requested modification costs SAR0 additional. Growth's
existing subscription is separate. The earlier cost-pending state is superseded for this request.

The vendor asks us to obtain OTO's required method/data format, which it will prepare. It clarified
that OTO pulls data from Shopify rather than Onwan sending directly to OTO. Exact field mapping,
import/update behavior, deployed correction and complete acceptance remain unproved.

No email response or other send, new access, subscription change or repeated order test occurred.
Raw reply/transcript evidence is private in the project Ai-Work research archive dated2026-10-24.
The existing approvals remain chat-only for the same bounded technical clarification. Next: obtain
OTO's field/update specification, have Mwwared prepare the zero-additional-charge correction,
then one targeted app-origin acceptance test. Preserve Growth/native-only/no-customer-message/
no-shipment boundaries; do not revive n8n, guess fields or repeat a fixture without a new change.

## Official address follow-up: vendor modification possible; OTO specialist unavailable — 2026-10-23

Read the [experiment register](docs/research/2026-10-23-national-address-experiment-register.md)
and [official follow-up](docs/research/2026-10-23-native-address-official-followup.md) first.
No prior order/address experiment was repeated and no new synthetic order was created.

With explicit owner approval, the operator used Onwan's official in-app vendor chat.
The vendor clarified its ready integration is with Shopify only, not OTO. It expressed willingness
to change the output if OTO specifies its required format, and confirmed this needs a vendor-side
app modification rather than a merchant setting. No exact format, release, test, price or inclusion
in Growth support is confirmed. The final scope/cost question is still awaiting the vendor.
Do not describe the app as having a ready OTO connector or the proposed modification as deployed.

The owner then explicitly approved requesting a human OTO technical specialist through the
existing chat only. The message was sent with public synthetic fields. The AI confirmed no
specialist is currently available outside Saudi support hours and could not guarantee leaving
the conversation in a pending queue. No human handoff, queued case or official correction exists.
The current English support article lists Sunday–Thursday09:00–18:00 Riyadh, Friday/Saturday off;
do not promise a guaranteed appointment or silently switch to email/tickets/WhatsApp.

New bounded read-only leads: no Shopify validator artifact was visible in the inspected channel
guide (the documented download is WooCommerce-specific); the available integration-log filter1010
returned no entry; available feature/add-on views exposed no supported mapping fix. No channel
reconnect, key, credential, upgrade, activation, message-to-customer, shipment or live publication.
Keep Growth and the native-only/no-n8n boundary. Existing synthetic cleanup remains complete.

Next: obtain OTO's supported source-field/update contract through the approved chat during
available hours, clarify the vendor's scope/cost, then test one concrete official change from the
app itself. No change means no repeat fixture or blind Sync. Existing approvals cover ongoing
technical clarification in these same chats, not paid work, new access or a general deployment.

## Consolidated address experiments and conclusion review — 2026-10-23

Start address work with the [experiment register](docs/research/2026-10-23-national-address-experiment-register.md).
It inventories research, demos, actual tests, unsuccessful bounded actions, rejected proposals,
cleanup and untested gates. The owner explicitly requested preserving these to prevent repetition.
Do not repeat completed tests or the same Sync action without a concrete changed condition.
Older Free/pending-trial and cleanup-pending statements are historical and superseded by this
register, decision0050 and the later verified observations. The actual1010 report's stale cleanup
opening was corrected against its existing native cleanup evidence; no new store test was run.

The sound conclusion is limited: actual postorder Onwan→Shopify persistence passed; native OTO
partially updated/misassigned fields, so full automation is not accepted. This is not proof that no
official OTO solution exists or that any app/plan is the best. Initial import and post-import update
remain distinct; the original pre-checkout cart was not completed; only one positive public code
was tested; synthetic contacts were absent; carrier payload/label/wallet/tracking remain untested.

Next: identify a supported official field contract/refresh correction, then one targeted genuine
app-origin acceptance test after that concrete change. No speculative upgrade, n8n or external
middleware. Retain Growth per latest owner instruction; do not cancel automatically. Existing
customer messaging, auto-shipment and live-publication boundaries remain unchanged.

Private visual evidence and hash index are saved in the verified project Ai-Work research folder;
local iCloud placement does not establish cloud upload. GitHub contains sanitized findings only.

## Actual Onwan write passed; native OTO mapping remains blocked — 2026-10-23

An actual customer-facing Onwan block updated the unpaid synthetic order1010 from a dummy
address to the publisher's public sample address, in an unpublished checkout-profile context.
Onwan resolved RCTB4359 and wrote native address1=4359 Abi Al Karam,
address2=RCTB4359, Al Dhubbat Dist., city RIYADH, postcode12627,
national_address_short and the verified tag. The native timeline attributes the address update
to Onwan. This proves real postorder app-to-Shopify persistence on Basic; it does not prove
completion of the original pre-checkout cart.

The same OTO order40695499 partially changed: street received address1 and building number
received the entire address2 incorrectly. Detailed address retained the old test placeholder;
dedicated short-code and postcode fields remained empty. A selected1010 synchronization
attempt did not repair the subsequent full readback; no explicit sync success was captured.
Bulk Update only exposed brand/reference fields and was cancelled. Existing connection has
Pull and Webhook enabled and exposes no visible address mapping. commentKeys is undocumented;
do not guess its meaning or change global settings. OTO's in-app AI also could not document a
native mapping/refresh setting; this does not prove an internal OTO remedy is unavailable.

Owner explicitly rejected n8n and all external middleware for this address path. No API key,
channel, credential or workflow was created. Do not revive the abandoned local adapter proposal.
Existing unrelated support architecture is not changed by this address-specific boundary.

Synthetic1010 is cancelled/archived, paid0, and its single item restocked; customer notification
was unchecked. No customer messages, payment, shipment, fulfillment or live publication occurred.
Draft checkout profile8221688064 remains unpublished; active checkout and live theme untouched.
Keep Growth under the later owner instruction; do not cancel renewal. Capture messages/OTP and
OTO auto-shipment remain off. No Flow automation or upgrade was adopted.

Next gate: a supported correction in the official Shopify–OTO connector, then one genuine
Onwan-origin update with correct full address and original code in OTO. Do not report the
complete path as working or ask for custom middleware credentials.
See [actual-order pilot](docs/research/2026-10-23-onwan-actual-order-pilot.md) and
[decision0050](decisions/0050-onwan-free-address-pilot.md).

## OTO code ingress confirmed; structured address mapping needs correction — 2026-10-23

The owner opened the correct Calapres OTO merchant. Recipient views show public sample RCTB4359
in the dedicated short-address field for both unpaid administrative fixtures1008 and1009.
Order1008 (OTO40693127) contained only the code as native address1, so its lack of full address
cannot establish loss of Onwan's checkout prefill.

A second bounded fixture1009 (Shopify7263822938368, DraftD2/1265510711552) manually used the
actual prefill values: address1=4359, Abi Al Karam, Al Dhubbat; city=Riyadh; postalCode12627,
plus a deliberate address2=RCTB4359 compatibility probe. Onwan wrote national_address_short
and the verified tag. OTO automatically retained all source address text and recognized the code,
but building-number became RCTB4359, structured postal-code and region stayed blank.
This is a field-mapping defect for this supplied pattern, not a passed original storefront checkout.
No configurable address mapping was found in the inspected Shopify channel/Advanced settings;
the read-only edit panel was cancelled without saving. The owner directed use of OTO's in-app AI conversation, not email/human ticket. The exact synthetic
field-mapping example was sent there with instructions not to change data or create a shipment;
the assistant replied that its official sources do not document field mapping, its data source
for national_address_short, or a reliable correction. It linked only the general Shopify integration
article150000202278. This is an AI knowledge limitation, not proof that OTO has no internal mapping.
No email/ticket was submitted and no support-driven change was applied.

Earlier real Onwan popup tests on Basic rejected the bad code and populated native street/address,
city and postcode while preserving personalization. Checkout stopped before payment; no completed
storefront order proves original code/additional-number persistence or the entire automatic chain.
Do not conflate these split tests or manual source-address construction with full acceptance.

Both synthetic1008 and1009 are cancelled/archived with one item each restocked and customer
notification unchecked. No customer contact details, customer messages, payment, fulfillment or shipping label were
used. The separately authorized vendor AI query contains only synthetic/public test data. Audit records remain. Growth is retained per the owner's later instruction: free trial until
Oct30, then approximately SAR109/30days before tax/FX (source USD29), optional usage unused.
The old return-to-Free instruction is superseded. Capture email/WhatsApp/OTP remain unused/off;
precheckout and the unpublished embed are off; live theme166625181952 was not published/changed.
OTO auto-create shipments remains off under manual label release.

Next: supported field-mapping correction and proof that original precheckout code persists to OTO,
then one proportionate acceptance check. No production activation or paid label is authorized.
See [pilot evidence](docs/research/2026-10-23-onwan-growth-address-pilot.md) and
[decision0050](decisions/0050-onwan-free-address-pilot.md).

## Onwan Free installation inspected — 2026-10-23

The owner explicitly approved Onwan Free installation after its customer/order/checkout permissions
were reviewed. Installation completed; authenticated Billing shows Free as Current plan and the
home usage was0/25. All Features are Not active. Reloaded Settings verifies capture emails,
WhatsApp consent/reminders and pre-checkout activation off. No theme embed, checkout block,
past-order import, synthetic order, real address rewrite, paid trial, message or shipment was created.

The intended pre-checkout enable control is disabled and requires Onwan Growth. Its authenticated
price is approximately SAR109 per30days before tax/FX, with a7daytrial. Separate owner approval
for that trial is pending; do not choose or accept a paid plan under the Free-only authorization.
A static preview and advertised verification do not establish native full-address fill or OTO ingress.
Keep OTO manual label release. See [decision0050](decisions/0050-onwan-free-address-pilot.md) and
[the executed free-plan investigation](docs/research/2026-10-23-onwan-free-address-pilot.md).

## Saudi address autofill investigation — 2026-10-23

Owner now prefers to retain OTO and prevent address-related customer follow-up. Live Plan details
confirms Basic. Public sample lookup successfully populated full address fields in Saudi Address Pro's
demo, but this is not Shopify/OTO/carrier acceptance. Onwan is the first ready-app pilot candidate with
current customer accounts; its Basic prefill stage and OTO mapping remain unproved. Zoketo advertises
Basic prefill but has a legacy-account compatibility restriction. No app/account/trial was installed.

Do not enable shipment auto-create, buy Plus, expose customer data, or rebuild personalized carts
with a simple variant/quantity permalink. Prepare a bounded synthetic app trial only with exact
permission/subscription approval; require preserved customization, accelerated-checkout coverage,
correct native shipping address and OTO short-code ingestion. See [the evidence and options](docs/research/2026-10-23-saudi-address-autofill-options.md).

## Shipping wallet and short-address audit — 2026-10-23

The owner clarified that a Saudi contracting entity and Saudi invoices are sufficient;
wholly Saudi share ownership is not required. Prepaid wallet billing, broad ready carrier
choice, a ready Shopify integration and the short address printed on the carrier label
are the acceptance criteria. OTO remains the leading candidate and the bridge adopted
under decision0030; no alternative was installed or purchased.

Read-only Shopify inspection confirmed the existing OTO switches remain off. That is
consistent with the September9 decision to release labels only after physical readiness,
not a defect to fix by enabling auto-label creation. The checkout's national-address
wording is the first-address-line label. A bounded existing-order sample lacked a short
code in both shipping address lines; universal collection, field transfer and actual
carrier-label printing therefore remain unverified. No live setting or order changed.

Next: define short-code collection/validation and verify Shopify-to-OTO transfer, then
perform an exactly authorized carrier-label test only after readiness, pickup and package
facts are confirmed. Preserve prepaid-only orders, manual label release and current
customer shipping rates. See [the audit](docs/research/2026-10-23-shipping-wallet-national-address-audit.md).

## Real isolated handoff and staff takeover passed — 2026-10-22

The owner authorized a real test without customer sends. Real website test inbox `149093` proved
scenario `2203` collected missing details, wrote the private summary, added `يحتاج-تدخل`, changed
test conversation `38` to Open and assigned the existing service agent. In independent test `39`,
native Take over interrupted Captain before details were complete. After a staff reply and a new
visitor message supplying the remaining details, Captain stayed silent during a 44-second observed
window, before test disconnection. This resolves the earlier Playground-only handoff limitation.

Test inbox was then disconnected from Captain; the original three production connections remain.
Both synthetic conversations are resolved and retained as evidence. No real customer or external
social-channel message was sent. This is native Chatwoot web-conversation proof, not proof of
external WhatsApp delivery or an already-in-flight interruption race. See
[real acceptance and cleanup](docs/handoffs/2026-10-22-captain-live-isolated-acceptance.md).

## Occasion-deadline routing live — 2026-10-22

Owner-approved native Captain delta: the delivery FAQ now preserves **within 14 days**, and enabled
scenario `2203` collects only missing city/customization/deadline before native staff handoff,
without an autonomous refusal or guarantee. Two response guidelines and one guardrail are aligned,
including silence after staff takeover. No customer message, Shopify/Meta/n8n change or new service.

Two private Playground cases passed question selection and neutral wording. Both selected the new
scenario and attempted note/label/handoff, but those native effects returned **Conversation not
found** without a live Playground conversation. Do not claim a successful live handoff. The earlier
real conversation separately proves the existing Open-after-agent-reply takeover behavior.

Next: inspect the next natural occasion conversation for actual note, intervention label, Open
handoff and silence after staff takeover. Do not manufacture external traffic. The old Telegram
owner-review loop and delay remain outside this change. See [execution and limits](docs/handoffs/2026-10-22-captain-occasion-handoff.md)
and [decision 0049](decisions/0049-captain-occasion-deadline-handoff.md).

## Captain reply audit — 2026-09-24

Live Chatwoot review found same-minute Captain replies and long, repetitive deadline answers. The owner then clarified that Captain should first ask useful short questions and privately consult him before answering a nonstandard case. The live event-date guideline now asks for delivery city, then engraving choice. A private test passed those two steps but Captain still gave its own 14-day verdict afterward; the owner-review loop and one- or two-minute delay do not exist yet. No responder routing changed. See [the dated Captain audit](docs/handoffs/2026-09-24-captain-reply-audit.md) and [owner-assisted reply brief](docs/handoffs/2026-09-24-owner-assisted-customer-replies-brief.md).

## Current Shopify product page and gift card — 2026-09-24

The owner accepted the current live product page and rejected the later smaller mobile card
preview. Shopify's read-only theme query after the rejected draft was deleted showed exactly two
themes: MAIN `166625181952` (`Calapres — تبديل العبارة وتكبير الصورة 2026-09-24`) and unpublished
rollback `166623314176` (`Calapres — تصحيح العبارات 2026-09-24`). The rejected draft
`166628622592` was never published and is gone. Older theme IDs and role claims below are dated
history. Do not republish the rejected design.

The live burner page has RTL paths `بدون`, recommended `صورة`, `نص` with optional explanation, and
`عبارة`; an optional three-color physical gift card; required engraving consent; phrase
deselection on a second tap; product-image zoom; and no floating mobile purchase bar. Base burner
price is SAR 380, customization adds SAR 19, and the card adds SAR 19. These are dated live UI and
Shopify observations, not proof of completed-order payload or manufacturing readiness. The phone
card-visibility concern remains open because the owner's proposed compact preview was rejected.

Canonical source has been reconciled from the live theme in a scoped checkpoint. See
[the product-page and gift-card handoff](docs/handoffs/2026-09-24-product-page-gift-card-live-checkpoint.md)
and [decision 0048](decisions/0048-compact-personalization-and-physical-gift-card.md). Continue
from the current published theme, not the superseded style-example experiment.

## Style-example pivot in source — 2026-09-23 (Claude, reviewed by Codex)

Details: [style-example pivot brief and handoff](docs/handoffs/2026-09-23-style-examples-pivot.md) and [decision 0047](decisions/0047-style-examples-instead-of-live-generation.md).

- Owner pivot: no on-page generation. Six curated «مثال» style examples; exact typed name; explicit "example only" acknowledgement; Calapres makes the artwork after the order. Upload path, variants and prices unchanged. No new app.
- Patch B was applied to the backup section/template source, its JSDOM test, decision 0047 and zero-cost Arabic checks. The six example images are still missing; the source change is not yet deployed to theme `166572294400`.
- The six example images are BLOCKED: font-derived candidates pass the spelling prefilter but look typeset and stacked ones read «لمثا». Placeholders ship; the fulfilment designer should supply six «مثال» examples to the brief's specification.
- Patch A archives the superseded one-batch/quality-gate backend work; do not apply.
- Recommended: set `GENERATION_ENABLED=false` on the running service until it is retired or reused.

## Claude evidence continuation and recovery cross-check — 2026-09-23 ~14:50 UTC

Details: [evidence continuation](docs/research/2026-09-23-arabic-lettering-evidence-continuation.md).

- Independent cross-check of recovery `78c8d07`: the research markdown and HTML recovered here from the old chat transcript are byte-identical to `main`; `main` `sections/design-service.liquid` and `templates/product.design-service.json` are MD5-identical to live backup `166572294400` (`3d7bd498…`, `0d8c9749…`). The deployed backend runtime was not compared (no Hostinger read access in this session).
- Read-only: exactly two themes; MAIN `166066389248` last updated 2026-09-22 17:57Z.
- Evidence: no app or model has tested proof of exact Arabic artistic lettering. Only Calapres tests: gpt-image-2 prompt-only (rejected) and a zero-cost local exact-letter skeleton (letters kept by construction, but permitted overlaps produced «الزحمن» and «عبل» misreadings; font-like). Automated reading cannot certify calligraphy (DuwatBench best exact match 0.42). Human approval stays mandatory.
- Proposed, **not approved**: two-stage comparison, Nano Banana Pro then Seedream 5.0 Pro, each in prompt-only and exact-skeleton modes, 12 images per stage, 12 SAR cap.
- Customily trial ends 2026-10-01 (per 2026-09-22 record); decide before then. No paid request, price, theme, server, subscription or credential change in this session.

## Source recovery and live read-only check — 2026-09-23 14:30 UTC

Recovered `calapres-transfer.patch` from the original Claude chat. Its SHA-256 is
`764e98a06b1c055c0e9ec86586729f200924e0421d53dd0f86e40b47518f8d45`,
matching the recorded checksum. Applied its source changes and Claude's research
patch to a clean worktree based on GitHub `main` `3066162`, without force push.
The recovered Markdown report matches the separately downloaded document byte for
byte; its HTML presentation is preserved in `docs/research/`. No credential values
were found in the imported files by the targeted secret scan. Backend tests passed
36/36 and the UI regression suite passed after installing locked dependencies.

Shopify currently has exactly two themes: primary `166066389248` published and
backup `166572294400` unpublished. Product `9575273300224` still has the default
template and variants at 390 and 400 SAR. Shopify's app settings show Customily,
Zepto and Teeinblue installed with a `Free trial` label, plus Live Product Options
and Calapres Name Design installed; exact trial expiry and subscription charges
were not verified. Service `/healthz` and app-proxy `/ping` each returned HTTP 200
and `generation:true`; this is a health/configuration signal, not a spend-ledger
or output-quality check. The backup preview displayed stored name designs and zero
remaining designs for this browser session in the 24-hour window. No paid image,
cart action, order, publication, deployment or price change was requested here.

The current `مدى` art remains rejected. See the fresh evaluation note at
`docs/research/2026-09-23-name-art-evaluation-gate.md`. Do not make a shopper-facing
quality claim or another paid attempt until exact Arabic letters and materially
different compositions are demonstrated on the benchmark names. Completed-order
retention and the running service's spend ledger remain unverified.

## Conversation reset checkpoint — 2026-09-23

The full sanitized continuation is in [the name-design handoff](docs/handoffs/2026-09-23-name-design-chat-reset.md). Latest old-Claude research was read: no Shopify app was demonstrated to generate artistic Arabic names with exact letters; Cloudlift and Zakeke are candidate trials only, not accepted solutions. The owner rejected the current `مدى` designs because letters changed and results looked alike. The next objective is to preserve the missing Claude source/research attachments, then compare actual Arabic visual output before further implementation or spending.

GitHub is still missing Claude's deployed source transfer patch (reported SHA-256 `764e98a06b1c055c0e9ec86586729f200924e0421d53dd0f86e40b47518f8d45`) and complete research attachments. Keep the old Claude chat and do not call this a safe-to-delete checkpoint yet. No production publication, price change, additional paid request, or completed-order proof occurred during this handoff.

## Verified deployed batch repair — 2026-09-23 01:24 UTC

Frontend follow-up: Claude reports backup section saved and read back with MD5
3d7bd498dffe4c357ceec14db8c91923 (source head373e118). Two focused UI
regressions fail on old code and pass on new code, according to Claude. Codex
reopened preview and verified the selected new-name design and all three images
restored. No additional paid call was made after this frontend patch, so the
pending-job reload scenario remains synthetic-test evidence only. Full source
transfer patch SHA256764e98a06b1c055c0e9ec86586729f200924e0421d53dd0f86e40b47518f8d45
is still in Claude, not imported into GitHub; base7997978.

Owner pressed Deploy; Hostinger startup at 01:22:06.979Z verified the new 14-file
runtime. Same budget, keys, persistent data and network settings retained.
One subsequent live batch completed in 14.5 seconds with visible=3, refused=0,
failed=0, screened=0, duplicate=0. Three new designs were visually verified in
the backup gallery. Prior three designs remained; remaining quota changed from
6 to3 as expected. This supersedes the pending-Deploy note below.

Found a separate frontend issue: after changing names and generating, refresh
restored the old approved name/selection and hid new results until name was typed
again. Claude is fixing only that backup section with a focused regression.
No new payment/order or publication. Source import from Claude still pending.


## Live generation and cart proof — 2026-09-23 01:07 UTC

Pending owner Deploy: Claude source 72b8c22 prepared diagnostics, bounded 429-only
retry, and per-image quota accounting. Codex verified all 14 shipped hashes and
syntax, retained every existing environment setting and data bind mount. Prepared
28,147-character compose in Hostinger editor; environment unchanged. Deployment
NOT clicked, so these fixes are NOT live. Gallery and selection restoration after
page navigation were independently verified. Latest transfer patch remains in
Claude and must be imported before claiming GitHub source reconciliation.

This observation supersedes earlier statements below that hosting/proxy/provider
are unimplemented. Owner approved existing Hostinger VPS deployment and a SAR 20
trial cap. Isolated calapres-design Docker service is running on VPS 1335184;
Shopify app proxy /apps/calapres-design is installed and works. No main-theme
publication or product/price mutation was made. Backup remains 166572294400.

Direct OpenAI gpt-image-2-2026-04-21 generation succeeded HTTP 200. The service key
remains Restricted: Images Request plus List models Read. After model allow-list
and key permission correction, real images appeared in backup product design-service.
A temporary one-day All-permissions diagnostic key was revoked after the test.
No credential is stored in this repository.

Two live batches returned partial results: one image, then two images. Three
actual images appeared in the retained gallery. Selection/approval/add-to-cart
succeeded; cart drawer displayed the name and the selected durable design link.
This proves cart retention only, NOT completed-order receipt or production readiness.
No checkout/payment was performed. Provider failure details remain to be diagnosed;
logs showed no image screening rejection for those batches.

Claude is preparing bounded per-image diagnostics and accurate partial-batch quota
handling in the existing research conversation. Keep main 166066389248 unchanged.
Hostinger deployment remains owner-click only after the previous automation review
denial; do not route around that denial. Preserve data, budget and prior designs.

Source drift is explicit: Claude's latest reported UI source is cf4c84bc43fa2f0b2c11ce513641b30d6aa68655,
not yet imported into GitHub. Deployed backup section reported MD5
ed7fb826a176ede5e092aee1d1e32035; template 0d8c974971a8529e153641647940d09e.
Local outputs/calapres-design.compact.compose.yaml holds the deployed credential-free
compact runtime. Next: import verified final Claude patch, reconcile runtime,
finish partial-batch repair, test retained gallery and order linkage without payment.


## Claude — name kept through batch completion, backup only, 2026-09-23 04:30

- Defect: with a saved choice for "عبدالرحمن", a session restore while a "مدى" batch was pending
  re-selected "عبدالرحمن". The new designs stayed hidden until the name was typed again.
  - The saved choice also survived name edits.
  - Reproduced in JSDOM: a reload while the batch was pending.
- Fix, in `sections/design-service.liquid` only:
  - The saved choice is restored only on an untouched initial load.
  - A pending batch shows its own requested name.
  - Editing the name or switching mode drops the saved choice.
  - Completion never assigns the name.
  - Old designs stay reachable by their name.
- Tests: UI scenarios 9 and 10 fail on the previous section and pass now. The 36 backend tests
  pass. No backend change.
- Deployed only to backup 166572294400. Read back `sections/design-service.liquid` MD5
  3d7bd498dffe4c357ceec14db8c91923, equal to the repo.
- Unchanged: template 0d8c9749…, main settings_data cc9d382e…, two themes, product template
  suffix null, prices 390/400.

## Claude — partial-batch diagnosis and fix (not deployed), 2026-09-23 04:20

- Evidence and root cause, from the code plus the owner's observations:
  - Live batches: job 5890d35c returned 1 of 3 images; job 827c78b6 returned 2 of 3.
  - The logs held no `design_rejected` event. In the deployed worker, the only drop path that is
    not logged is a provider-call error. Those errors are recorded only in the private SQLite
    `calls` table, with their internal code.
  - So the 3 missing images were provider-call failures. Their exact codes are in that table and
    are not yet read.
  - Job 827c78b6 took 49 s. That matches the service's own 5 images/min limiter (the third call
    waited for job 5890d35c's window). It is not by itself evidence of a provider rate limit.
- Quota defect: the ledger counted batches, so 3 visible designs used 6 of the 9.
- Fix (source only; nothing deployed):
  - `provider.mjs` keeps the provider's short error code (never the message) and `retry-after`.
  - `worker.mjs`:
    - logs `call_failed {job, slot, code, providerCode, billed}`;
    - records `visible`, `screen:<reason>`, `duplicate` or `<code>:<providerCode>` per slot;
    - `job_done` gains per-category counts;
    - retries only HTTP 429, at most twice, within the queue deadline.
  - `ledger.mjs`: the quota counts possibly billed images (9 per session per 24 h, whole batches of
    3). Certain refusals are free. Pending, interrupted or unrecorded batches count 3.
  - `maintenance.mjs calls [N]` gives per-slot outcomes without names.
  - Screening is unchanged. The pinned model, prices, 20 SAR budget and theme are unchanged.
- Tests: 36 backend tests plus the UI suite pass. The same 36 also pass on the shipped
  (comment-stripped) runtime.
- Compact compose (repo builder): 27 934 characters. It keeps the project name, the
  `calapres-runtime` volume, the `calapres-design-net` network and `/opt/calapres-design/data`.
  - The data mount must equal the running project's before the owner replaces the compose.
    Otherwise the ledger and the 20 SAR spend record would start empty.
- Remaining manual action: the owner deploys it in hPanel (the automatic review denied it before).
  Then run one batch and read `call_failed` and `job_done` in the logs.

## Claude — storefront empty-batch fix, backup only, 2026-09-23 03:58

- Live context reported by Codex; not re-verified by Claude:
  - Generation is enabled: budget 5 333 333 µUSD (20 SAR), key restricted to Images.
  - Every live job so far ended released with `visible=0`.
  - Direct OpenAI calls return 403 `model_not_found` for `gpt-image-2-2026-04-21` and for the
    alias, even after the project allowlist was edited. **Unresolved.**
  - No model switch, no redeploy, no extra paid calls.
- Fixed in `sections/design-service.liquid`:
  1. An empty gallery guides the customer ("اكتب الاسم ثم اضغط «اعرض 3 تصاميم».", i.e. type the
     name, then press "show 3 designs") and never invites a choice.
  2. A batch that ends with no new design shows "تعذر إنشاء التصاميم. لم يصلنا أي تصميم؛ حاول
     لاحقاً أو ارفع تصميمك." ("the designs could not be created; no design reached us; try later or
     upload your design"). Progress stops, and older designs and the selection are kept.
  3. A late session reply never overwrites or re-fills a name the customer typed or cleared.
  - No provider detail is shown, because the session API has none.
- Tests:
  - The UI suite gained three regression scenarios: empty completion, keeping older designs and
    the selection, and late restore. They fail on the previous section and pass now.
  - 35 backend tests pass.
- Deployed **only** to backup 166572294400: `sections/design-service.liquid`, read-back MD5
  ed7fb826a176ede5e092aee1d1e32035, equal to the repo.
- Unchanged:
  - template 0d8c9749… with the endpoint `/apps/calapres-design`;
  - main theme settings_data cc9d382e…;
  - two themes;
  - product template suffix null;
  - prices 390/400.
- Backend follow-up, prepared as a design only and not implemented or deployed:
  - Add to the `/session` contract a `lastBatch: {state, visible, code}`, with `code` from a
    fixed safe set: `PROVIDER_UNAVAILABLE` when all calls were refused unbilled, `SCREENED_OUT`,
    or `FAILED`.
  - The storefront would then map the code to Arabic text. It would never pass provider messages
    through.

## Claude continuation — Shopify integration live, backup connected, 2026-09-23 03:40

- The app `Calapres Name Design` (426882269185) was created by Codex in the Dev Dashboard:
  - version `calapres-design-proxy-1`;
  - scope `write_app_proxy` only;
  - proxy `apps/calapres-design` → `https://calapres-design.srv1335184.hstgr.cloud/proxy`;
  - installed on the store.
  - Its secret is only in the Docker Manager environment.
- Verified by Claude:
  - `https://calapres.com/apps/calapres-design/ping` → 200 `{"ok":true,"proxied":true,"generation":false}`.
- Verified by Codex:
  - backend `/healthz` → `proxy:true`, `generation:false`.
- Backup theme 166572294400 only:
  - `templates/product.design-service.json` now has `settings.endpoint = "/apps/calapres-design"`.
  - Read back MD5 0d8c974971a8529e153641647940d09e; the rest of the file is unchanged. The repo
    copy is identical.
- Unchanged:
  - primary theme settings_data cc9d382e…;
  - two themes;
  - product template suffix null;
  - prices 390/400;
  - section ec8d5d29….
- Not done:
  - the live browser check of the preview (robots.txt blocks it here);
  - OpenAI activation (last);
  - the real Arabic test;
  - the order test, including the absolute order image URL.
- Generation stays false, and the budget stays 0.

## Claude continuation — hosting live, Shopify app pending, 2026-09-23 03:35

- **Deployed and verified by Codex** on the existing Hostinger VPS 1335184:
  - The owner pressed Deploy in hPanel for project `calapres-design`, using Codex's compact
    compose (26 879 characters; the Hostinger limit is 32 768).
  - The main container is running; init exited as expected.
  - `GET https://calapres-design.srv1335184.hstgr.cloud/healthz` returned 200
    `{"ok":true,"proxy":false,"generation":false}`, with no TLS bypass.
  - n8n and traefik are still running. Traefik config was unchanged; the project owns the
    `calapres-design-net` bridge.
  - This workspace cannot reach the VPS itself, so Claude has not re-checked it.
- Repo: `deploy/hostinger/build-compose.mjs` now builds an equivalent compact compose (32 222
  characters). The same 35 backend tests plus the UI suite pass. The old oversized builder output
  is withdrawn. The deployed file itself should be committed by Codex.
- **Not done:**
  - Dev Dashboard app and App Proxy. `/apps/calapres-design/ping` returns 404.
  - Backup theme endpoint, still blank.
  - The OpenAI step (last).
  - Any generation or order test.
- Store re-read 03:35:
  - two themes;
  - primary settings_data cc9d382e…;
  - backup section ec8d5d29…;
  - backup template c63e7e65… with empty settings;
  - product template suffix null;
  - prices 390/400.

## Claude continuation — Hostinger deployment attempt, 2026-09-23 03:05

- The owner chose the existing Hostinger VPS (no Render purchase).
- Hostinger connector, live read: `KVM 4` active, next billing 2026-10-22. No VPS read tools are
  exposed.
- Prepared and verified locally (commits after 1610165):
  - Hostinger compose builder: isolated project, integrity-checked init, resource limits, no
    ports.
  - Server-generated service secret.
  - Closed proxy until the app secret exists.
  - Tests: 34 backend tests plus the UI suite. The same suite passes on the minified shipped
    bytes, and the exact shipped code and env ran locally.
- **The deploy call was blocked by this session's permission classifier. Nothing is deployed and
  the VPS is unchanged.** n8n and traefik were not touched.
- Unverifiable from here: the workspace and web fetch cannot reach the VPS. Live checks go
  through the Shopify proxy (`/apps/calapres-design/ping`) once the app exists.
- Theme unchanged:
  - backup section MD5 ec8d5d29…, endpoint blank;
  - two themes;
  - primary settings_data cc9d382e…;
  - prices 390/400.
- Next: see READINESS "Smallest unblock". Deploy first, then the Dev Dashboard app, then the
  agent verifies and connects the backup theme only.

## Claude continuation — host and app preparation, 2026-09-23 02:40

- Status by layer: `services/design/READINESS.md` (implemented, locally tested, deployed, live,
  blocked). **Nothing is deployed. There is no app, and no live proxy.**
- Added:
  - `services/design/deploy/render.yaml`: Starter + 1 GB disk, Frankfurt, generation off, budget 0.
  - `REQUIRE_MOUNTED_DATA_DIR` guard: the service refuses disposable storage.
  - Signed-only `GET /proxy/ping` for the live proxy check.
  - A one-time `proxy_client_chain` log line, to confirm `TRUSTED_PROXY_HOPS`.
  - App scope reduced to `write_app_proxy`; the order webhook is optional.
  - Exact Dev Dashboard field values in the README Deploy section.
- Tests: 33 backend tests plus the UI suite pass. The Render build and start were simulated with
  the Blueprint's exact environment.
- Live, read-only, 02:35:
  - exactly two themes;
  - primary settings_data MD5 cc9d382e…, unchanged;
  - backup `sections/design-service.liquid` MD5 ec8d5d29…, equal to the repo, endpoint blank;
  - product template suffix null;
  - variants 390.00 and 400.00.
  - The storefront is reachable via WebFetch. `/apps/calapres-design/ping` is 404 today, as
    expected with no app.
- Next, in order (details in READINESS):
  1. Import the delivery bundle via Codex.
  2. Owner approves Render at about 28 SAR/month, enables Render in this chat, and creates the
     Blueprint.
  3. Owner creates and installs the Dev Dashboard app.
  4. Agent verifies live and connects the backup endpoint.

## Claude implementation checkpoint — design service, 2026-09-23 (audit pass)

- Source `services/design/` (decision 0046, audit amendment):
  - app-proxy HMAC and signed sessions;
  - reserve-then-settle budget, with recorded overshoot and a halt switch;
  - single-worker lease;
  - queue deadline;
  - server-confirmed approval receipts;
  - webhook HMAC, topic and delivery dedupe;
  - write-once SHA-256 originals;
  - maintenance CLI (status, backup, prune, halt, resume);
  - Dockerfile, compose, systemd and Caddy templates.
- Tests (Node 24.21, fake provider only): 32 backend tests plus the JSDOM storefront suite pass.
  The real `server.mjs` was started with generation disabled, a second instance was refused, and
  the Docker file set was started. These prove plumbing, never Arabic quality.
- Cost wording corrected. The budget is a reservation policy, not a provider invoice cap. No
  designs-per-budget number is claimed. Prices and the per-image ceiling stay unverified until
  activation.
- Theme: only `sections/design-service.liquid` changed on backup 166572294400. Its MD5
  ec8d5d291e54c0b961ed86eb2f6db343 equals the repo copy.
  - Added: server-confirmed approval, choice restore after reload (the approval is never
    restored), batch grouping for 9 designs, and a full-size preview link.
  - The endpoint is still blank.
  - Checked in Chromium at 390 px using labelled placeholder tiles.
- Verified unchanged: exactly two themes; primary settings_data MD5 cc9d382e…, with
  product.json and main-product dated 2026-09-09; product 9575273300224 template suffix null;
  variants 390.00 and 400.00 SAR.
- Blocked, with exact actions in `services/design/READINESS.md`:
  - No accessible host. The VPS is unreachable. Catalyst has no organization. Render and Vercel
    are not enabled in this chat, and Render needs a paid disk.
  - Dev Dashboard app and App Proxy.
  - GitHub push, which the session proxy refuses.
- The superseded font-reference experiment is preserved locally on branch
  `preserve/font-reference-20260922` (commits f23d88b, a4f1341). Its files remain on the backup
  theme only.
- Re-checked 2026-09-23 02:20:
  - Push is still 403.
  - Catalyst has no organization.
  - Render, Cloudflare, Vercel and Neon are connected to the account but not enabled in this chat.
  - No tool can create a Shopify app.
  - Nothing was deployed.
  - Cost and timeout wording was tightened: a dispatched request that times out may still be
    billed, and provider limits are not verified hard caps.
- Next safe action: the owner provides a host (VPS access or an approved Render service) and the
  Dev Dashboard app. Then run `README.md` deploy steps 1–6 with generation off. The key, prices,
  ceiling, budget and provider-side limit come last.

## Owner-directed Claude continuation — 2026-09-23

Owner explicitly deferred all API-key setup: implement the remaining unpublished
Shopify personalization first; bind the key and test paid generation last. Owner
then requested continuation in the existing Claude Calapres research conversation:
https://claude.ai/chat/f993608e-437c-40c8-bb98-a2692e03004b

Fresh Shopify read reconfirmed exactly two themes: MAIN 166066389248 and
UNPUBLISHED 166572294400. No theme mutation occurred during this continuation.
Added source drafts only: services/design/security.mjs (proxy HMAC, exact Arabic
name validation, signed receipts) and provider.mjs (direct OpenAI image adapter,
low quality, three separate calls planned, nine layout prompts, no paid retries).
Both passed syntax checks only. They are NOT integrated, deployed or behaviorally
tested. Existing ledger/UI tests are from the previous checkpoint. No API request
or paid image generation occurred. No key is saved in this repository.

Remaining: implement HTTP endpoints and durable original storage, integrate
ledger/worker/receipts, test invalid signatures/names, concurrency, restart, quotas,
approval persistence, gallery restoration and upload/cart. Fix initial pending-job
restoration in the frontend; deploy only changed files to backup. Arrange hosting
and the dedicated Shopify app/proxy through available authorized access; report
real access or paid-hosting blockers. Keep generation disabled until credentials,
validated cost reservation and an explicit budget are configured. Do not claim
that only the OpenAI key remains before hosting and Shopify proxy actually work.

The browser-controlled OpenAI account created a key named Calapres Shopify Name
Designs, but local-save confirmation did not approve any write. No plaintext was
read or retained. The owner sees Codex on MacBook Air while this task runs on Mac
mini; remote browser state must not be claimed visible on the owner's device. Do
not repeat key-creation/confirmation flows; owner explicitly postponed this work.


## Latest personalization implementation — 2026-09-23

- Owner now approved upload-or-generated-name services, no login, retained 3/6/9
  gallery and global spend cap. Explicitly deferred every price change; do not apply SAR 19.
- Live backup 166572294400 now has `sections/design-service.liquid` and
  `templates/product.design-service.json`; main remains 166066389248. No publication
  or product template/price/variant mutation occurred.
- Preview: https://calapres.com/products/مبخرة-كالابريز-الفاخرة-الأبيض?view=design-service&preview_theme_id=166572294400
- Theme/UI checks passed. Generation visibly disabled because endpoint is blank.
  Native upload UI/submission is implemented; new completed-order receipt is untested.
- Tested source-only quota ledger lives in `services/design/`; no backend is hosted.
  Synthetic checks prove accumulated gallery and persistent cap logic, not actual AI output.
- Blockers: no exact spending cap response, dedicated provider credential or hosting
  binding. Remaining work includes real provider adapter, app proxy authentication,
  durable original-image delivery, Arabic/style quality and order receipt verification.
- Resume with decision 0045; preserve existing current variant prices. Earlier
  font-only/app-comparison plans are not the accepted customer experience.

Updated: 2026-09-13. Latest live observations below are dated 2026-09-11 or
earlier and must be refreshed before operational action.

Canonical repository: `A-awd/calapres`. Approved branch: `main`.

## Live Telegram owner-bridge diagnosis — 2026-09-22

- [Live verified] n8n workflow `Owner Telegram Voice Bridge` (`0EQB4mv5NknrXsHM`) is published and
  the Telegram trigger receives owner messages.
- [Live verified] executions `52691` (2026-09-21 23:56:54) and `50456`
  (2026-09-18 22:10:13) both reached `Ask Owner Agent From Text` and failed with
  `Your Gateway credits have been depleted. Please top up to continue.`
- [Live verified] n8n Cloud showed Gateway credits at zero. The failure occurs before the Telegram
  reply node, so no reply is sent.
- [Live verified] the workspace briefly showed `In progress` while applying n8n 2.41.0, then returned
  `Online`. That restart explains temporary availability only; it does not explain the repeated
  September 18/21 agent failures.
- [No production mutation] No workflow, credential, model, message, credit balance, webhook, or
  platform setting was changed. Recovery requires an owner choice between funding Gateway credits
  or separately approving migration to a dedicated direct OpenAI credential; either path requires
  a bounded canary before declaring Telegram restored.

## MCP-first operations health source — 2026-09-22

- [Repository-confirmed] A separate, inactive Calapres operations-health MCP gateway source now
  exposes exactly one read-only tool: `Get_Calapres_Operations_Health`.
- [Repository-confirmed] Its closed schema permits sanitized Telegram owner-bridge health,
  Chatwoot monitoring status, bounded timestamps/counts, and non-secret failure codes only.
- [Not deployed] No n8n workflow, credential, webhook, connector, Telegram bridge, Chatwoot setting,
  message, Shopify record, analytics property, or advertising account was changed.
- [Current-live state unknown] The source does not establish whether Telegram currently works or
  whether Chatwoot has unanswered conversations. Production import, a separate health producer,
  dedicated credentials, activation, connector registration, and a live canary remain approval-gated.
- [Next safe action] Review the source boundary, then obtain explicit owner approval for a bounded
  inactive import and synthetic canary before any production activation.

## Chatwoot integration classification — 2026-09-14

- [Documented and previously live-verified] Chatwoot is connected for Calapres; it is not a missing
  integration. The canonical decisions record the existing Calapres account, Captain assistant,
  WhatsApp, Instagram, and TikTok inbox attachments, and assignment automation. The old all-purpose
  n8n responder remains unpublished.
- [Documented and previously live-verified] Captain is the customer-facing responder. Its isolated
  read-only Shopify order and product-link bridges were implemented separately. The automatic
  paid-order WhatsApp workflow was later implemented and one owner canary reached Chatwoot with
  `delivered` recorded; normal duplicate prevention stopped a repeat send.
- [Current-live state not refreshed] These platform facts are dated. A launcher that cannot access
  Chatwoot or n8n must report a monitoring-access gap, not `Chatwoot missing` or `disconnected`.
- [Remaining operational proof] The next fresh production payment event and new-contact branch have
  not been observed end to end. Physical external-channel delivery for every Captain channel and
  the current platform configuration must not be inferred from Playground or historical evidence.
- [Documentation-only] No Chatwoot, n8n, Shopify, Meta, credential, customer message, or production
  setting was changed by this clarification.

## Confirmed

- GitHub owns sanitized instructions, decisions, code and continuity. Shopify
  owns current store facts; iCloud `عمل/تجارة/Calapres/Ai-Work` owns private
  project documents and media.
- The legacy Drive logo folder was identified with 42 items whose IDs, names and
  sizes matched the prior inventory. Remote byte identity and complete version
  history were not proved; Drive deletion is not approved.
- On 2026-09-11, `https://calapres.com/mda` reached the store with the existing
  campaign parameters. That proves the redirect only, not purchase attribution.
- The owner reported the MDA partnership accepted. Live acceptance, publication
  and campaign measurement were not independently verified.
- The latest recorded live theme fixed duplicate cart tracking. Apple Pay
  succeeded on owner test order #1003, while GA4/Snapchat purchase telemetry
  remained unverified.
- Chatwoot was configured to reopen the same conversation and the optional
  resolution outcome was removed. Historical experimental conversations were
  not deleted.
- The owner requires manual shipping-label release after customized goods are
  ready. The latest recorded embedded OTO auto-create and discounted-checkout
  toggles were off; standalone OTO rules remain unchecked.

## Completed documentation and assets

- The MDA link guide, influencer operating guide, customer-message drafts and
  supporting evidence were saved under the verified iCloud project root. Local
  saves were checked; server sync or second-device restore was not established.
- The full prior root state is preserved byte-for-byte at
  [`STATE.full-through-2026-09-11.md`](STATE.full-through-2026-09-11.md).
  Its receipt records the pre-compaction hash and source commit.
- Detailed MDA continuation evidence remains in
  [the 2026-09-11 handoff](docs/handoffs/2026-09-11-mda-snapchat-continuation.md).

## Pending

- Refresh the live MDA partnership/publication state and purchase evidence
  across Shopify, GA4 and Snapchat.
- Observe the next fresh production payment event and new-contact branch before treating that
  transactional path as fully proven. Do not repeat the delivered owner canary or send a customer
  message merely to manufacture evidence.
- Inspect standalone OTO rules only after pickup/contact/package facts are
  available. Do not create a label, buy shipping or activate automation without
  the applicable authorization.
- Preserve Drive originals until remote byte identity, historical coverage and
  the required deletion approval are complete.
- Review any unpublished creative or theme change against the relevant decision
  and current live theme before publication.

## Blockers and approval gates

- Live commerce and campaign facts are stale until read again.
- Pickup address/contact, packaged weight/dimensions and preferred carrier remain
  owner-supplied facts.
- A payment, shipment purchase, customer message, campaign activation,
  production publication, deletion or permission change requires its applicable
  explicit authorization.
- iCloud upload and independent restore remain unverified where noted.

## Exact next safe action

Perform a read-only refresh of the MDA partnership/publication and existing
purchase-attribution evidence. Continue from verified live results without
repeating payments, sending messages or changing production. Update this file
and `HANDOFF.md` after the result.

## Engraving personalization research — 2026-09-22

- Research only: [Arabic decision report](docs/research/2026-09-22-engraving-personalization.md) compares seven Shopify apps with a custom three-template theme experience.
- Live read-only observation: Calapres is on Basic; the white burner page shows the existing text-only and uploaded-design paths. No three-design approval interface was observed.
- Recommended evaluation: deterministic approved templates, no runtime generative-image dependency; Customily first for documented manufacturing exports, Cloudlift with its paid Export extension as a conditional economical alternative. Arabic shaping, simultaneous previews, output fidelity, machine compatibility, and performance remain untested acceptance gates.
- Basic constraint: custom apps containing Shopify Functions require Plus; a theme-only required checkbox is not server-side checkout enforcement. Any new backend/storage boundary remains a proposal, not an approved architecture change.
- No app installation, theme/product/cart change, order, customer/vendor message, payment, or deployment occurred. No new recurring automation was created.
- Next safe action: obtain the three intended design examples and manufacturing area/file requirements; then scope a bounded unpublished pilot. Do not infer permission to install a paid app or publish a theme from this research request.


## Engraving app trials installed — 2026-09-22

Owner explicitly approved all four installations and GitHub-based unpublished theme experiments. Shopify Installed apps now verifies Customily, Cloudlift LPO, Zepto and Teeinblue. Customily trial ends Oct 1, Teeinblue Oct 6, Zepto Oct 7; Cloudlift is installed with setup pending and no subscription trial date verified. No theme was published or edited in this installation step. Live theme is 166066389248 despite its “test” name. App-created global resources require an audit before preview activation; do not equate an unpublished theme with isolated app installation. See [trial evidence and next action](docs/research/2026-09-22-engraving-app-trials.md). Earlier manual-install blocker is resolved. Daily deadline follow-up is recorded as automation-2. Next: identify GitHub binding, prepare an unpublished experiment target, configure and compare the apps, then retain the proven winner and cancel three losers before trial renewal.
