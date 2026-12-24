import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

struct ChatView: View {
    @StateObject private var mediaStore = MediaAssetStore.shared

    @State private var panelState: AttachmentPanelState = .closed
    @State private var draftText: String = ""
    @State private var composerAttachments: [ChatAttachment] = []
    @State private var selectedPhotoIDs: [String] = []
    @State private var revealedBatch: Int = -1

    // Shared-element geometry tracking in "stage" coordinate space
    @State private var plusButtonRect: CGRect = .zero
    @State private var photoCellFrames: [String: CGRect] = [:]
    @State private var attachmentSlotFrames: [Int: CGRect] = [:]
    @State private var flyingItems: [FlyingPhotoItem] = []
    @State private var flightsLanded: Bool = false
    @State private var hiddenPhotoIDs: Set<String> = []
    @State private var hiddenComposerAttachmentIDs: Set<String> = []

    // Native system pickers
    @State private var showSystemPhotosPicker = false
    @State private var systemPickerItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false

    @FocusState private var isComposerFocused: Bool

    var body: some View {
        GeometryReader { stageGeo in
            ZStack(alignment: .topLeading) {
                // Pure blank black background
                Color.black
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    Spacer()

                    ChatComposerView(
                        draftText: $draftText,
                        attachments: $composerAttachments,
                        hiddenAttachmentIDs: hiddenComposerAttachmentIDs,
                        panelState: panelState,
                        isTextFocused: $isComposerFocused,
                        onTapPlus: openMenu,
                        onRemoveAttachment: removeAttachment,
                        onSend: clearComposer
                    )
                    .padding(.bottom, 10)
                }

                // Transparent tap-outside dismiss target
                if panelState != .closed {
                    Color.black
                        .opacity(0.001)
                        .ignoresSafeArea()
                        .onTapGesture {
                            closePanel()
                        }
                }

                // Single continuous morphing Liquid Glass surface (circle -> menu -> photo grid / camera)
                MorphingGlassPanel(
                    state: panelState,
                    stageSize: stageGeo.size,
                    bottomSafeArea: stageGeo.safeAreaInsets.bottom,
                    plusButtonRect: plusButtonRect,
                    mediaItems: mediaStore.items,
                    selectedPhotoIDs: selectedPhotoIDs,
                    hiddenPhotoIDs: hiddenPhotoIDs,
                    revealedBatch: revealedBatch,
                    onSelectMenuAction: handleMenuAction,
                    onTogglePhoto: togglePhotoSelection,
                    onTapBackToMenu: returnToMenu,
                    onTapAllPhotos: openSystemAllPhotos,
                    onTapConfirmPhotos: confirmSelectedPhotosWithFlight,
                    onCaptureCameraPhoto: attachCapturedPhoto
                )

                // Shared-element flying photos layer
                ForEach(flyingItems) { item in
                    let targetRect = attachmentSlotFrames[item.targetSlotIndex] ?? fallbackSlotRect(
                        slotIndex: item.targetSlotIndex,
                        stageSize: stageGeo.size
                    )
                    let activeRect = flightsLanded ? targetRect : item.sourceRect
                    let radius: CGFloat = flightsLanded ? AttachmentMetrics.composerThumbRadius : 2

                    Image(uiImage: item.image)
                        .resizable()
                        .scaledToFill()
                        .frame(width: activeRect.width, height: activeRect.height)
                        .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
                        .shadow(color: .black.opacity(flightsLanded ? 0.1 : 0.35), radius: flightsLanded ? 4 : 14, y: flightsLanded ? 2 : 8)
                        .position(x: activeRect.midX, y: activeRect.midY)
                        .allowsHitTesting(false)
                }
            }
            .coordinateSpace(name: "stage")
            .onPreferenceChange(PlusButtonFrameKey.self) { rect in
                if rect.width > 1 { plusButtonRect = rect }
            }
            .onPreferenceChange(PhotoCellFramesKey.self) { frames in
                photoCellFrames.merge(frames, uniquingKeysWith: { _, new in new })
            }
            .onPreferenceChange(AttachmentSlotFramesKey.self) { frames in
                attachmentSlotFrames = frames
            }
        }
        .preferredColorScheme(.dark)
        .photosPicker(
            isPresented: $showSystemPhotosPicker,
            selection: $systemPickerItems,
            maxSelectionCount: 6,
            matching: .any(of: [.images, .videos])
        )
        .onChange(of: systemPickerItems) { _, newItems in
            guard !newItems.isEmpty else { return }
            Task {
                for pickerItem in newItems {
                    if let data = try? await pickerItem.loadTransferable(type: Data.self),
                       let uiImage = UIImage(data: data) {
                        withAnimation(.spring(duration: 0.36, bounce: 0.14)) {
                            composerAttachments.append(
                                ChatAttachment(id: UUID().uuidString, kind: .image(uiImage, duration: nil))
                            )
                        }
                    }
                }
                systemPickerItems = []
            }
        }
        .sheet(isPresented: $showFileImporter) {
            SystemFilePickerRepresentable { urls in
                for url in urls {
                    let name = url.lastPathComponent
                    let ext = url.pathExtension.uppercased()
                    withAnimation(.spring(duration: 0.36, bounce: 0.14)) {
                        composerAttachments.append(
                            ChatAttachment(
                                id: UUID().uuidString,
                                kind: .document(
                                    name: name,
                                    subtitle: ext.isEmpty ? "File" : "\(ext) Document",
                                    icon: "doc.fill",
                                    tint: Color(red: 2/255, green: 113/255, blue: 255/255)
                                )
                            )
                        )
                    }
                }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - Transitions & Actions

    private func openMenu() {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        selectedPhotoIDs = []
        withAnimation(AttachmentMetrics.morphOpenSpring) {
            panelState = .menu
        }
    }

    private func closePanel() {
        selectedPhotoIDs = []
        withAnimation(AttachmentMetrics.morphCloseSpring) {
            panelState = .closed
        }
    }

    private func returnToMenu() {
        selectedPhotoIDs = []
        withAnimation(AttachmentMetrics.morphSwitchSpring) {
            panelState = .menu
        }
    }

    private func handleMenuAction(_ action: AttachmentMenuAction) {
        switch action {
        case .photoOrVideo:
            isComposerFocused = false
            revealedBatch = -1
            selectedPhotoIDs = []
            withAnimation(AttachmentMetrics.morphSwitchSpring) {
                panelState = .photos
            }
            scheduleProgressivePhotoBatches()

        case .takePhoto:
            isComposerFocused = false
            withAnimation(AttachmentMetrics.morphSwitchSpring) {
                panelState = .camera
            }

        case .chooseFile:
            closePanel()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                showFileImporter = true
            }
        }
    }

    private func scheduleProgressivePhotoBatches() {
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.11) {
            guard panelState == .photos else { return }
            withAnimation(.easeOut(duration: 0.22)) { revealedBatch = 0 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.23) {
            guard panelState == .photos else { return }
            withAnimation(.easeOut(duration: 0.22)) { revealedBatch = 1 }
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.36) {
            guard panelState == .photos else { return }
            withAnimation(.easeOut(duration: 0.22)) { revealedBatch = 2 }
        }
    }

    private func togglePhotoSelection(_ item: MediaItem) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(duration: 0.26, bounce: 0.25)) {
            if let idx = selectedPhotoIDs.firstIndex(of: item.id) {
                selectedPhotoIDs.remove(at: idx)
            } else {
                selectedPhotoIDs.append(item.id)
            }
        }
    }

    private func openSystemAllPhotos() {
        closePanel()
        DispatchQueue.main.asyncAfter(deadline: .now() + 0.2) {
            showSystemPhotosPicker = true
        }
    }

    private func confirmSelectedPhotosWithFlight() {
        let pickedItems = selectedPhotoIDs.compactMap { id in
            mediaStore.items.first(where: { $0.id == id })
        }
        guard !pickedItems.isEmpty else { return }

        let baseSlotIndex = composerAttachments.count
        var newAttachments: [ChatAttachment] = []
        var newFlights: [FlyingPhotoItem] = []
        var hideGridIDs: Set<String> = []
        var hideComposerIDs: Set<String> = []

        for (offset, item) in pickedItems.enumerated() {
            let uiImage = mediaStore.image(for: item)
            let attachmentID = UUID().uuidString
            newAttachments.append(
                ChatAttachment(id: attachmentID, kind: .image(uiImage, duration: item.duration))
            )
            hideGridIDs.insert(item.id)
            hideComposerIDs.insert(attachmentID)

            if let sourceRect = photoCellFrames[item.id] {
                newFlights.append(
                    FlyingPhotoItem(
                        id: attachmentID,
                        image: uiImage,
                        duration: item.duration,
                        sourceRect: sourceRect,
                        targetSlotIndex: baseSlotIndex + offset
                    )
                )
            }
        }

        hiddenPhotoIDs = hideGridIDs
        hiddenComposerAttachmentIDs = hideComposerIDs
        flightsLanded = false
        flyingItems = newFlights

        withAnimation(AttachmentMetrics.morphCloseSpring) {
            composerAttachments.append(contentsOf: newAttachments)
            panelState = .closed
            selectedPhotoIDs = []
        }

        DispatchQueue.main.async {
            withAnimation(AttachmentMetrics.flightSpring) {
                flightsLanded = true
            }
        }

        DispatchQueue.main.asyncAfter(deadline: .now() + 0.44) {
            flyingItems = []
            hiddenPhotoIDs = []
            hiddenComposerAttachmentIDs = []
            flightsLanded = false
        }
    }

    private func attachCapturedPhoto(_ image: UIImage) {
        let attachmentID = UUID().uuidString
        withAnimation(AttachmentMetrics.morphCloseSpring) {
            composerAttachments.append(
                ChatAttachment(id: attachmentID, kind: .image(image, duration: nil))
            )
            panelState = .closed
        }
    }

    private func removeAttachment(_ id: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(duration: 0.3, bounce: 0.1)) {
            composerAttachments.removeAll { $0.id == id }
        }
    }

    private func clearComposer() {
        UIImpactFeedbackGenerator(style: .medium).impactOccurred()
        withAnimation(.spring(duration: 0.32, bounce: 0.1)) {
            draftText = ""
            composerAttachments = []
        }
    }

    private func fallbackSlotRect(slotIndex: Int, stageSize: CGSize) -> CGRect {
        let x = AttachmentMetrics.composerHorizontalInset + 12 + CGFloat(slotIndex) * (AttachmentMetrics.composerThumbSize + AttachmentMetrics.composerThumbSpacing)
        let y = stageSize.height - 150
        return CGRect(
            x: x,
            y: y,
            width: AttachmentMetrics.composerThumbSize,
            height: AttachmentMetrics.composerThumbSize
        )
    }
}

private struct SystemFilePickerRepresentable: UIViewControllerRepresentable {
    let onPick: @MainActor ([URL]) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onPick: onPick) }

    func makeUIViewController(context: Context) -> UIDocumentPickerViewController {
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: [.item], asCopy: true)
        picker.allowsMultipleSelection = true
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIDocumentPickerViewController, context: Context) {}

    final class Coordinator: NSObject, UIDocumentPickerDelegate {
        let onPick: @MainActor ([URL]) -> Void
        init(onPick: @escaping @MainActor ([URL]) -> Void) { self.onPick = onPick }

        func documentPicker(_ controller: UIDocumentPickerViewController, didPickDocumentsAt urls: [URL]) {
            MainActor.assumeIsolated { onPick(urls) }
        }
    }
}

