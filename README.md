# Morphing Attachment Picker (iOS 26 Liquid Glass)

A native SwiftUI recreation of the iOS 26 Liquid Glass morphing attachment picker used by ChatGPT and Grok Bot.

Instead of dismissing a menu and modally presenting a sheet, a single continuous Liquid Glass surface morphs directly from the composer's `+` button into a 3-row menu, then expands into a floating 3-column photo grid or inline camera viewfinder — and flies selected photos back into the composer strip as the glass collapses into `+`.

![Morphing Attachment Picker preview](./assets/preview.png)

> Full 30fps simulator recording: [`demo.mp4`](./demo.mp4)

## What's Inside

- **`Package.swift` + `MorphingAttachmentPicker.swift`** — Installable Swift Package (`import MorphingAttachmentPicker`) and standalone zero-dependency single-file drop-in (PhotoKit inline grid, `PhotosPicker` handoff, `UIDocumentPickerViewController` file picker, and `UIImagePickerController` camera capture).
- **`skills/apple-design-skills/`** — Installable Agent Skill (`npx skills add Alhwyn/morphing-attachment-picker`) teaching coding agents how to build iOS 26 Liquid Glass morphing interfaces without breaking backdrop refraction or layout (also linked under `.cursor/skills/apple-design-skills` for automatic Cursor discovery).
- **`Sources/` + `MorphingAttachmentPicker.xcodeproj` + `project.yml`** — Full interactive demo app on a minimal pure-black canvas featuring the composer bar, morphing menu, photo grid with shared-element flight animation, inline camera viewfinder, and file picker.

## Requirements

- iOS 26.0+
- Xcode 26 / 27+
- Swift 6.2+ (Swift Package) / Swift 6

## Quick Start

### Option 1: Install the Agent Skill (`apple-design-skills`)

Install with the [Skills CLI](https://github.com/vercel-labs/skills) (works with Cursor, Claude Code, Codex, and other agents):

```bash
npx skills add Alhwyn/morphing-attachment-picker
```

Or target Cursor specifically (add `-g` for all projects):

```bash
npx skills add Alhwyn/morphing-attachment-picker -a cursor
```

Skill source: [`skills/apple-design-skills/SKILL.md`](./skills/apple-design-skills/SKILL.md) and [`skills/apple-design-skills/references/liquid-glass-morphing.md`](./skills/apple-design-skills/references/liquid-glass-morphing.md).

### Option 2: Swift Package Manager

Add the package in Xcode (**File -> Add Package Dependencies...**) or in your `Package.swift`:

```swift
dependencies: [
    .package(url: "https://github.com/Alhwyn/morphing-attachment-picker.git", branch: "main"),
]
```

Then import it and add `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` to your `Info.plist`:

```swift
import MorphingAttachmentPicker
import SwiftUI
```

### Option 3: Drop-In Single File

Copy [`MorphingAttachmentPicker.swift`](./MorphingAttachmentPicker.swift) directly into your iOS 26+ SwiftUI project and add `NSPhotoLibraryUsageDescription` and `NSCameraUsageDescription` to your `Info.plist`.

```swift
import MorphingAttachmentPicker // omit if copying the single file
import SwiftUI

struct ComposerExample: View {
    @State private var panelState: AttachmentPanelState = .closed
    @State private var plusFrame: CGRect = .zero
    @State private var attachments: [PickedAttachment] = []
    @State private var text = ""

    var body: some View {
        ZStack(alignment: .bottom) {
            Color.black.ignoresSafeArea()

            HStack(spacing: 10) {
                Button {
                    withAnimation(.spring(duration: 0.40, bounce: 0.20)) {
                        panelState = .menu
                    }
                } label: {
                    Image(systemName: "plus")
                        .frame(width: 34, height: 34)
                        .background(.quaternary, in: Circle())
                }
                .background(
                    GeometryReader { proxy in
                        Color.clear.preference(
                            key: AttachmentTriggerFrameKey.self,
                            value: proxy.frame(in: .named("stage"))
                        )
                    }
                )

                TextField("Ask anything", text: $text)
            }
            .padding(10)
            .glassEffect(.regular, in: Capsule())
            .padding(.horizontal, 16)

            MorphingAttachmentPicker(
                state: $panelState,
                triggerFrame: plusFrame
            ) { picked in
                attachments.append(contentsOf: picked)
            }
        }
        .coordinateSpace(name: "stage")
        .onPreferenceChange(AttachmentTriggerFrameKey.self) { plusFrame = $0 }
    }
}
```

### Option 4: Run the Demo App

Open `MorphingAttachmentPicker.xcodeproj` in Xcode and run on any iOS 26+ simulator or device.

If you modify `project.yml`, regenerate the project with [XcodeGen](https://github.com/yonaskolb/XcodeGen):

```bash
xcodegen generate
```

## How It Works (iOS 26 Liquid Glass Notes)

- **Single morphing container**: One `RoundedRectangle(cornerRadius:style: .continuous)` animates frame and corner radius across all states (`34pt circle` -> `256x184pt` menu -> `10pt`-inset floating sheet with `45pt` concentric corners).
- **No `.opacity` on `.glassEffect`**: Animating `.opacity` directly on a `.glassEffect(_:in:)` view breaks backdrop refraction on iOS 26; transition between `.regular` and `.identity` instead.
- **Unclipped glass, clipped content**: Keep `.glassEffect` unclipped on the background layer and clip inner content in a sibling overlay so the glass halo stays intact.
- **Natural-size transform scaling**: Render inner views (menu, grid, camera) at their natural size and scale by `currentWidth / naturalWidth` anchored to the bottom-left so text never re-wraps and grid cells never reflow mid-morph.
- **Morphing floating controls**: Bottom controls (`<` back button and `All Photos` / `Add N Photos` pill) live inside a `GlassEffectContainer` with `glassEffectID` so the pill morphs smoothly as selection count changes.
- **Shared-element photo flight**: Preference keys capture photo cell rects and composer thumbnail slot rects in a shared coordinate space, flying selected photos straight into the composer while the sheet collapses back into `+`.

## Measured Geometry & Springs

| Element | Value |
| --- | --- |
| `+` trigger circle | `34 x 34 pt` |
| Menu size | `256 x 184 pt` (`3` rows x `52 pt` + `14 pt` top/bottom padding, `34 pt` radius) |
| Menu icon badges | `34 pt` circles (`#1EA043` Photos, `#8E8E93` Camera, `#0271FF` Files) |
| Floating sheet | `10 pt` inset from left/right/bottom bezel, `45 pt` continuous corner radius |
| Photo grid | `3` columns, `1:1` square cells, `1.5 pt` spacing |
| Morph open spring | `.spring(duration: 0.40, bounce: 0.20)` |
| Menu -> sheet spring | `.spring(duration: 0.42, bounce: 0.16)` |
| Morph close spring | `.spring(duration: 0.34, bounce: 0.0)` |
| Photo flight spring | `.spring(duration: 0.44, bounce: 0.14)` |

## License

MIT — see [`LICENSE`](./LICENSE).
