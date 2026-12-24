import SwiftUI
import UIKit

/// Generates crisp, realistic iPhone camera-roll thumbnails (photos, video frames, and UI screenshots)
/// so the demo looks authentically like a live iOS photo library without requiring simulator photo seeding.
@MainActor
final class MediaAssetStore: ObservableObject {
    static let shared = MediaAssetStore()

    let items: [MediaItem] = [
        MediaItem(id: "m01", title: "Night Street", duration: "0:19", loadBatch: 0, sceneKind: .nightStreetTraffic),
        MediaItem(id: "m02", title: "Product Post", duration: nil, loadBatch: 1, sceneKind: .tweetCardMockup),
        MediaItem(id: "m03", title: "Drone Highway", duration: "0:11", loadBatch: 2, sceneKind: .aerialHighway),
        MediaItem(id: "m04", title: "Launch Notes", duration: nil, loadBatch: 1, sceneKind: .notesDocScreenshot),
        MediaItem(id: "m05", title: "Search UI", duration: nil, loadBatch: 0, sceneKind: .minimalIconsUI),
        MediaItem(id: "m06", title: "Coastline", duration: "0:21", loadBatch: 2, sceneKind: .goldenCoastline),
        MediaItem(id: "m07", title: "Game Score", duration: nil, loadBatch: 0, sceneKind: .pianoGameCard),
        MediaItem(id: "m08", title: "Alpine Ridge", duration: "0:52", loadBatch: 1, sceneKind: .alpineSunset),
        MediaItem(id: "m09", title: "Rainy Neon", duration: "0:11", loadBatch: 2, sceneKind: .rainyNeonWindow),
        MediaItem(id: "m10", title: "Studio Coffee", duration: "0:07", loadBatch: 1, sceneKind: .studioLatte),
        MediaItem(id: "m11", title: "Greenhouse", duration: "0:07", loadBatch: 2, sceneKind: .botanicalGlasshouse),
        MediaItem(id: "m12", title: "Desk Setup", duration: nil, loadBatch: 0, sceneKind: .retroProductDesk),
        MediaItem(id: "m13", title: "Twilight City", duration: nil, loadBatch: 1, sceneKind: .twilightCityscape),
        MediaItem(id: "m14", title: "Desert Dunes", duration: "0:14", loadBatch: 2, sceneKind: .desertDunes),
        MediaItem(id: "m15", title: "Ocean Macro", duration: nil, loadBatch: 1, sceneKind: .oceanWaveMacro),
    ]

    private var cache: [String: UIImage] = [:]

    func image(for item: MediaItem) -> UIImage {
        if let cached = cache[item.id] { return cached }
        let rendered = Self.renderScene(item.sceneKind, size: CGSize(width: 360, height: 360))
        cache[item.id] = rendered
        return rendered
    }

    func renderCameraSnapshot() -> UIImage {
        Self.renderScene(.twilightCityscape, size: CGSize(width: 480, height: 480))
    }

