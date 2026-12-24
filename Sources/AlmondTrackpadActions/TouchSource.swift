import Foundation
import OpenMultitouchSupport

/// 从 MultitouchSupport 读取触控板原始触摸帧（只读旁路，不拦截系统手势），
/// 逐帧交给 GestureRecognizer 做手势识别。
enum TouchSource {
    static func start() {
        let manager = OMSManager.shared

        Task {
            for await touchData in manager.touchDataStream {
                await GestureRecognizer.shared.handle(touchData)
            }
        }

        _ = manager.startListening()
    }
}
