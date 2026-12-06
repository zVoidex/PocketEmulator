# Pocket Emulator

Pocket Emulator is an iPad-first Android package library and an in-progress local Android compatibility project.

## Current app features

- Reference-inspired dark iPad UI with **Sources**, **Apps** and **Settings** tabs (no Tweaks tab).
- My Apps screen with package cards, Run action, search, sorting, export and delete.
- Import APK, XAPK, APKM and APKS files from Files.
- Imported packages are copied to persistent app storage and indexed automatically.
- SHA-256 duplicate detection prevents creating a second copy of the same package.
- Existing library entries are migrated by hashing their stored package files on first launch after the update.
- Source URLs can be saved, searched, opened and removed.
- iPad multitasking configuration with multiple-window support.
- PKCS#12 (.p12) signing identity validation and Keychain storage. The certificate password is used for validation and is not persisted.

## Android runtime integration status

The repository pins the Husk Android runtime source as a Git submodule at
Vendor/Husk/source (GPL-2.0-or-later). CI checks that the pinned source,
QEMU runner, Android guest manager, host/guest bridge and translation-layer
sources are present. This is an integration baseline, not a claim that those
components are already linked into the Pocket Emulator app.

See [Android runtime integration](docs/ANDROID_RUNTIME_INTEGRATION.md) for the
architecture, technical constraints, benchmark criteria and release gates.

## Important execution status

**Android application execution is not implemented yet.** The Run button reports that the execution backend is not connected. Importing and saving an APK does not make it executable on iPadOS.

The Android VM still needs:
- A compatible ARM64 Android kernel and boot/system/vendor images.
- A persistent writable userdata disk.
- QEMU integration with a compatible Android machine configuration.
- Graphics, input, audio and lifecycle integration.
- Package installation and runtime launch integration.
- Performance and compatibility tests on physical iPad hardware.

The proposed Translation Layer is also not implemented. The current Sources screen stores URLs; it does not yet parse repository feeds or install packages from them.

## JIT and certificates

A .p12 file is a PKCS#12 signing identity. The app validates the identity and stores the original file in the iOS Keychain with device-only accessibility. The password is not stored.

**A signing certificate alone does not grant a JIT entitlement or activate JIT.** JIT activation is a separate device authorization/developer workflow. Pocket Emulator currently reports JIT as not activated and does not claim that certificate import enables it.

## Multitasking

The iOS target is configured not to require full screen and declares multiple-scene support. iPadOS controls Split View and Slide Over placement. The app also exposes an option to open another Pocket Emulator window.

## Build

The Xcode project is generated with XcodeGen:

```sh
brew install xcodegen
xcodegen generate
xcodebuild -project PocketEmulator.xcodeproj -scheme PocketEmulator -sdk iphoneos -configuration Release -destination 'generic/platform=iOS' CODE_SIGNING_ALLOWED=NO build
```

GitHub Actions currently builds an unsigned iOS IPA as a short-lived CI artifact only. It does not publish GitHub Releases. A release will be created only after the Android runtime passes the documented physical-device acceptance tests. An unsigned IPA must be signed through a legitimate iOS app installation workflow before installation on a stock iPad.

## Repository layout

- `PocketEmulator/ContentView.swift`: UI, package library, source list and certificate settings.
- `PocketEmulator/PocketEmulatorApp.swift`: multi-window SwiftUI scene.
- `PocketEmulator/QEMUBridge.c` and `QEMUBridge.h`: retained QEMU bridge infrastructure for future Android integration.
- `project.yml`: XcodeGen configuration, iPad multitasking and deployment target.
- `.github/workflows/release.yml`: iOS build and unsigned IPA release.