    private static func renderScene(_ kind: SampleSceneKind, size: CGSize) -> UIImage {
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        let renderer = UIGraphicsImageRenderer(size: size, format: format)

        return renderer.image { ctx in
            let cg = ctx.cgContext
            let rect = CGRect(origin: .zero, size: size)

            switch kind {
            case .nightStreetTraffic:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.08, green: 0.07, blue: 0.09, alpha: 1),
                    UIColor(red: 0.16, green: 0.12, blue: 0.11, alpha: 1),
                    UIColor(red: 0.07, green: 0.06, blue: 0.06, alpha: 1),
                ])
                // Dashboard silhouette at bottom
                UIColor(red: 0.04, green: 0.04, blue: 0.05, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: size.height * 0.72, width: size.width, height: size.height * 0.28))
                // Road reflection stripe
                drawGradient(cg, CGRect(x: 0, y: size.height * 0.56, width: size.width, height: size.height * 0.18), colors: [
                    UIColor(red: 0.32, green: 0.23, blue: 0.18, alpha: 0.7),
                    UIColor(red: 0.14, green: 0.10, blue: 0.09, alpha: 0.9),
                ])
                // Warm amber streetlights + red taillights bokeh
                drawBokeh(cg, center: CGPoint(x: 115, y: 145), radius: 34, color: UIColor(red: 1.0, green: 0.22, blue: 0.14, alpha: 0.95))
                drawBokeh(cg, center: CGPoint(x: 158, y: 142), radius: 30, color: UIColor(red: 1.0, green: 0.28, blue: 0.16, alpha: 0.9))
                drawBokeh(cg, center: CGPoint(x: 268, y: 138), radius: 18, color: UIColor(red: 0.45, green: 0.75, blue: 1.0, alpha: 0.85))
                drawBokeh(cg, center: CGPoint(x: 70, y: 86), radius: 22, color: UIColor(red: 1.0, green: 0.82, blue: 0.45, alpha: 0.75))
                drawBokeh(cg, center: CGPoint(x: 210, y: 92), radius: 16, color: UIColor(red: 1.0, green: 0.75, blue: 0.4, alpha: 0.6))

            case .tweetCardMockup:
                UIColor(white: 0.98, alpha: 1).setFill()
                cg.fill(rect)
                // Header avatar & lines
                UIColor(white: 0.15, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 22, y: 42, width: 34, height: 34))
                drawText("Grok Bot", at: CGPoint(x: 68, y: 42), size: 17, weight: .bold, color: .black)
                drawText("Liquid Glass picker demo", at: CGPoint(x: 68, y: 64), size: 13, weight: .regular, color: .darkGray)
                // Coral rounded showcase card
                let card = UIBezierPath(roundedRect: CGRect(x: 56, y: 106, width: 228, height: 226), cornerRadius: 28)
                UIColor(red: 1.0, green: 0.65, blue: 0.69, alpha: 1).setFill()
                card.fill()
                // Cute mascot circle
                UIColor(red: 0.95, green: 0.18, blue: 0.22, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 128, y: 158, width: 84, height: 74))
                UIColor.white.setFill()
                cg.fill(CGRect(x: 162, y: 184, width: 7, height: 18))
                cg.fill(CGRect(x: 178, y: 184, width: 7, height: 18))
                // Bottom pill
                let pill = UIBezierPath(roundedRect: CGRect(x: 84, y: 266, width: 172, height: 42), cornerRadius: 16)
                UIColor.white.withAlphaComponent(0.75).setFill()
                pill.fill()
                drawText("Morphing Glass UI", at: CGPoint(x: 102, y: 278), size: 14, weight: .semibold, color: .black)
                // Side teal card peek
                let peek = UIBezierPath(roundedRect: CGRect(x: 300, y: 106, width: 70, height: 226), cornerRadius: 28)
                UIColor(red: 0.68, green: 0.89, blue: 0.84, alpha: 1).setFill()
                peek.fill()

            case .aerialHighway:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.22, green: 0.21, blue: 0.18, alpha: 1),
                    UIColor(red: 0.35, green: 0.28, blue: 0.21, alpha: 1),
                    UIColor(red: 0.16, green: 0.14, blue: 0.12, alpha: 1),
                ])
                // Diagonal highway ribbon
                cg.saveGState()
                cg.translateBy(x: 180, y: 180)
                cg.rotate(by: -0.45)
                UIColor(white: 0.24, alpha: 1).setFill()
                cg.fill(CGRect(x: -44, y: -260, width: 88, height: 520))
                UIColor(red: 0.96, green: 0.78, blue: 0.28, alpha: 0.85).setFill()
                cg.fill(CGRect(x: -3, y: -260, width: 6, height: 520))
                UIColor(white: 0.9, alpha: 0.7).setFill()
                cg.fill(CGRect(x: -38, y: -260, width: 3, height: 520))
                cg.fill(CGRect(x: 35, y: -260, width: 3, height: 520))
                cg.restoreGState()
                // Trees texture circles
                for i in 0..<24 {
                    let tx = CGFloat((i * 53) % 340)
                    let ty = CGFloat((i * 79) % 340)
                    if abs(tx - ty) > 65 {
                        UIColor(red: 0.14, green: 0.19, blue: 0.13, alpha: 0.7).setFill()
                        cg.fillEllipse(in: CGRect(x: tx, y: ty, width: 28, height: 28))
                    }
                }

            case .notesDocScreenshot:
                UIColor.white.setFill()
                cg.fill(rect)
                drawText("Release Checklist", at: CGPoint(x: 26, y: 36), size: 22, weight: .bold, color: .black)
                let lines = [
                    "• Single continuous Liquid Glass surface",
                    "• 34pt circle → 266pt menu → 10pt inset grid",
                    "• Keep keyboard focused while menu opens",
                    "• Shared-element flight into composer strip",
                    "• Real PhotosPicker via All Photos pill"
                ]
                for (idx, line) in lines.enumerated() {
                    drawText(line, at: CGPoint(x: 26, y: 84 + CGFloat(idx) * 34), size: 13.5, weight: .regular, color: UIColor(white: 0.22, alpha: 1))
                }
                UIColor(white: 0.92, alpha: 1).setFill()
                cg.fill(CGRect(x: 26, y: 274, width: 308, height: 52))
                drawText("iOS 26 · SwiftUI · GlassEffectContainer", at: CGPoint(x: 42, y: 292), size: 13, weight: .semibold, color: .systemBlue)

            case .minimalIconsUI:
                UIColor(white: 0.95, alpha: 1).setFill()
                cg.fill(rect)
                UIColor(white: 0.87, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 86, width: size.width, height: 184))
                UIColor(white: 0.76, alpha: 1).setFill()
                cg.fill(CGRect(x: 0, y: 86, width: size.width, height: 2))
                cg.fill(CGRect(x: 0, y: 270, width: size.width, height: 2))
                // Magnifying glass + bell icons
                UIColor(white: 0.18, alpha: 1).setStroke()
                let circle = UIBezierPath(ovalIn: CGRect(x: 48, y: 146, width: 48, height: 48))
                circle.lineWidth = 7
                circle.stroke()
                let handle = UIBezierPath()
                handle.move(to: CGPoint(x: 88, y: 188))
                handle.addLine(to: CGPoint(x: 112, y: 212))
                handle.lineWidth = 8
                handle.lineCapStyle = .round
                handle.stroke()
                // Bell silhouette
                UIColor(white: 0.1, alpha: 1).setFill()
                let bell = UIBezierPath(roundedRect: CGRect(x: 256, y: 142, width: 52, height: 56), cornerRadius: 24)
                bell.fill()
                cg.fill(CGRect(x: 246, y: 184, width: 72, height: 14))
                cg.fillEllipse(in: CGRect(x: 274, y: 200, width: 16, height: 12))

            case .goldenCoastline:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.99, green: 0.74, blue: 0.44, alpha: 1),
                    UIColor(red: 0.94, green: 0.50, blue: 0.36, alpha: 1),
                    UIColor(red: 0.18, green: 0.30, blue: 0.46, alpha: 1),
                ])
                drawBokeh(cg, center: CGPoint(x: 240, y: 118), radius: 54, color: UIColor(red: 1, green: 0.95, blue: 0.76, alpha: 0.92))
                // Ocean horizon
                drawGradient(cg, CGRect(x: 0, y: 205, width: size.width, height: 155), colors: [
                    UIColor(red: 0.14, green: 0.28, blue: 0.44, alpha: 1),
                    UIColor(red: 0.08, green: 0.17, blue: 0.28, alpha: 1),
                ])
                // Sun reflection shimmer
                for r in 0..<8 {
                    let w = CGFloat(90 - r * 8)
                    UIColor(red: 1, green: 0.82, blue: 0.55, alpha: 0.55 - CGFloat(r) * 0.05).setFill()
                    cg.fill(CGRect(x: 240 - w / 2, y: 214 + CGFloat(r) * 16, width: w, height: 5))
                }

            case .pianoGameCard:
                UIColor(white: 0.96, alpha: 1).setFill()
                cg.fill(rect)
                let box = UIBezierPath(roundedRect: CGRect(x: 34, y: 42, width: 292, height: 224), cornerRadius: 22)
                UIColor(red: 0.09, green: 0.11, blue: 0.18, alpha: 1).setFill()
                box.fill()
                // Piano key columns
                for col in 0..<4 {
                    let x = 52 + CGFloat(col) * 66
                    let colColor = col == 3 ? UIColor.systemBlue.withAlphaComponent(0.7) : UIColor.white.withAlphaComponent(0.15)
                    colColor.setFill()
                    cg.fill(CGRect(x: x, y: 58, width: 56, height: 190))
                }
                // Blue score pill
                let badge = UIBezierPath(roundedRect: CGRect(x: 78, y: 176, width: 204, height: 64), cornerRadius: 32)
                UIColor(red: 0.14, green: 0.48, blue: 0.92, alpha: 0.95).setFill()
                badge.fill()
                drawText("Beat 49,200", at: CGPoint(x: 112, y: 196), size: 22, weight: .bold, color: .white)
                drawText("Your turn to tap!", at: CGPoint(x: 52, y: 286), size: 15, weight: .semibold, color: .darkGray)

            case .alpineSunset:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.25, green: 0.20, blue: 0.42, alpha: 1),
                    UIColor(red: 0.85, green: 0.42, blue: 0.48, alpha: 1),
                    UIColor(red: 0.98, green: 0.72, blue: 0.48, alpha: 1),
                ])
                // Layered mountain ridges
                drawMountain(cg, size: size, peaks: [(0, 240), (95, 148), (190, 210), (285, 128), (360, 215)], color: UIColor(red: 0.24, green: 0.18, blue: 0.34, alpha: 0.92))
                drawMountain(cg, size: size, peaks: [(0, 290), (130, 200), (245, 250), (360, 195)], color: UIColor(red: 0.11, green: 0.09, blue: 0.18, alpha: 1))

            case .rainyNeonWindow:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.05, green: 0.08, blue: 0.16, alpha: 1),
                    UIColor(red: 0.12, green: 0.07, blue: 0.20, alpha: 1),
                    UIColor(red: 0.04, green: 0.06, blue: 0.11, alpha: 1),
                ])
                drawBokeh(cg, center: CGPoint(x: 92, y: 120), radius: 52, color: UIColor(red: 0.98, green: 0.22, blue: 0.56, alpha: 0.72))
                drawBokeh(cg, center: CGPoint(x: 248, y: 165), radius: 60, color: UIColor(red: 0.14, green: 0.78, blue: 0.96, alpha: 0.72))
                drawBokeh(cg, center: CGPoint(x: 165, y: 245), radius: 44, color: UIColor(red: 0.99, green: 0.72, blue: 0.18, alpha: 0.65))
                // Raindrop specular dots
                for i in 0..<28 {
                    let rx = CGFloat((i * 47 + 19) % 340)
                    let ry = CGFloat((i * 83 + 11) % 340)
                    let rad = CGFloat(3 + (i % 4) * 2)
                    UIColor.white.withAlphaComponent(0.32).setFill()
                    cg.fillEllipse(in: CGRect(x: rx, y: ry, width: rad, height: rad * 1.4))
                }

            case .studioLatte:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.87, green: 0.82, blue: 0.76, alpha: 1),
                    UIColor(red: 0.76, green: 0.69, blue: 0.62, alpha: 1),
                ])
                // Saucer shadow + cup
                UIColor.black.withAlphaComponent(0.14).setFill()
                cg.fillEllipse(in: CGRect(x: 78, y: 84, width: 220, height: 220))
                UIColor(white: 0.97, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 68, y: 70, width: 220, height: 220))
                UIColor(red: 0.54, green: 0.36, blue: 0.23, alpha: 1).setFill()
                cg.fillEllipse(in: CGRect(x: 92, y: 94, width: 172, height: 172))
                // Latte art heart
                UIColor(red: 0.96, green: 0.91, blue: 0.85, alpha: 0.92).setFill()
                cg.fillEllipse(in: CGRect(x: 138, y: 138, width: 44, height: 44))
                cg.fillEllipse(in: CGRect(x: 174, y: 138, width: 44, height: 44))
                let tip = UIBezierPath()
                tip.move(to: CGPoint(x: 141, y: 170))
                tip.addLine(to: CGPoint(x: 215, y: 170))
                tip.addLine(to: CGPoint(x: 178, y: 224))
                tip.close()
                tip.fill()

            case .botanicalGlasshouse:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.10, green: 0.25, blue: 0.16, alpha: 1),
                    UIColor(red: 0.16, green: 0.40, blue: 0.24, alpha: 1),
                    UIColor(red: 0.07, green: 0.16, blue: 0.10, alpha: 1),
                ])
                // Palm/monstera leaves
                for i in 0..<7 {
                    cg.saveGState()
                    cg.translateBy(x: 180, y: 260)
                    cg.rotate(by: CGFloat(i - 3) * 0.36)
                    let leaf = UIBezierPath(ovalIn: CGRect(x: -36, y: -210, width: 72, height: 190))
                    UIColor(red: 0.22 + CGFloat(i % 2) * 0.1, green: 0.54 + CGFloat(i % 3) * 0.08, blue: 0.29, alpha: 0.88).setFill()
                    leaf.fill()
                    cg.restoreGState()
                }
                drawBokeh(cg, center: CGPoint(x: 88, y: 74), radius: 58, color: UIColor(red: 0.96, green: 1.0, blue: 0.78, alpha: 0.35))

            case .retroProductDesk:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.72, green: 0.70, blue: 0.67, alpha: 1),
                    UIColor(red: 0.44, green: 0.42, blue: 0.39, alpha: 1),
                ])
                // Laptop screen behind
                UIColor(white: 0.94, alpha: 1).setFill()
                cg.fill(CGRect(x: 12, y: 18, width: 280, height: 170))
                UIColor(red: 0.15, green: 0.35, blue: 0.65, alpha: 1).setFill()
                cg.fill(CGRect(x: 12, y: 188, width: 280, height: 18))
                // Tall red/gold retro carton in foreground
                let box = UIBezierPath(roundedRect: CGRect(x: 146, y: 92, width: 112, height: 220), cornerRadius: 8)
                UIColor(red: 0.82, green: 0.17, blue: 0.18, alpha: 1).setFill()
                box.fill()
                UIColor(red: 0.98, green: 0.82, blue: 0.20, alpha: 1).setFill()
                cg.fill(CGRect(x: 162, y: 114, width: 80, height: 176))
                UIColor(red: 0.18, green: 0.26, blue: 0.48, alpha: 1).setFill()
                cg.fill(CGRect(x: 172, y: 132, width: 60, height: 140))

            case .twilightCityscape:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.08, green: 0.12, blue: 0.28, alpha: 1),
                    UIColor(red: 0.28, green: 0.24, blue: 0.46, alpha: 1),
                    UIColor(red: 0.92, green: 0.56, blue: 0.40, alpha: 1),
                ])
                // City skyline towers
                let heights: [CGFloat] = [130, 195, 160, 235, 145, 210, 175, 120]
                for (i, h) in heights.enumerated() {
                    let x = CGFloat(i) * 46
                    UIColor(red: 0.08, green: 0.09, blue: 0.16, alpha: 1).setFill()
                    cg.fill(CGRect(x: x, y: size.height - h, width: 42, height: h))
                    for row in 0..<Int(h / 18) {
                        for col in 0..<3 {
                            if (i + row + col) % 3 != 0 {
                                UIColor(red: 1.0, green: 0.88, blue: 0.55, alpha: 0.72).setFill()
                                cg.fill(CGRect(x: x + 6 + CGFloat(col) * 11, y: size.height - h + 10 + CGFloat(row) * 16, width: 6, height: 9))
                            }
                        }
                    }
                }

            case .desertDunes:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.98, green: 0.84, blue: 0.68, alpha: 1),
                    UIColor(red: 0.89, green: 0.56, blue: 0.34, alpha: 1),
                ])
                drawMountain(cg, size: size, peaks: [(0, 215), (125, 168), (245, 205), (360, 152)], color: UIColor(red: 0.78, green: 0.43, blue: 0.22, alpha: 1))
                drawMountain(cg, size: size, peaks: [(0, 285), (165, 224), (360, 270)], color: UIColor(red: 0.56, green: 0.28, blue: 0.14, alpha: 1))

            case .oceanWaveMacro:
                drawGradient(cg, rect, colors: [
                    UIColor(red: 0.05, green: 0.34, blue: 0.46, alpha: 1),
                    UIColor(red: 0.10, green: 0.58, blue: 0.68, alpha: 1),
                    UIColor(red: 0.03, green: 0.20, blue: 0.30, alpha: 1),
                ])
                for i in 0..<5 {
                    let y = CGFloat(90 + i * 52)
                    let wave = UIBezierPath()
                    wave.move(to: CGPoint(x: 0, y: y))
                    wave.addCurve(to: CGPoint(x: 360, y: y + 12), controlPoint1: CGPoint(x: 120, y: y - 34), controlPoint2: CGPoint(x: 240, y: y + 40))
                    UIColor.white.withAlphaComponent(0.32 - CGFloat(i) * 0.04).setStroke()
                    wave.lineWidth = 10
                    wave.stroke()
                }
            }
        }
    }

    private static func drawGradient(_ cg: CGContext, _ rect: CGRect, colors: [UIColor]) {
        let cfColors = colors.map(\.cgColor) as CFArray
        let space = CGColorSpaceCreateDeviceRGB()
        guard let grad = CGGradient(colorsSpace: space, colors: cfColors, locations: nil) else { return }
        cg.saveGState()
        cg.clip(to: rect)
        cg.drawLinearGradient(
            grad,
            start: CGPoint(x: rect.midX, y: rect.minY),
            end: CGPoint(x: rect.midX, y: rect.maxY),
            options: []
        )
        cg.restoreGState()
    }

    private static func drawBokeh(_ cg: CGContext, center: CGPoint, radius: CGFloat, color: UIColor) {
        let space = CGColorSpaceCreateDeviceRGB()
        let cfColors = [color.cgColor, color.withAlphaComponent(0).cgColor] as CFArray
        guard let grad = CGGradient(colorsSpace: space, colors: cfColors, locations: [0.15, 1.0]) else { return }
        cg.drawRadialGradient(
            grad,
            startCenter: center,
            startRadius: 0,
            endCenter: center,
            endRadius: radius,
            options: []
        )
    }

    private static func drawMountain(_ cg: CGContext, size: CGSize, peaks: [(CGFloat, CGFloat)], color: UIColor) {
        let path = UIBezierPath()
        path.move(to: CGPoint(x: 0, y: size.height))
        for p in peaks {
            path.addLine(to: CGPoint(x: p.0, y: p.1))
        }
        path.addLine(to: CGPoint(x: size.width, y: size.height))
        path.close()
        color.setFill()
        path.fill()
    }

    private static func drawText(_ text: String, at point: CGPoint, size: CGFloat, weight: UIFont.Weight, color: UIColor) {
        let attrs: [NSAttributedString.Key: Any] = [
            .font: UIFont.systemFont(ofSize: size, weight: weight),
            .foregroundColor: color,
        ]
        (text as NSString).draw(at: point, withAttributes: attrs)
    }
}
