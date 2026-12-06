# Android runtime integration

## Baseline discovered in Pocket Emulator

The app currently has a SwiftUI package library and persistent APK storage. The
QEMU C bridge is not called by the app, the current Xcode project does not link a
QEMU runtime, and the current Run action reports that execution is unavailable.
The existing Buildroot/Linux guest is not Android. These are real blockers, not
UI issues.

## Engine source

The project pins the public Husk source at:

- Repository: https://github.com/Leviidev/Husk
- Pinned revision: 29abb512d81bf8cc08babcbe7f7007cb557208ef
- Local path: Vendor/Husk/source
- License: GPL-2.0-or-later

This is a source dependency and an integration baseline, not a claim that its
runtime is already linked into Pocket Emulator. The submodule contains the
QEMU-based Android guest runtime, the host/guest package bridge, persistent
guest-image manager, native translation-layer sources, graphics and JIT
integration, build scripts and regression tools.

## Required runtime architecture

Pocket Emulator needs two complementary execution paths:

### 1. Native ARM64 translation layer

For supported APKs, load their arm64-v8a native libraries in the host process
and provide the Android compatibility surface they expect:

- ELF loader, relocations, Bionic ABI and thread-local storage
- JNI, Java/ART compatibility and Android framework shims
- Android asset/resource handling and APK/split-APK extraction
- OpenGL ES through ANGLE/Metal and Vulkan through MoltenVK
- Audio, touch, keyboard, controller, lifecycle and storage integration
- Per-title compatibility reports and regression tests

This path is where low-latency game performance can approach native execution.
It is not equivalent to simply opening an APK or launching its Android package
inside a virtual machine.

### 2. Full Android guest under QEMU

For apps that need Android framework behavior not implemented by the native
layer, boot a complete ARM64 Android guest under QEMU:

- QEMU system-mode ARM64 with TCG and an iOS-compatible executable-code path
- LineageOS system disk, persistent userdata disk and UEFI variables
- Virtio GPU/display, input, audio, networking and a host/guest file bridge
- APK installation, package discovery, launch, pause/resume and clean shutdown
- Guest image versioning, checksums, resumable downloads and persistent storage
- Snapshot compatibility checks tied to guest version, memory, display and CPU

Third-party iPadOS apps cannot assume access to Apple's Hypervisor.framework.
QEMU therefore needs software CPU translation; this has a substantial
performance cost. JIT is a separate executable-memory authorization problem.
A PKCS#12 .p12 signing identity does not grant JIT by itself.

## Release policy

GitHub Actions may build and retain test artifacts, but it must not publish an
IPA to Releases while the runtime is incomplete. A public release is permitted
only after all of the following are verified:

1. A clean, reproducible iOS arm64 build.
2. QEMU initializes and boots the Android guest on a physical iPad.
3. Android reaches sys.boot_completed=1.
4. The guest display is visible and touch, keyboard, audio and network work.
5. An APK installs, launches, resumes and exits through the app.
6. Guest image and userdata persist across force-quit and relaunch.
7. Native translation-layer and QEMU fallback tests pass for the declared
   compatibility set.
8. IPA structure, embedded frameworks, entitlements and source/license notices
   are audited.
9. The release asset is the latest verified IPA, not an unsigned or stale build.

## Benchmarking against Husk

"Better than Husk" must be demonstrated, not assumed. Use the same iPad model,
iPadOS version, APK build, resolution, graphics settings and thermal state.
Compare cold boot, warm launch, frame pacing, memory pressure, battery use,
input latency, audio stability, compatibility coverage and crash rate. Publish
the test device and method with every result.

## Current milestone

The Husk source is pinned and CI verifies that the required engine sources are
present. Pocket Emulator still needs the native engine sources, build products,
guest manager and runtime lifecycle wired into its own app target. Until those
steps and physical-device tests pass, the app must not claim to run Android APKs.
