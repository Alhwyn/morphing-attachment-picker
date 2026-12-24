# Liquid Glass Morphing Reference

Measured reference values and SwiftUI patterns from recreating the iOS 26 ChatGPT / Grok Bot morphing attachment picker (`390x844 pt` `@3x` baseline).

## Measured Geometry

| Element | Metric | Notes |
| --- | --- | --- |
| Composer horizontal inset | `16 pt` | Capsule height min `52 pt`, leading padding `10 pt` |
| `+` trigger circle | `34 x 34 pt` | Corner radius `17 pt` (full circle) |
| Composer attachment thumb | `72 x 72 pt` | `8 pt` spacing, `16 pt` continuous radius |
| Popover menu size | `256 x 184 pt` | `3` rows x `52 pt` + `14 pt` top/bottom padding |
| Popover corner radius | `34 pt` | `.continuous` |
| Menu badge icons | `34 pt` circles | Photos `#1EA043`, Camera `#8E8E93`, Files `#0271FF` |
| Floating sheet inset | `10 pt` | Left, right, and bottom from physical display edge |
| Floating sheet radius | `45 pt` | `.continuous`, concentric with iPhone display bezel |
| Photo grid | `3` columns | `1:1` square cells, `1.5 pt` spacing |

## Spring Timings

```swift
static let morphOpenSpring   = Animation.spring(duration: 0.40, bounce: 0.20) // closed -> menu
static let morphSwitchSpring = Animation.spring(duration: 0.42, bounce: 0.16) // menu <-> photos/camera
static let morphCloseSpring  = Animation.spring(duration: 0.34, bounce: 0.00) // open -> closed
static let flightSpring      = Animation.spring(duration: 0.44, bounce: 0.14) // photo cell -> composer slot
```

## Core SwiftUI Pattern: Unclipped Glass + Clipped Sibling Overlay

```swift
let shape = RoundedRectangle(cornerRadius: geom.cornerRadius, style: .continuous)
let isOpen = state != .closed

ZStack {
    // 1. Background glass layer: NEVER apply .opacity or .clipped() directly
    shape
        .fill(.clear)
        .glassEffect(isOpen ? .regular : .identity, in: shape)
}
.overlay {
    // 2. Sibling content layer: render at natural size, scale smoothly, clip to shape
    ZStack(alignment: .bottomLeading) {
        menuContent
            .frame(width: menuWidth, height: menuHeight)
            .scaleEffect(geom.frame.width / menuWidth, anchor: .bottomLeading)
            .opacity(state == .menu ? 1 : 0)
            .allowsHitTesting(state == .menu)
            .accessibilityHidden(state != .menu)

        sheetContent
            .frame(width: sheetSize.width, height: sheetSize.height)
            .scaleEffect(geom.frame.width / sheetSize.width, anchor: .bottomLeading)
            .opacity(state == .photos ? 1 : 0)
            .allowsHitTesting(state == .photos)
            .accessibilityHidden(state != .photos)
    }
    .frame(width: geom.frame.width, height: geom.frame.height, alignment: .bottomLeading)
    .clipShape(shape)
}
.frame(width: geom.frame.width, height: geom.frame.height)
.position(x: geom.frame.midX, y: geom.frame.midY)
```

## Morphing Floating Controls (`GlassEffectContainer`)

```swift
GlassEffectContainer(spacing: 12) {
    HStack {
        Button(action: onBack) {
            Image(systemName: "chevron.left")
                .font(.system(size: 18, weight: .semibold))
                .frame(width: 44, height: 44)
        }
        .glassEffect(.regular.interactive(), in: Circle())
        .glassEffectID("back-button", in: controlsNamespace)
        .accessibilityIdentifier("photos-back")

        Spacer()

        Button(action: onPrimaryAction) {
            Text(selectedCount == 0 ? "All Photos" : "Add \(selectedCount) Photo\(selectedCount == 1 ? "" : "s")")
                .font(.system(size: 16, weight: .semibold))
                .padding(.horizontal, 18)
                .frame(height: 44)
        }
        .glassEffect(
            selectedCount == 0 ? .regular.interactive() : .regular.tint(.blue).interactive(),
            in: Capsule()
        )
        .glassEffectID("primary-pill", in: controlsNamespace)
    }
}
```

## Swift 6 UIKit Delegate Bridge Pattern

```swift
final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
    let onCapture: @MainActor (UIImage?) -> Void

    nonisolated func imagePickerController(
        _ picker: UIImagePickerController,
        didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
    ) {
        let image = info[.originalImage] as? UIImage
        MainActor.assumeIsolated {
            onCapture(image)
            picker.dismiss(animated: true)
        }
    }
}
```

## Simulator Demo Capture (`axe`)

Use `axe` instead of `xcrun simctl io recordVideo` when driving UI automation alongside recording to avoid framebuffer `Resource busy` locks:

```bash
# Start 30fps recording in the background
axe record-video --udid "$UDID" --fps 30 --output demo.mp4 &
REC_PID=$!

# Drive interactions using unique accessibility labels/identifiers
axe tap --udid "$UDID" --label "Attach"
sleep 0.8
axe tap --udid "$UDID" --label "Photo or video"
sleep 0.8
axe tap --udid "$UDID" --id "photos-back"

# Stop cleanly with SIGINT so MP4 moov atom finalizes
kill -INT "$REC_PID"
wait "$REC_PID"
```
