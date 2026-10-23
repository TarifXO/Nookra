# iOS verification — 23 October 2026

This records the Mac setup and simulator checks for the existing Nookra app. It does not certify release signing, physical-device behavior or App Store readiness.

## Environment

- Apple Silicon Mac, macOS 26.6.2; Xcode 27.1 (27A9275).
- Flutter 3.44.9, Dart 3.12.2, installed locally in the ignored `.tool-cache/flutter` directory.
- iPhone 18 Pro simulator, iOS 27.0. The simulator boots and renders screenshots. This Xcode installation lacks the usual Simulator.app frontend, so checks use the simulator service directly.
- Firebase client JSON and plist agree on the existing `nookra-store-2026` iOS app and `com.nookra.nookra` bundle identifier. Demo mode, App Check and Storage uploads remain disabled. No backend deployment or billing change was made.

## Checks

| Check | Result |
| --- | --- |
| Locked Flutter dependencies | Resolved |
| Flutter analysis | Passed, no issues |
| Flutter unit/state/widget suite | 24 passed |
| iOS Swift Package Manager dependencies | Resolved; Firebase Apple SDK 13.0.0, lockfiles saved |
| Live-config simulator build | Passed with Flutter 3.44.9 |
| Normal customer app launch after tests | Passed; platform configuration only, Arabic home rendered |
| Native live profile/navigation test | Passed, 1 native integration test (48 seconds) |
| Live order/admin/cancellation workflow | Not run; no authorized admin credentials are present on this Mac |
| Physical iPhone/signing | Not run; simulator requested |

Swift Package Manager stages third-party plugin sources under `build/ios/SourcePackages`. `analysis_options.yaml` now excludes generated `build/**` output so dependency examples/tests do not produce false app analysis failures.

The opt-in `integration_test/profile_navigation_test.dart` now also checks the live catalog, Arabic RTL/English LTR, touch scrolling, product navigation and customer rejection from the admin form. The simulator run passed all assertions and deleted its temporary customer. Cleanup is also registered for failed runs. Results are recorded in [IOS_PROFILE_NAVIGATION_VERIFICATION.json](IOS_PROFILE_NAVIGATION_VERIFICATION.json). No live order was submitted because there are no authorized admin credentials available to cancel/restock it. A private ignored test config contains only platform settings and randomly generated synthetic customer credentials; no admin secret is embedded.

The regular customer app was rebuilt from `lib/main.dart` with only `config/firebase.ios.local.json`, installed, and left running after the test. The final Arabic home screenshot passed visual inspection: [simulator screenshot](screenshots/ios-simulator-home.png).

## Xcode 27 compatibility

The initial Flutter 3.44.0 build failed during framework preparation because Xcode 27 rejects verifying multiple architectures in one `lipo -verify_arch` invocation. The framework itself contained both architectures. The local SDK was upgraded to Flutter 3.44.9, which includes Flutter's [official stable backport](https://github.com/flutter/flutter/pull/189792). Use this patch version or a newer compatible 3.44 patch with Xcode 27; no custom SDK patch is required.

## Local commands

From the repository root, enable the project-local SDK for the current terminal:

```sh
source .tool-cache/env.sh
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter build ios --simulator --debug --dart-define-from-file=config/firebase.ios.local.json
flutter test integration_test/profile_navigation_test.dart \
  -d D99E4DFE-1F01-40F8-BED3-20CE7D6D85AA \
  --dart-define-from-file=config/firebase.ios.profile-test.local.json
flutter run -d D99E4DFE-1F01-40F8-BED3-20CE7D6D85AA \
  --dart-define-from-file=config/firebase.ios.local.json
```

The `.tool-cache/env.sh` and test configuration are local setup files, not transferred by Git. The test config must explicitly enable `LIVE_PROFILE_TEST` and contain a fresh synthetic `TEST_EMAIL`/`TEST_PASSWORD`. Never distribute a test build with those defines. Reinstall/run the regular `lib/main.dart` build afterwards.

Flutter doctor also reports the deliberately pinned SDK checkout as an unknown channel, no Android SDK, and no CocoaPods. Android installation is outside this simulator setup. Every resolved native plugin supplies a Swift Package Manager manifest. The simulator build passed without CocoaPods.
