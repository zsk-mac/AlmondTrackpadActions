#!/usr/bin/env bash
set -euo pipefail

# 打包 AlmondTrackpadActions 为 .app
# 产物：build/AlmondTrackpadActions.app

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
cd "${SCRIPT_DIR}/.."

APP_NAME="AlmondTrackpadActions"
BIN_PATH=".build/release/${APP_NAME}"
BUILD_DIR="build"
APP_DIR="${BUILD_DIR}/${APP_NAME}.app"
CONTENTS_DIR="${APP_DIR}/Contents"
FRAMEWORK_NAME="OpenMultitouchSupportXCF"
FRAMEWORK_SRC=".build/out/Products/Release/${FRAMEWORK_NAME}.framework"

echo "==> swift build -c release"
swift build -c release

echo "==> 组装 .app 包"
rm -rf "${APP_DIR}"
mkdir -p "${CONTENTS_DIR}/MacOS" "${CONTENTS_DIR}/Resources" "${CONTENTS_DIR}/Frameworks"

cp "${BIN_PATH}" "${CONTENTS_DIR}/MacOS/${APP_NAME}"

# 内嵌 OpenMultitouchSupportXCF.framework（可执行文件以 @rpath 依赖它）
ditto "${FRAMEWORK_SRC}" "${CONTENTS_DIR}/Frameworks/${FRAMEWORK_NAME}.framework"

# 让 @rpath 能定位到内嵌框架
install_name_tool -add_rpath "@executable_path/../Frameworks" "${CONTENTS_DIR}/MacOS/${APP_NAME}"

cat > "${CONTENTS_DIR}/Info.plist" <<PLIST
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>CFBundleExecutable</key>
    <string>${APP_NAME}</string>
    <key>CFBundleIdentifier</key>
    <string>com.example.${APP_NAME}</string>
    <key>CFBundleName</key>
    <string>${APP_NAME}</string>
    <key>CFBundlePackageType</key>
    <string>APPL</string>
    <key>CFBundleShortVersionString</key>
    <string>0.1.0</string>
    <key>CFBundleVersion</key>
    <string>1</string>
    <key>LSMinimumSystemVersion</key>
    <string>15.0</string>
    <key>LSUIElement</key>
    <true/>
    <key>NSHighResolutionCapable</key>
    <true/>
</dict>
</plist>
PLIST

echo "==> ad-hoc 签名"
codesign --force --sign - "${CONTENTS_DIR}/Frameworks/${FRAMEWORK_NAME}.framework"
codesign --force --sign - "${APP_DIR}"

echo "==> 完成：${APP_DIR}"
