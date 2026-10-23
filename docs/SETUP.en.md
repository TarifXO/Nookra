# Nookra setup

## Requirements and demo

Flutter 3.44 / Dart 3.12, Android API 24+, Android Studio. iOS requires macOS, Xcode and iOS 15+. Firebase CLI is needed to deploy rules and Hosting. Node 22 and Java 21 run the optional Functions/emulator suite.

Run flutter pub get, then flutter run. The default DEMO_MODE=true is an explicitly labeled local demo; it does not place real orders. A live configuration never falls back to demo data.

## Live Firebase on the free Spark plan

1. Create a Firebase project dedicated to this store. Register separate Android, iOS and Studio Web applications. The generated native identifier is com.nookra.nookra; rebrand it consistently before registering different identifiers.
2. Initialize Firebase Authentication and enable Email/Password. Create a Cloud Firestore database.
3. Copy config/firebase.example.json to platform-specific *.local.json files and enter the corresponding client app settings. Never embed Admin SDK credentials or a service-account key in Flutter.
4. Set DEMO_MODE=false. Keep APP_CHECK_ENABLED=false until platform providers are configured. Keep STORAGE_UPLOADS_ENABLED=false on Spark. Existing HTTPS product images and the original procedural illustrations work without Storage.
5. Deploy the actual security boundary: firebase deploy --only firestore --project YOUR_PROJECT_ID.
6. Seed products using functions/scripts/seed.mjs with trusted owner Application Default Credentials. Set GCLOUD_PROJECT. The production seed requires --production and refuses to overwrite existing products or stock.
7. Register the owner account, then grant its admin custom claim from a trusted machine: npm --prefix functions run admin -- AUTH_UID. Sign out and back in after granting access. Public signup never grants admin access.
8. Run flutter run --dart-define-from-file=config/firebase.android.local.json.

The current FirebaseRepository uses Firestore transactions and security rules. Cloud Functions are not needed for accounts, orders, product editing, or order status updates. The optional functions/ implementation remains a tested reference for a future paid backend; switching to it requires an explicit client migration and revalidation. Do not deploy paid services simply to run the Spark app.

## Admin panel

Build with flutter build web --release --target lib/admin_main.dart --dart-define-from-file=config/firebase.admin.local.json --output build/admin.

Create a separate Firebase Hosting site, apply it to the studio target, and run firebase deploy --only hosting:studio --project YOUR_PROJECT_ID. The supplied firebase.json serves build/admin at the site's root. Add the site's domain to Firebase Auth authorized domains. Native customer and web admin have independent sessions on their respective platforms.

The app profile also has a dedicated Admin sign-in route. It checks the server-issued claim and has no registration option. The admin panel opens this dedicated form. A customer account is signed out if it attempts admin sign-in.

## Checkout and security contract

An order supports 1–8 distinct products and 1–20 units of each. This explicit boundary keeps the full atomic validation within Firestore rule limits. The rules verify canonical prices and bilingual names, quantities, integer minor-unit totals, coupon, shipping, active products, inventory changes, ownership and timestamps. All stock updates, the order, and the per-account rate counter must commit together.

Orders are cash on delivery, currency EGP. WELCOME10 applies a repeatable 10% discount. Shipping is EGP 65 below EGP 1,500 after discount, otherwise free; a zero-price order also has zero shipping. Change firestore.rules, the quote in domain/models.dart, tests, and any optional Functions logic together when changing policies.

The persisted random request key prevents duplicate orders across retries/restarts while local app data remains. A retry reads the existing order, does not decrement stock again, and rejects changed content under that key. After clearing app data/reinstalling, inspect order history before repeating a previously uncertain order.

The rules cap new orders at twenty per account per hour and prevent resetting the counter. They prevent customers from editing catalog prices, granting roles, viewing others' orders, or changing order status. Only admin claims manage products and valid order transitions. Admin cancellation restores stock atomically and repeated cancellation is a no-op.

Account deletion requires recent sign-in, redacts address/name/phone and customer linkage from retained orders, and deletes the Auth account. The opaque hourly checkout counter remains to prevent resetting limits. Financial/item history is retained. Password recovery is initiated by the user from the sign-in form.

## Storage and App Check

Cloud Storage uploads require billing for this project configuration. On Spark, use HTTPS URLs or built-in artwork; upload controls stay hidden. After explicitly enabling Blaze and creating the bucket, deploy storage.rules and set STORAGE_UPLOADS_ENABLED=true.

App Check is additional hardening and is not currently enforced on the live Spark deployment. Configure Play Integrity, App Attest/DeviceCheck and web reCAPTCHA before setting APP_CHECK_ENABLED=true. Keep debug tokens private; do not ship them or a debug provider as a release configuration. Verify requests before enforcing App Check in the Console.

## Tests and device builds

~~~sh
flutter analyze
flutter test
npm --prefix functions ci
npm --prefix functions test
firebase emulators:exec --project demo-nookra --only firestore "npm --prefix functions run test:spark"
firebase emulators:exec --project demo-nookra --only auth,firestore,functions,storage "npm --prefix functions run test:emulator"
flutter build apk --profile --dart-define-from-file=config/firebase.android.local.json
~~~

integration_test/live_test.dart is opt-in via LIVE_TEST=true. Use a private config containing synthetic TEST_EMAIL/TEST_PASSWORD and authorized ADMIN_EMAIL/ADMIN_PASSWORD. It operates on the configured real project: registration, order, cancellation/restock, account redaction/deletion, and a native frame sample. Never distribute a test APK with those defines. The test_driver supports flutter drive in profile mode.

For publication configure the owner's keystore using android/key.properties.example and build a signed release AAB. On macOS supply iOS-specific defines, configure Apple signing and test on an iPhone. The included Windows profile/debug APK is for device verification, not store submission.

## Limits and distribution

Single store; cash on delivery; no payment gateway, delivery-driver app, variant SKUs, tax integration, or multi-tenant SaaS. Catalog search operates on the loaded catalog; the UI builds visible cards lazily, but large catalogs still need server pagination/search. Order lists and admin metrics cover the latest 100 orders. Cart/favorites are local to a device. Replace support contact, legal policies, and delivery commitments before public launch.

tool/package.ps1 excludes local configs, owner/test credentials, build outputs, dependencies, logs and signing keys. Each buyer must create their own independent Firebase project. Keep lockfiles and font licenses. Marketplace approval is separate from these technical checks.


Signup requires a display name stored in Firebase Auth. Existing users can edit it from Profile. Main-tab Back returns Home and does not exit from Home. See SELLING_GUIDE.md for rebranding and independent buyer deployments.
