# Continue Nookra on a MacBook

This is the existing Flutter project, independent of GlowMart. Android and Studio have been built and tested. The Mac iOS simulator build and live catalog/profile/navigation checks have now passed; see [iOS verification](IOS_VERIFICATION.md). Physical iPhone signing and the live iOS order/admin workflow still need verification.

## Clone and open

1. Sign into GitHub on the Mac with access to this private repository.
2. Clone it using GitHub Desktop, or `git clone YOUR_PRIVATE_REPOSITORY_URL` in Terminal. Open the resulting Nookra folder in a local Codex chat and sign in with your existing ChatGPT account.
3. Install Xcode, complete its first launch, install iOS platform/simulator support, and add your Apple Account in Xcode Settings for physical-device signing. Use Flutter 3.44.9 / Dart 3.12.2 compatible with the checked-in lockfile. With Xcode 27, the original Flutter 3.44.0 has a framework architecture-verification bug fixed in later 3.44 patches; see [the Mac verification report](IOS_VERIFICATION.md). Let `flutter doctor -v` identify missing tooling.

## Restore your local configuration

The repository intentionally excludes local configs, passwords, service-account keys, signing files, deployment bindings and generated builds. Transfer these existing files privately from your Windows Nookra/config directory into this clone's config directory:

- `firebase.ios.local.json`
- `GoogleService-Info.ios.local.plist`

These client configuration files belong to the existing `nookra-store-2026` Firebase project. Do not copy admin passwords, synthetic test-account files or Admin SDK credentials into the app. Do not enable billing. Keep `APP_CHECK_ENABLED=false` and `STORAGE_UPLOADS_ENABLED=false` until explicitly configured.

The app initializes Firebase from platform-specific Dart defines. Do not use the Android app ID for iOS or replace the existing initialization with unrelated generated configuration. Check that the iOS app registration and Xcode bundle identifier match (`com.nookra.nookra`). A signing-related bundle ID change must also be reflected in the Firebase registration/config and lib/bootstrap.dart.

## First build and device test

Run from the repository root after Flutter is installed and on PATH:

On the configured Mac, `source .tool-cache/env.sh` enables the ignored project-local SDK and package cache for the current terminal. These local tools are not transferred by Git.

```sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
open -a Simulator
flutter devices
flutter run -d YOUR_IOS_DEVICE_ID --dart-define-from-file=config/firebase.ios.local.json
```

Open `ios/Runner.xcworkspace` in Xcode for Apple signing. Select Runner, enable automatic signing and choose your team. Connect/trust your iPhone and enable Developer Mode when requested. The project uses Flutter Swift Package Manager integration; let Flutter resolve packages and follow its diagnostics if a plugin requires additional tooling.

Verify real signup/name persistence, customer/admin login separation, orders and stock changes, Arabic/English layouts, gestures, animations and account deletion. Use authorized synthetic test accounts and cancel any test orders. Use a private opt-in test config if running integration tests; never commit it or distribute an integration-test build.

Personal Team signing supports initial personal device testing subject to Apple's restrictions. TestFlight/App Store distribution requires the Apple Developer Program and release signing. Keep the app's profile/test builds separate from distributable release builds.

Read `docs/SETUP.en.md`, `docs/VERIFICATION.md` and `docs/SELLING_GUIDE.md` for backend constraints, completed Android checks and buyer delivery requirements. Android and iOS use the same Nookra store backend and Studio; no new database is needed for this iOS version.

## Keep Windows and Mac in sync

Before starting work on either machine, commit or stash any local changes, then run:

```sh
git pull --ff-only
```

After reviewing your changes, explicitly stage the files you intend to share:

```sh
git add PATH_TO_CHANGED_FILE
git commit -m "Describe the change"
git push
```

Pull those commits on the other machine. Commit lockfiles and source, but keep ignored local configuration and signing material separate. Coordinate edits to avoid working on the same files simultaneously. GitHub carries the repository; it does not transfer local Firebase config, Xcode installations, signing certificates or Codex chat state.

## Starter prompt for Codex on the Mac

> Continue preparing this existing Nookra Flutter app for iOS. Read docs/MACBOOK_SETUP.md, docs/SETUP.en.md and docs/VERIFICATION.md first. Check Xcode and Flutter, resolve the iOS packages, and run the app in the iPhone simulator using config/firebase.ios.local.json. Keep the existing Firebase project nookra-store-2026 on Spark. Verify names, customer/admin sign-in, orders, navigation, Arabic/English layouts and animations. Fix iOS issues, then help configure Apple signing and run on my connected iPhone. Keep credentials private and report anything that still needs device verification.
