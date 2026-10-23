# Verification — 23 October 2026

This report records checks actually completed in this Windows workspace and on a connected Samsung SM-A175F. It is not marketplace approval or certification across every device.

| Check | Result |
| --- | --- |
| Flutter analyzer | No issues |
| Flutter unit/state/widget tests | 24 passed |
| Backend domain unit tests | 7 passed |
| Firebase emulator integration/security tests | 17 passed (11 Spark + 6 optional Functions/Storage/Auth) |
| Production npm dependency audit | 0 reported vulnerabilities |
| Live Studio web release build and Firebase Hosting deployment | Passed |
| Real web admin sign-in and product save | Passed |
| Live Android profile build | Passed |
| Native live account/order/admin workflow | Passed |
| iOS build/device testing | Mac simulator build and live profile/navigation test passed; see [iOS verification](IOS_VERIFICATION.md). Physical iPhone/signing untested |

## Live Firebase and phone workflow

The independent nookra-store-2026 project remains on Spark. Email/Password Auth is enabled. Firestore rules and order-history indexes are deployed. The native app uses real Firebase configuration; it does not use demo data. Nookra Studio uses its own registered Web app and separate Hosting site, sharing the same Nookra database.

The phone workflow created a synthetic customer through the actual registration form, submitted the checkout form, observed its order in customer history and admin streams, confirmed and cancelled the order, repeated cancellation without a second restock, observed the changed status as the customer, and deleted the synthetic account with order PII redaction. The real web admin independently displayed the phone order without a reload.

The opt-in profile integration harness registers a simulated keyboard. For checkout it invokes the actual enabled button handler after filling the real form; touch-based address-form checkout is also covered by the widget suite. Earlier harness runs exposed keyboard/scroll synchronization problems and were corrected before the successful workflow. Interrupted temporary accounts with no orders were removed.

Test order: NK-33d285ed4d1086579e29a6ab. It remains cancelled and anonymized as a verification record; no fulfillment should occur. Inventory was restored. The normal customer APK is built from lib/main.dart with platform Firebase settings only, excluding the test defines and admin password.

## Performance sample

On the Samsung device, the successful Flutter profile workflow recorded 509 frames during four catalog/profile round trips with scrolling. P95 UI/build time: 13.061 ms. P95 raster time: 9.655 ms. This is a warm, single-device sample, not a universal FPS claim. Raw summary: PERFORMANCE.json.

The catalog uses lazy SliverGrid cards, verified with a 200-product fixture. Search updates are debounced for 150 ms, themes are cached, decoded remote image width is bounded, and startup prefers cached Auth tokens. Stale admin product edits fail instead of overwriting stock changed by checkout. Account stream generations prevent old account data arriving into a newer session.

## Regression and security coverage

- Profile language shows the current selection, switches explicitly in both directions and persists it.
- Separate admin login has no signup option and rejects a customer account; role registration cannot be requested publicly.
- Arabic RTL, English LTR, responsive 360/390/1440 layouts, retained cart and favorites.
- Checkout retry keys survive app restart. Duplicate requests do not deduct stock twice.
- Spark rules verify canonical price/name, quantities, totals, discounts, shipping, stock and ownership atomically.
- All eight distinct products fit the access/evaluation budget. Duplicate lines, overselling, missing stock/rate writes, forged totals and role escalation fail.
- Hourly counters cannot be reset or detached from a valid new order.
- Customers cannot see others' orders or change catalog/status; admin transitions cannot rewrite order totals.
- Recent account deletion removes Auth and redacts retained order fulfillment data. The opaque counter remains to prevent limit resets.
- Optional Functions/Storage suites also pass; those services are not required or deployed on the live Spark plan.

The emulator suites used the installed Node 24.14.1 and Java 21. Optional Functions and supplied CI target Node 22; remote CI has not been run here. Flutter 3.44 emits a forward-compatibility warning for Firebase plugins using KGP. Recheck tool/plugin compatibility when upgrading Flutter.

## Current operational limits

Cash on delivery; single store; up to eight distinct products per order and twenty units each; twenty new orders per account per hour. Order lists/admin metrics show the latest 100 orders. Cart/favorites are device-local. The catalog is still downloaded for local search, despite lazy rendering; very large stores need backend pagination/search.

Storage uploads remain off because the owner requested the free plan. HTTPS product image URLs and procedural artwork work. App Check providers/enforcement have not been configured; Auth claims and Firestore rules are the current authorization boundary. Cloud Functions are optional source only and are not invoked by the client.

Owner credentials and platform config are in config/*.local.json and excluded from the source archive. Release signing, physical iPhone verification, the live iOS order/admin workflow, merchant support contact, policies and delivery commitments remain release configuration work. The installed profile APK is for verification, not a signed store submission.

## Signup names and main-screen Back update

Signup now requires a 2–80 character display name, normalizes spacing and saves the name in Firebase Authentication. Profile displays the name with the email; existing accounts can edit their name. A separate physical-device test verified registration, profile display, editing, server persistence after sign-out/sign-in, and removal of the temporary test account. See PROFILE_NAVIGATION_VERIFICATION.json.

Back on Shop, Saved, Bag and Profile returns to Discover/Home. Back on Home keeps the app open. Back from a pushed page dismisses that page first. The main-tab behavior passed widget and native-device tests; pushed-page behavior passed widget tests. No Firestore rule/schema changes were required for display names.

The earlier 509-frame performance sample predates this small profile/navigation update; it has not been rerun as a new performance benchmark.
