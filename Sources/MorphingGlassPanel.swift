import SwiftUI

struct PhotoCellFramesKey: PreferenceKey {
    nonisolated(unsafe) static var defaultValue: [String: CGRect] = [:]
    static func reduce(value: inout [String: CGRect], nextValue: () -> [String: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct MorphingGlassPanel: View {
    let state: AttachmentPanelState
    let stageSize: CGSize
    let bottomSafeArea: CGFloat
    let plusButtonRect: CGRect
    let mediaItems: [MediaItem]
    let selectedPhotoIDs: [String]
    let hiddenPhotoIDs: Set<String>
    let revealedBatch: Int

    let onSelectMenuAction: (AttachmentMenuAction) -> Void
    let onTogglePhoto: (MediaItem) -> Void
    let onTapBackToMenu: () -> Void
    let onTapAllPhotos: () -> Void
    let onTapConfirmPhotos: () -> Void
    let onCaptureCameraPhoto: (UIImage) -> Void

    @Namespace private var controlsNamespace
    @State private var flashEnabled = false
    @State private var isFrontCamera = false
    @State private var shutterPulse = false

    private var geom: AttachmentMetrics.PanelGeometry {
        AttachmentMetrics.geometry(
            for: state,
            stageSize: stageSize,
            bottomSafeArea: bottomSafeArea,
            plusButtonRect: plusButtonRect
        )
    }

    private var naturalSheetSize: CGSize {
        AttachmentMetrics.sheetSize(for: stageSize)
    }

    private var isOpen: Bool { state != .closed }

    private var panelShape: RoundedRectangle {
        RoundedRectangle(cornerRadius: geom.cornerRadius, style: .continuous)
    }

    var body: some View {
        ZStack(alignment: .topLeading) {
            // 1. Unclipped Liquid Glass material layer (never apply .clipped() or animated .opacity() directly to glass!)
            Color.clear
                .frame(width: geom.frame.width, height: geom.frame.height)
                .glassEffect(isOpen ? .regular : .identity, in: panelShape)
                .shadow(
                    color: .black.opacity(isOpen ? 0.14 : 0),
                    radius: state == .menu ? 22 : 28,
                    x: 0,
                    y: state == .menu ? 10 : 12
                )

            // 2. Sibling clipped content layer — every inner view keeps its natural layout size
            //    and scales via transform so nothing wraps or re-lays out mid-morph.
            ZStack(alignment: .topLeading) {
                menuContent
                    .frame(
                        width: AttachmentMetrics.menuWidth,
                        height: AttachmentMetrics.menuHeight
                    )
                    .scaleEffect(
                        x: max(0.01, geom.frame.width / AttachmentMetrics.menuWidth),
                        y: max(0.01, geom.frame.height / AttachmentMetrics.menuHeight),
                        anchor: .topLeading
                    )
                    .opacity(state == .menu ? 1 : 0)
                    .allowsHitTesting(state == .menu)
                    .accessibilityHidden(state != .menu)

                photoGridContent
                    .frame(
                        width: naturalSheetSize.width,
                        height: naturalSheetSize.height
                    )
                    .scaleEffect(
                        x: max(0.01, geom.frame.width / naturalSheetSize.width),
                        y: max(0.01, geom.frame.height / naturalSheetSize.height),
                        anchor: .topLeading
                    )
                    .opacity(state == .photos ? 1 : 0)
                    .allowsHitTesting(state == .photos)
                    .accessibilityHidden(state != .photos)

                cameraContent
                    .frame(
                        width: naturalSheetSize.width,
                        height: naturalSheetSize.height
                    )
                    .scaleEffect(
                        x: max(0.01, geom.frame.width / naturalSheetSize.width),
                        y: max(0.01, geom.frame.height / naturalSheetSize.height),
                        anchor: .topLeading
                    )
                    .opacity(state == .camera ? 1 : 0)
                    .allowsHitTesting(state == .camera)
                    .accessibilityHidden(state != .camera)
            }
            .frame(width: geom.frame.width, height: geom.frame.height, alignment: .topLeading)
            .clipShape(panelShape)
        }
        .offset(x: geom.frame.minX, y: geom.frame.minY)
        .allowsHitTesting(isOpen)
    }

    // MARK: - 1. Four-Row Liquid Glass Popover Menu

    private var menuContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(AttachmentMenuAction.allCases) { action in
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    onSelectMenuAction(action)
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(action.badgeColor)
                                .frame(
                                    width: AttachmentMetrics.menuIconDiameter,
                                    height: AttachmentMetrics.menuIconDiameter
                                )
                            Image(systemName: action.systemImage)
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(.white)
                        }

                        Text(action.title)
                            .font(.system(size: 17, weight: .regular))
                            .foregroundStyle(.primary)

                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 18)
                    .frame(height: AttachmentMetrics.menuRowHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(MenuRowPressStyle())
                .accessibilityLabel(action.title)
            }
        }
        .padding(.vertical, AttachmentMetrics.menuVerticalPadding)
    }

