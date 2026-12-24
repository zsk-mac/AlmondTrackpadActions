import Foundation

/// 固定支持的三指滑动手势。
enum Gesture: String {
    case threeFingerSwipeDown
    case threeFingerSwipeUp
}

/// 预设动作。
enum Action {
    case closeWindow
    case toggleFullScreen
}

/// 手势 → 动作 的硬编码映射。
/// 约定：每加一种手势或动作，只改这个文件。
enum GestureMap {
    static func action(for gesture: Gesture) -> Action? {
        switch gesture {
        case .threeFingerSwipeDown:
            return .closeWindow
        case .threeFingerSwipeUp:
            return .toggleFullScreen
        }
    }
}
