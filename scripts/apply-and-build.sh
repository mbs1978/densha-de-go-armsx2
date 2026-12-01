#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
ARMSX2_DIR="${1:-${ROOT_DIR}/ARMSX2}"
VARIANT="${VARIANT:-GithubRelease}"

if [[ ! -d "${ARMSX2_DIR}/.git" ]]; then
  git clone --depth 1 https://github.com/ARMSX2/ARMSX2.git "${ARMSX2_DIR}"
fi

if ! git -C "${ARMSX2_DIR}" apply --check "${ROOT_DIR}/patches/taito-shinkansen-usb.patch" 2>/dev/null; then
  echo "Patch appears already applied (or tree differs); skipping git am."
else
  git -C "${ARMSX2_DIR}" checkout -B feat/taito-shinkansen-usb
  git -C "${ARMSX2_DIR}" am "${ROOT_DIR}/patches/taito-shinkansen-usb.patch"
fi

if [[ -n "${ANDROID_HOME:-}" && ! -f "${ARMSX2_DIR}/platforms/android/local.properties" ]]; then
  echo "sdk.dir=${ANDROID_HOME}" > "${ARMSX2_DIR}/platforms/android/local.properties"
fi

python3 "${ARMSX2_DIR}/platforms/android/app/src/main/cpp/3rdparty/shaderc/utils/git-sync-deps"

cd "${ARMSX2_DIR}/platforms/android"
./gradlew ":app:assemble${VARIANT}" --no-daemon --stacktrace
