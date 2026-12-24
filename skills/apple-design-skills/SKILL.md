---
name: apple-design-skills
description: Build native iOS 26 Liquid Glass morphing interfaces in SwiftUI, including continuous button-to-menu-to-sheet attachment pickers, concentric floating cards, shared-element photo flights, and frame-accurate Apple interaction recreations. Use when implementing iOS 26 Liquid Glass UI, morphing popovers or pickers, SwiftUI spring choreography, or reverse-engineering Apple/iOS screen recordings.
---

# Apple Design Skills (iOS 26 Liquid Glass)

Build native iOS 26 SwiftUI interfaces that match Apple-grade motion, concentric geometry, and Liquid Glass material behavior without breaking backdrop refraction or layout during transitions.

## Workflow

```
Task Progress:
- [ ] Step 1: Measure reference geometry, colors, and timings (if working from a recording)
- [ ] Step 2: Anchor one continuous morphing glass surface in a shared coordinate space
- [ ] Step 3: Render state views at natural size with corner-anchored transform scaling
- [ ] Step 4: Wire morphing floating controls and shared-element transitions
- [ ] Step 5: Verify Swift 6 build on iOS 26+ simulator and capture a 30fps demo
```

## 1. Measure Before Coding

When recreating an iOS interaction from a screen recording, measure pixels and frames instead of eyeballing:

1. Extract keyframes with `ffmpeg` (`fps=10` or `fps=30`) to inspect start, mid-morph, settle, and dismiss frames.
2. Measure exact bounding boxes, bezel insets, corner radii, row pitch, and sRGB icon/badge colors from keyframes.
3. Derive spring duration and bounce from the settle frame count (typical iOS 26 Liquid Glass morphs settle in `340-440 ms`).

For the full measured geometry, colors, and spring table from the ChatGPT / Grok Bot attachment picker, see [references/liquid-glass-morphing.md](references/liquid-glass-morphing.md).

## 2. iOS 26 Liquid Glass Rules

Violating these rules breaks refraction or causes mid-morph jitter on iOS 26:

1. **Never animate `.opacity` on `.glassEffect(_:in:)`**: Fading opacity on a glass view corrupts backdrop refraction. Transition the glass style between `.regular` and `.identity` instead.
2. **Never apply `.clipped()` directly to the glass layer**: Clipping cuts off the glass specular rim and backdrop halo. Keep `.glassEffect` unclipped on the background shape, and clip inner content in a sibling overlay layer with `.clipShape(shape)`.
3. **Use one continuous surface across states**: Do not dismiss a popover and present a modal `.sheet`. Drive `closed` (trigger circle) -> `menu` (popover) -> `sheet` (floating photo grid / inline camera) from a single `RoundedRectangle(cornerRadius:style: .continuous)` whose frame and corner radius animate together.
4. **Preserve natural size with transform scaling**: Render each inner view (menu rows, 3-column grid, camera viewfinder) at its natural target size, then scale by `currentWidth / naturalWidth` anchored to the morph origin (`.bottomLeading`). This prevents text from re-wrapping and grid cells from reflowing mid-spring.
5. **Morph floating controls inside `GlassEffectContainer`**: Wrap dynamic bottom controls (such as `<` back and `All Photos` / `Add N Photos`) in a `GlassEffectContainer` with matching `.glassEffectID(_:in:)` namespaces so pills reshape continuously as selection state changes.

## 3. Geometry & Concentricity

- Capture the trigger button rect in a shared `.coordinateSpace(name: "stage")` using a `PreferenceKey`.
- Anchor the popover menu directly over the trigger well (`x = max(composerInset, anchor.minX - 10)`, `bottomY = anchor.maxY + 10`).
- Inset floating bottom sheets `10 pt` from the physical left, right, and bottom display bezels (`physicalBottom = stageSize.height + bottomSafeArea`) with a `45 pt` continuous corner radius so corners run concentric with modern iPhone display bezels.

## 4. Shared-Element Flight & System Pickers

- **Photo flight**: Report photo grid cell rects and composer attachment slot rects into the `"stage"` coordinate space via preference keys. On confirm, snapshot the picked items into a transient overlay layer and animate them from source cell rect to composer slot rect (`.spring(duration: 0.44, bounce: 0.14)`) while collapsing the glass sheet back into the `+` trigger.
- **Avoid SwiftUI presentation collisions**: Attach `.photosPicker`, `.sheet`, and `.fullScreenCover` to distinct view nodes—never stack multiple presentation modifiers on the same view.
- **Front camera mirroring**: Flip horizontally only with `.scaleEffect(x: isFrontCamera ? -1.06 : 1.06, y: 1.06)`. Scalar negative scale inverts the image upside down.
- **Swift 6 concurrency & iOS 26 APIs**:
  - Use `@Environment(\.displayScale)` instead of deprecated `UIScreen.main`.
  - Mark UIKit delegate callbacks (`UIImagePickerControllerDelegate`, `UIDocumentPickerDelegate`) `nonisolated` and bridge back with `MainActor.assumeIsolated`.
  - Mark inactive state views `.accessibilityHidden(state != .target)` and give duplicate controls unique `.accessibilityIdentifier` values so UI automation hits the active layer cleanly.

## 5. Verification

1. Typecheck standalone files with Swift 6 strict concurrency:
   ```bash
   SDK=$(xcrun --sdk iphonesimulator --show-sdk-path)
   xcrun swiftc -typecheck -sdk "$SDK" -target arm64-apple-ios26.0-simulator -swift-version 6 MorphingAttachmentPicker.swift
   ```
2. Build and launch in an iOS 26+ simulator with `xcodebuild` + `xcrun simctl`.
3. Record a 30fps demo directly from the simulator framebuffer with `axe record-video --udid <UDID> --fps 30` and visually inspect keyframes from the resulting MP4 before shipping.

## Additional Resources

- Measured geometry, sRGB palette, spring presets, and copy-paste SwiftUI glass patterns: [references/liquid-glass-morphing.md](references/liquid-glass-morphing.md)
