import CoreGraphics
import Foundation

public enum BadgePlacement {
    public static func defaultOrigin(
        badgeSize: CGSize,
        in visibleFrame: CGRect,
        existingCount: Int,
        margin: CGFloat = 20,
        verticalStep: CGFloat = 46
    ) -> CGPoint {
        let usableHeight = max(visibleFrame.height - (margin * 2) - badgeSize.height, 0)
        let rowsPerColumn = max(Int(usableHeight / verticalStep) + 1, 1)
        let index = max(existingCount, 0)
        let row = index % rowsPerColumn
        let column = index / rowsPerColumn

        let x = visibleFrame.maxX - badgeSize.width - margin - CGFloat(column) * (badgeSize.width + 12)
        let y = visibleFrame.maxY - badgeSize.height - margin - CGFloat(row) * verticalStep
        let raw = CGPoint(x: x, y: y)
        return clamp(raw, badgeSize: badgeSize, to: visibleFrame, margin: margin)
    }

    public static func clampedOrigin(
        _ origin: CGPoint,
        badgeSize: CGSize,
        within visibleFrames: [CGRect],
        margin: CGFloat = 8
    ) -> CGPoint {
        guard !visibleFrames.isEmpty else {
            return origin
        }

        let center = CGPoint(
            x: origin.x + badgeSize.width / 2,
            y: origin.y + badgeSize.height / 2
        )

        if let containing = visibleFrames.first(where: { $0.contains(center) }) {
            return clamp(origin, badgeSize: badgeSize, to: containing, margin: margin)
        }

        let nearest = visibleFrames.min { a, b in
            squaredDistance(from: center, to: a) < squaredDistance(from: center, to: b)
        } ?? visibleFrames[0]

        return clamp(origin, badgeSize: badgeSize, to: nearest, margin: margin)
    }

    public static func snappedOrigin(
        _ origin: CGPoint,
        badgeSize: CGSize,
        in visibleFrame: CGRect,
        threshold: CGFloat = 14,
        margin: CGFloat = 12
    ) -> CGPoint {
        var x = origin.x
        var y = origin.y

        let leftEdge = visibleFrame.minX + margin
        let rightEdge = visibleFrame.maxX - badgeSize.width - margin
        let bottomEdge = visibleFrame.minY + margin
        let topEdge = visibleFrame.maxY - badgeSize.height - margin

        if abs(x - leftEdge) <= threshold {
            x = leftEdge
        } else if abs(x - rightEdge) <= threshold {
            x = rightEdge
        }

        if abs(y - bottomEdge) <= threshold {
            y = bottomEdge
        } else if abs(y - topEdge) <= threshold {
            y = topEdge
        }

        return CGPoint(x: x, y: y)
    }

    private static func clamp(
        _ origin: CGPoint,
        badgeSize: CGSize,
        to frame: CGRect,
        margin: CGFloat
    ) -> CGPoint {
        let minX = frame.minX + margin
        let maxX = max(frame.maxX - badgeSize.width - margin, minX)
        let minY = frame.minY + margin
        let maxY = max(frame.maxY - badgeSize.height - margin, minY)

        return CGPoint(
            x: min(max(origin.x, minX), maxX),
            y: min(max(origin.y, minY), maxY)
        )
    }

    private static func squaredDistance(from point: CGPoint, to rect: CGRect) -> CGFloat {
        let clampedX = min(max(point.x, rect.minX), rect.maxX)
        let clampedY = min(max(point.y, rect.minY), rect.maxY)
        let dx = point.x - clampedX
        let dy = point.y - clampedY
        return dx * dx + dy * dy
    }
}
