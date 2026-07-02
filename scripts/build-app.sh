#!/usr/bin/env bash
set -euo pipefail

ROOT_DIR="$(cd "$(dirname "$0")/.." && pwd)"
APP_NAME="Multi Browser Hub"
BUNDLE_NAME="${APP_NAME}.app"
DIST_DIR="${ROOT_DIR}/dist"
APP_DIR="${DIST_DIR}/${BUNDLE_NAME}"
CONTENTS_DIR="${APP_DIR}/Contents"
MACOS_DIR="${CONTENTS_DIR}/MacOS"
RESOURCES_DIR="${CONTENTS_DIR}/Resources"
ICONSET_DIR="${DIST_DIR}/AppIcon.iconset"
ICON_PATH="${DIST_DIR}/AppIcon.icns"

cd "${ROOT_DIR}"

swift build -c release --product MultiBrowserHub
BIN_DIR="$(swift build -c release --show-bin-path)"

rm -rf "${APP_DIR}"
mkdir -p "${MACOS_DIR}" "${RESOURCES_DIR}"

cp "${BIN_DIR}/MultiBrowserHub" "${MACOS_DIR}/MultiBrowserHub"
cp "${ROOT_DIR}/Packaging/Info.plist" "${CONTENTS_DIR}/Info.plist"
swift "${ROOT_DIR}/scripts/generate-icon.swift" "${ICONSET_DIR}"
iconutil -c icns "${ICONSET_DIR}" -o "${ICON_PATH}"
cp "${ICON_PATH}" "${RESOURCES_DIR}/AppIcon.icns"
printf "APPL????" > "${CONTENTS_DIR}/PkgInfo"
chmod +x "${MACOS_DIR}/MultiBrowserHub"

/System/Library/Frameworks/CoreServices.framework/Frameworks/LaunchServices.framework/Support/lsregister -f "${APP_DIR}"

echo "Built ${APP_DIR}"
