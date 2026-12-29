import AppKit

/// The menu bar icon: an empty cup, or a full one with the moon in it.
enum CupImage {
    static func make(active: Bool) -> NSImage {
        let image = NSImage(size: NSSize(width: 20, height: 18), flipped: false) { _ in
            guard let context = NSGraphicsContext.current?.cgContext else { return false }
            let body = CGMutablePath()
            body.move(to: CGPoint(x: 2.25, y: 14.25))
            body.addLine(to: CGPoint(x: 14.25, y: 14.25))
            body.addLine(to: CGPoint(x: 14.25, y: 7.5))
            body.addArc(tangent1End: CGPoint(x: 14.25, y: 2.75), tangent2End: CGPoint(x: 9.5, y: 2.75), radius: 4.75)
            body.addLine(to: CGPoint(x: 7, y: 2.75))
            body.addArc(tangent1End: CGPoint(x: 2.25, y: 2.75), tangent2End: CGPoint(x: 2.25, y: 7.5), radius: 4.75)
            body.closeSubpath()

            let handle = CGMutablePath()
            handle.move(to: CGPoint(x: 14.25, y: 12.25))
            handle.addLine(to: CGPoint(x: 15.5, y: 12.25))
            handle.addArc(center: CGPoint(x: 15.5, y: 9.75), radius: 2.5, startAngle: .pi / 2, endAngle: -.pi / 2, clockwise: true)
            handle.addLine(to: CGPoint(x: 14, y: 7.25))

            context.setLineWidth(1.5)
            context.setLineJoin(.round)
            context.setLineCap(.round)
            context.addPath(handle)
            context.addPath(body)
            context.strokePath()
            guard active else { return true }

            context.addPath(body)
            context.fillPath()
            let disc = CGPath(ellipseIn: CGRect(x: 4.2, y: 4.6, width: 8, height: 8), transform: nil)
            let bite = CGPath(ellipseIn: CGRect(x: 6.9, y: 6.6, width: 6.8, height: 6.8), transform: nil)
            context.setBlendMode(.clear)
            context.addPath(disc.subtracting(bite))
            context.fillPath()
            return true
        }
        image.isTemplate = true
        image.accessibilityDescription = active ? "Dark Roast, keeping this Mac awake" : "Dark Roast, off"
        return image
    }
}
