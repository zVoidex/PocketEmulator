#!/usr/bin/env bash
set -euo pipefail

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EXPECTED_HUSK_COMMIT="29abb512d81bf8cc08babcbe7f7007cb557208ef"
ENGINE="$ROOT/Vendor/Husk/source"

fail() {
  echo "ENGINE VALIDATION FAILED: $*" >&2
  exit 1
}

[[ -f "$ENGINE/scripts/ci_build.sh" ]] || fail "Husk source submodule is missing. Run: git submodule update --init"
[[ -f "$ENGINE/src/app/Husk/QemuRunner.swift" ]] || fail "QEMU runner source is missing"
[[ -f "$ENGINE/src/app/Husk/GuestImage.swift" ]] || fail "Android guest image manager is missing"
[[ -f "$ENGINE/src/app/Husk/HuskBridgeFS.swift" ]] || fail "Android host/guest bridge is missing"
[[ -f "$ENGINE/src/app/Husk/TranslationLayer.swift" ]] || fail "APK translation-layer manager is missing"
[[ -d "$ENGINE/src/translation-layer-next" ]] || fail "Native translation-layer sources are missing"
[[ -f "$ENGINE/scripts/build_ios.sh" ]] || fail "iOS QEMU build script is missing"
[[ -f "$ENGINE/patches/husk-qemu-ios-jit.patch" ]] || fail "iOS QEMU/JIT patch is missing"

ACTUAL="$(git -C "$ENGINE" rev-parse HEAD)"
[[ "$ACTUAL" == "$EXPECTED_HUSK_COMMIT" ]] || fail "Unexpected Husk revision: $ACTUAL (expected $EXPECTED_HUSK_COMMIT)"

if grep -q 'publish-release:' "$ROOT/.github/workflows/release.yml"; then
  fail "unfinished builds must not publish GitHub Releases"
fi

echo "Pinned Android runtime source verified:"
echo "  Husk: $ACTUAL"
echo "  QEMU runner, persistent Android guest manager, host/guest bridge and translation-layer sources: present"
echo "  Automatic IPA release publishing: disabled"
echo "NOTE: this is a source-integrity check, not proof that the engine builds or boots on an iPad."