    // MARK: - 2. Full-Bleed Floating 3-Column Photo Grid

    private var photoGridContent: some View {
        let cellSide = (naturalSheetSize.width - AttachmentMetrics.gridSpacing * CGFloat(AttachmentMetrics.gridColumns - 1)) / CGFloat(AttachmentMetrics.gridColumns)
        let columns = Array(
            repeating: GridItem(.fixed(cellSide), spacing: AttachmentMetrics.gridSpacing),
            count: AttachmentMetrics.gridColumns
        )

        return ZStack(alignment: .bottom) {
            Color(.systemBackground).opacity(0.92)

            ScrollView(.vertical, showsIndicators: false) {
                LazyVGrid(columns: columns, spacing: AttachmentMetrics.gridSpacing) {
                    ForEach(mediaItems) { item in
                        let selectionIndex = selectedPhotoIDs.firstIndex(of: item.id).map { $0 + 1 }
                        let isLoaded = item.loadBatch <= revealedBatch

                        PhotoGridCell(
                            item: item,
                            image: MediaAssetStore.shared.image(for: item),
                            side: cellSide,
                            isLoaded: isLoaded,
                            selectionOrder: selectionIndex,
                            isHiddenForFlight: hiddenPhotoIDs.contains(item.id),
                            onTap: { onTogglePhoto(item) }
                        )
                        .background(
                            GeometryReader { geo in
                                Color.clear.preference(
                                    key: PhotoCellFramesKey.self,
                                    value: [item.id: geo.frame(in: .named("stage"))]
                                )
                            }
                        )
                    }
                }
                .padding(.bottom, 84)
            }

            // Floating bottom Liquid Glass controls over the live scrolling grid
            GlassEffectContainer(spacing: 16) {
                HStack {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        onTapBackToMenu()
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID("back", in: controlsNamespace)
                    .accessibilityLabel("Back to attach menu")
                    .accessibilityIdentifier("photos-back")

                    Spacer()

                    if selectedPhotoIDs.isEmpty {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            onTapAllPhotos()
                        } label: {
                            Text("All Photos")
                                .font(.system(size: 16.5, weight: .medium))
                                .foregroundStyle(.primary)
                                .padding(.horizontal, 18)
                                .frame(height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.interactive(), in: .capsule)
                        .glassEffectID("actionPill", in: controlsNamespace)
                        .accessibilityLabel("All Photos")
                    } else {
                        let count = selectedPhotoIDs.count
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            onTapConfirmPhotos()
                        } label: {
                            Text(count == 1 ? "Add 1 Photo" : "Add \(count) Photos")
                                .font(.system(size: 16.5, weight: .semibold))
                                .foregroundStyle(.white)
                                .contentTransition(.numericText())
                                .padding(.horizontal, 20)
                                .frame(height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.regular.tint(.blue).interactive(), in: .capsule)
                        .glassEffectID("actionPill", in: controlsNamespace)
                        .accessibilityLabel(count == 1 ? "Add 1 Photo" : "Add \(count) Photos")
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            .animation(.spring(duration: 0.34, bounce: 0.2), value: selectedPhotoIDs.count)
        }
    }

    // MARK: - 3. Inline Morphing Camera Viewfinder

    private var cameraContent: some View {
        ZStack {
            // Simulated live viewfinder (uses real AVCaptureVideoPreviewLayer on physical devices)
            Image(uiImage: MediaAssetStore.shared.renderCameraSnapshot())
                .resizable()
                .scaledToFill()
                .scaleEffect(x: isFrontCamera ? -1.06 : 1.06, y: 1.06, anchor: .center)
                .frame(width: naturalSheetSize.width, height: naturalSheetSize.height)
                .clipped()
                .overlay(Color.black.opacity(shutterPulse ? 0.45 : 0.08))

            // Subtle rule-of-thirds camera grid
            GeometryReader { geo in
                Path { path in
                    let w = geo.size.width
                    let h = geo.size.height
                    for i in 1...2 {
                        let x = w * CGFloat(i) / 3
                        let y = h * CGFloat(i) / 3
                        path.move(to: CGPoint(x: x, y: 0))
                        path.addLine(to: CGPoint(x: x, y: h))
                        path.move(to: CGPoint(x: 0, y: y))
                        path.addLine(to: CGPoint(x: w, y: y))
                    }
                }
                .stroke(.white.opacity(0.18), lineWidth: 0.5)
            }

            // Center focus reticle
            RoundedRectangle(cornerRadius: 4)
                .stroke(.yellow.opacity(0.85), lineWidth: 1.2)
                .frame(width: 66, height: 66)

            // Top lens badge + bottom Liquid Glass camera bar
            VStack {
                HStack {
                    Text(isFrontCamera ? "FRONT · 1×" : "WIDE · 1×")
                        .font(.system(size: 11.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 6)
                        .glassEffect(.clear, in: .capsule)
                    Spacer()
                    Button {
                        withAnimation(.spring(duration: 0.28)) { flashEnabled.toggle() }
                    } label: {
                        Image(systemName: flashEnabled ? "bolt.fill" : "bolt.slash.fill")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(flashEnabled ? .yellow : .white)
                            .frame(width: 38, height: 38)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.clear.interactive(), in: .circle)
                    .accessibilityLabel("Toggle flash")
                }
                .padding(.horizontal, 18)
                .padding(.top, 18)

                Spacer()

                GlassEffectContainer(spacing: 16) {
                    HStack {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            onTapBackToMenu()
                        } label: {
                            Image(systemName: "chevron.left")
                                .font(.system(size: 18, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.clear.interactive(), in: .circle)
                        .accessibilityLabel("Back to attach menu")
                        .accessibilityIdentifier("camera-back")

                        Spacer()

                        Button {
                            UIImpactFeedbackGenerator(style: .heavy).impactOccurred()
                            withAnimation(.easeOut(duration: 0.1)) { shutterPulse = true }
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.12) {
                                withAnimation(.easeOut(duration: 0.15)) { shutterPulse = false }
                                onCaptureCameraPhoto(MediaAssetStore.shared.renderCameraSnapshot())
                            }
                        } label: {
                            ZStack {
                                Circle()
                                    .stroke(.white, lineWidth: 3.5)
                                    .frame(width: 66, height: 66)
                                Circle()
                                    .fill(.white)
                                    .frame(width: 54, height: 54)
                                    .scaleEffect(shutterPulse ? 0.86 : 1)
                            }
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Take photo shutter")

                        Spacer()

                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            withAnimation(.spring(duration: 0.35, bounce: 0.2)) {
                                isFrontCamera.toggle()
                            }
                        } label: {
                            Image(systemName: "arrow.triangle.2.circlepath.camera.fill")
                                .font(.system(size: 16, weight: .medium))
                                .foregroundStyle(.white)
                                .frame(width: 44, height: 44)
                        }
                        .buttonStyle(.plain)
                        .glassEffect(.clear.interactive(), in: .circle)
                        .accessibilityLabel("Flip camera")
                    }
                    .padding(.horizontal, 18)
                    .padding(.bottom, 18)
                }
            }
        }
    }
}

private struct PhotoGridCell: View {
    let item: MediaItem
    let image: UIImage
    let side: CGFloat
    let isLoaded: Bool
    let selectionOrder: Int?
    let isHiddenForFlight: Bool
    let onTap: () -> Void

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomTrailing) {
                // Soft light-gray placeholder matching frame_020 of the real recording
                Color(UIColor.secondarySystemFill)

                if isLoaded {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipped()
                        .transition(.opacity.animation(.easeOut(duration: 0.22)))
                }

                // Video duration timestamp (present even on placeholders, matching frame_020)
                if let duration = item.duration {
                    LinearGradient(
                        colors: [.clear, .black.opacity(isLoaded ? 0.42 : 0.08)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 36)

                    Text(duration)
                        .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(isLoaded ? 0.45 : 0.08), radius: 2, y: 1)
                        .padding(.trailing, 7)
                        .padding(.bottom, 6)
                }

                // Ordered selection ring + badge
                if let order = selectionOrder {
                    Color.blue.opacity(0.16)
                    VStack {
                        HStack {
                            Spacer()
                            Text("\(order)")
                                .font(.system(size: 13, weight: .bold).monospacedDigit())
                                .foregroundStyle(.white)
                                .frame(width: 24, height: 24)
                                .background(Color.blue, in: Circle())
                                .overlay(Circle().stroke(.white, lineWidth: 1.8))
                                .shadow(color: .black.opacity(0.25), radius: 3, y: 1)
                                .padding(7)
                                .transition(.scale.combined(with: .opacity))
                        }
                        Spacer()
                    }
                    .overlay(
                        Rectangle()
                            .strokeBorder(Color.blue, lineWidth: 2.5)
                    )
                }
            }
            .frame(width: side, height: side)
            .clipped()
            .opacity(isHiddenForFlight ? 0 : 1)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(item.title)
        .accessibilityValue(selectionOrder.map { "Selected \($0)" } ?? "Not selected")
    }
}

private struct MenuRowPressStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(.primary.opacity(configuration.isPressed ? 0.07 : 0))
                    .padding(.horizontal, 6)
            )
            .scaleEffect(configuration.isPressed ? 0.985 : 1)
            .animation(.easeOut(duration: 0.14), value: configuration.isPressed)
    }
}
