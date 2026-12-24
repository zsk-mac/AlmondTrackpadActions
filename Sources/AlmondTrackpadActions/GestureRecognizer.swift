import Foundation
import OpenMultitouchSupport

/// 从触摸帧序列识别三指滑动方向，判定后交给 ActionRunner 执行。
actor GestureRecognizer {
    static let shared = GestureRecognizer()

    private struct Point {
        var x: Float
        var y: Float
    }

    /// 归一化坐标下的位移阈值，先取 0.05，真机测试后按手感调。
    private let threshold: Float = 0.05

    private var isTracking = false
    private var startAverage: Point?
    private var currentAverage: Point?

    /// 每帧调用一次，输入来自 TouchSource 的 [OMSTouchData]。
    func handle(_ touchData: [OMSTouchData]) {
        let count = touchData.count
        let touching = touchData.filter { $0.state == .touching }

        // 三根手指全部处于 touching：开始新一轮手势或持续更新平均位置。
        if count == 3, touching.count == 3 {
            let avg = average(of: touchData)
            if !isTracking {
                isTracking = true
                startAverage = avg
            }
            currentAverage = avg
            return
        }

        // 三指全部抬起：手势结束，判定方向。
        if isTracking, count == 0 {
            finishGesture()
        }
    }

    private func average(of touches: [OMSTouchData]) -> Point {
        let n = Float(touches.count)
        guard n > 0 else { return Point(x: 0, y: 0) }
        let sumX = touches.reduce(Float(0)) { $0 + $1.position.x }
        let sumY = touches.reduce(Float(0)) { $0 + $1.position.y }
        return Point(x: sumX / n, y: sumY / n)
    }

    private func finishGesture() {
        let start = startAverage
        let end = currentAverage

        isTracking = false
        startAverage = nil
        currentAverage = nil

        guard let start, let end else { return }

        let deltaX = end.x - start.x
        let deltaY = end.y - start.y
        let absX = abs(deltaX)
        let absY = abs(deltaY)

        let gesture: Gesture?
        if absX > absY * 1.5 {
            // 水平位移明显大于垂直：当前未映射到任何动作
            gesture = nil
        } else if deltaY > threshold {
            // 归一化坐标 y 向上增大（实测：上滑 deltaY>0），故 deltaY>0 为上滑
            gesture = .threeFingerSwipeUp
        } else if deltaY < -threshold {
            // deltaY<0 为下滑
            gesture = .threeFingerSwipeDown
        } else {
            gesture = nil
        }

        DispatchQueue.main.async {
            if let gesture, let action = GestureMap.action(for: gesture) {
                ActionRunner.run(action)
            }
        }
    }
}
