import CoreGraphics
import SwiftUI

/// Frame-by-frame measured geometry (adapted proportionally for any iPhone display).
/// Baseline reference: 390x844pt (@3x 1170x2532) Grok Bot / ChatGPT iOS 26 recording.
enum AttachmentMetrics {
    // Composer
    static let composerHorizontalInset: CGFloat = 16
    static let composerMinHeight: CGFloat = 52
    static let plusDiameter: CGFloat = 34
    static let composerPaddingLeading: CGFloat = 10
    static let composerThumbSize: CGFloat = 72
    static let composerThumbSpacing: CGFloat = 8
    static let composerThumbRadius: CGFloat = 16

    // Popover Menu (3 rows measured at 52pt center-to-center, 34pt circular badges)
    static let menuWidth: CGFloat = 256
    static let menuRowHeight: CGFloat = 52
    static let menuVerticalPadding: CGFloat = 14
    static let menuHeight: CGFloat = menuRowHeight * 3 + menuVerticalPadding * 2 // 184pt
    static let menuCornerRadius: CGFloat = 34
    static let menuIconDiameter: CGFloat = 34

    // Floating Photo / Camera Sheet (measured 10.7pt inset on left, right, bottom; 1:1 3-col grid)
    static let sheetEdgeInset: CGFloat = 10
    static let sheetCornerRadius: CGFloat = 45
    static let gridColumns: Int = 3
    static let gridSpacing: CGFloat = 1.5

    // Springs tuned to match the ~380ms snappy iOS 26 Liquid Glass morph
    static let morphOpenSpring = Animation.spring(duration: 0.40, bounce: 0.20)
    static let morphSwitchSpring = Animation.spring(duration: 0.42, bounce: 0.16)
    static let morphCloseSpring = Animation.spring(duration: 0.34, bounce: 0.0)
    static let flightSpring = Animation.spring(duration: 0.44, bounce: 0.14)

    struct PanelGeometry: Equatable {
        let frame: CGRect
        let cornerRadius: CGFloat
    }

    static func sheetSize(for stageSize: CGSize) -> CGSize {
        let width = min(stageSize.width - sheetEdgeInset * 2, 430)
        let height = min(max(stageSize.height * 0.575, 440), 530)
        return CGSize(width: width, height: height)
    }

    static func geometry(
        for state: AttachmentPanelState,
        stageSize: CGSize,
        bottomSafeArea: CGFloat,
        plusButtonRect: CGRect
    ) -> PanelGeometry {
        let fallbackPlus = CGRect(
            x: composerHorizontalInset + composerPaddingLeading,
            y: stageSize.height - 86,
            width: plusDiameter,
            height: plusDiameter
        )
        let anchor = plusButtonRect.width > 1 ? plusButtonRect : fallbackPlus

        switch state {
        case .closed:
            return PanelGeometry(
                frame: anchor,
                cornerRadius: anchor.width / 2
            )

        case .menu:
            // Anchored bottom-left directly over the composer's '+' well (matching frame_012)
            let x = max(composerHorizontalInset, anchor.minX - 10)
            let bottomY = anchor.maxY + 10
            let y = max(90, bottomY - menuHeight)
            return PanelGeometry(
                frame: CGRect(x: x, y: y, width: menuWidth, height: menuHeight),
                cornerRadius: menuCornerRadius
            )

        case .photos, .camera:
            // Concentric floating card inset 10pt from physical left, right, and bottom display bezel (matching frame_033)
            let size = sheetSize(for: stageSize)
            let x = (stageSize.width - size.width) / 2
            let physicalBottom = stageSize.height + bottomSafeArea
            let y = physicalBottom - sheetEdgeInset - size.height
            return PanelGeometry(
                frame: CGRect(x: x, y: y, width: size.width, height: size.height),
                cornerRadius: sheetCornerRadius
            )
        }
    }
}
