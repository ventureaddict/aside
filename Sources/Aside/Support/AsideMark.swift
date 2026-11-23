import SwiftUI

/// Three open corners, leaving a space for the thing you noticed.
struct AsideMark: Shape {
    func path(in rect: CGRect) -> Path {
        let points: [CGPoint] = [.init(x: 8, y: 3), .init(x: 18, y: 3), .init(x: 18, y: 7), .init(x: 12, y: 7), .init(x: 12, y: 12), .init(x: 8, y: 16)]
        let scale = min(rect.width, rect.height) / 32
        var path = Path()
        for step in 0..<3 {
            let angle = Double(step) * .pi * 2 / 3
            for (index, point) in points.enumerated() {
                let x = point.x - 16, y = point.y - 16
                let transformed = CGPoint(x: rect.midX + (x * cos(angle) - y * sin(angle)) * scale, y: rect.midY + (x * sin(angle) + y * cos(angle)) * scale)
                if index == 0 { path.move(to: transformed) } else { path.addLine(to: transformed) }
            }
            path.closeSubpath()
        }
        return path
    }
}
