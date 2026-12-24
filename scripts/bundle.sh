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
# 动态定位框架：优先 release 产物（新布局 .build/out/Products/Release），
# 找不到再回退到 artifacts 源目录，兼容不同 SwiftPM 构建目录布局。
FRAMEWORK_SRC="$(find .build -type d -name "${FRAMEWORK_NAME}.framework" | grep -i 'release' | head -1)"
if [ -z "${FRAMEWORK_SRC}" ]; then
  FRAMEWORK_SRC="$(find .build -type d -name "${FRAMEWORK_NAME}.framework" | head -1)"
fi
if [ -z "${FRAMEWORK_SRC}" ] || [ ! -d "${FRAMEWORK_SRC}" ]; then
  echo "错误：找不到 ${FRAMEWORK_NAME}.framework" >&2
  exit 1
fi
echo "使用框架: ${FRAMEWORK_SRC}"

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
