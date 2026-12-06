# Pocket Emulator

Pocket Emulator is an iPad-first project for managing Android application packages and, eventually, running them through two local execution paths.

## Current status

Implemented:
- Native SwiftUI navigation with Home, Library, Android and Settings sections.
- Local import and persistent storage for APK, XAPK, APKM and APKS files.
- Search, delete and export of imported packages.
- Separate import choices for the planned Translation Layer and Android VM paths.

Not implemented yet:
- The Translation Layer does not execute Android applications.
- The Android VM does not yet boot an Android guest image or install/run APKs.
- JIT-less compatibility for Android apps has not been achieved or verified.
- A .p12 signing certificate is not an Android runtime and does not make APKs executable on iPadOS.

The app intentionally labels imported packages as stored rather than runnable until an execution backend is implemented and tested.

## Architecture direction

### Translation Layer
A future compatibility/runtime layer intended to run a limited, explicitly supported set of Android games without booting a full Android guest. This requires substantial runtime and API compatibility engineering; APK import alone cannot provide it.

### Android virtual machine
A future ARM64 Android guest running under the QEMU TCI interpreter once the runtime and guest images are integrated. This requires a compatible Android kernel, boot image, system/vendor images, writable userdata storage, graphics/input integration and device-specific performance testing. The existing QEMU bridge is retained as reusable infrastructure; the previous Pocket Linux guest is no longer the product target.

## Build

The iOS project is generated with XcodeGen:

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project PocketEmulator.xcodeproj -scheme PocketEmulator -sdk iphoneos -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

The GitHub Actions workflow builds an unsigned iOS IPA. The QEMU bridge is retained in source, but no Android guest image or execution backend is bundled yet. The resulting IPA must be signed through a legitimate iOS app installation workflow before it can be installed on a stock iPad.

## Device target and limitations

- Initial target: iPad, including the 9th-generation A13 device.
- The planned QEMU TCI path is interpreted and slower than JIT or hardware-assisted virtualization.
- No cloud GPU or paid server is required by the intended local architecture.
- Actual Android boot performance and app compatibility are not claimed until tested on physical iPad hardware.
- A signing certificate is for iOS app signing; it is not a substitute for an Android runtime or a JIT entitlement.

## Repository layout

- `PocketEmulator/`: SwiftUI app, local package library and retained QEMU bridge.
- `Scripts/collect-qemu-frameworks.sh`: retained tooling for a future QEMU runtime integration.
- `.github/workflows/release.yml`: builds and publishes an unsigned iOS IPA.
- Legacy Pocket Linux guest boot UI and build pipeline have been retired. The remaining QEMU bridge is retained as reusable infrastructure for the Android VM backend.
