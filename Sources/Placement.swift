import CoreGraphics

// Where the window sits, folded into a pill and unfolded into the panel.
enum Placement {
    static let pillHeight: CGFloat = 38
    static let open = CGSize(width: 352, height: 354)

    static func clamp(_ frame: CGRect, to screen: CGRect) -> CGRect {
        var frame = frame
        frame.origin.x = max(screen.minX, min(screen.maxX - frame.width, frame.minX))
        frame.origin.y = max(screen.minY, min(screen.maxY - frame.height, frame.minY))
        return frame
    }

    static func pill(_ old: CGRect, width: CGFloat, in screen: CGRect) -> CGRect {
        clamp(CGRect(x: old.midX - width / 2, y: old.maxY - pillHeight, width: width, height: pillHeight), to: screen)
    }

    // Unfold down from the pill's top edge, or up from its bottom edge when there is no room below.
    static func panel(from pill: CGRect, in screen: CGRect) -> CGRect {
        let below = pill.maxY - open.height
        let y = below < screen.minY ? pill.minY : below
        return clamp(CGRect(x: pill.midX - open.width / 2, y: y, width: open.width, height: open.height), to: screen)
    }
}
