# AlmondTrackpadActions

macOS 菜单栏应用：通过 MultitouchSupport 读取触控板原始触摸数据，识别固定的
多指滑动手势，映射到预设动作。全程只读旁路，不拦截系统原生手势。

## 功能

| 手势 | 动作 |
| --- | --- |
| 三指上滑 | 切换最前窗口全屏 |
| 三指下滑 | 关闭最前窗口 |

- 菜单栏常驻，无 Dock 图标（LSUIElement）。
- 辅助功能权限未授权时，菜单栏图标变为警告三角形并给出提示，动作不执行但不会静默失败。

## 权限

- 读取触控板原始数据（MultitouchSupport / OpenMultitouchSupport）：无需额外 TCC 授权。
- 执行动作（合成快捷键 / 辅助功能点击绿色按钮）：需要「辅助功能（Accessibility）」权限。
- 不申请屏幕录制、摄像头、自动化等权限。

## 使用

### 环境要求

- macOS 15.0+
- Xcode 26.2+（Swift Tools 6.2）

### 打包 .app

```bash
./scripts/bundle.sh
```

产物在 `build/AlmondTrackpadActions.app`。双击即可运行，也可拖入「应用程序」。

### 首次授权

1. 打开 `AlmondTrackpadActions.app`。
2. 到「系统设置 → 隐私与安全性 → 辅助功能」，勾选 AlmondTrackpadActions。
3. 若菜单栏图标是警告三角形，说明尚未授权，勾选后即恢复正常。

> 每次重新打包后 ad-hoc 签名会变化，macOS 可能要求重新勾选辅助功能权限。

## 开发

### 代码结构

- `Sources/AlmondTrackpadActions/TouchSource.swift`：封装 OpenMultitouchSupport，逐帧输出触摸数据。
- `Sources/AlmondTrackpadActions/GestureRecognizer.swift`：从触摸帧序列识别三指滑动方向。
- `Sources/AlmondTrackpadActions/GestureMap.swift`：Gesture 枚举 → Action 枚举 的硬编码映射。
- `Sources/AlmondTrackpadActions/ActionRunner.swift`：执行动作（⌘W 关窗、辅助功能点击绿色按钮切全屏）。
- `Sources/AlmondTrackpadActions/main.swift`：菜单栏入口与权限状态展示。

### 本地编译

```bash
swift build            # Debug
swift build -c release # Release（打包脚本内部使用）
```

### 新增手势或动作

手势识别层与动作执行层之间只通过枚举通信，不传递底层事件。新增一种手势/动作需改动三处：

1. `GestureRecognizer.swift`：识别逻辑（手指数 + 位移方向判定）。
2. `GestureMap.swift`：Gesture / Action 枚举 + 硬编码映射。
3. `ActionRunner.swift`：动作实现（合成快捷键或辅助功能 API）。

### 注意事项

- App 未启用沙箱（Info.plist 不含 `com.apple.security.app-sandbox`），这是 OpenMultitouchSupport 的硬性要求。
- 不生成 `.xcodeproj`，仅用 Swift Package Manager。
- 唯一第三方依赖为 [OpenMultitouchSupport](https://github.com/Kyome22/OpenMultitouchSupport)。
- 运行期保持静默，不写日志文件、不打印调试日志。
