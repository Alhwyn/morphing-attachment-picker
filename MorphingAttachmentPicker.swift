import Photos
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

// MARK: - Public Types

public enum AttachmentPanelState: Equatable {
    case closed
    case menu
    case photos
}

public enum AttachmentAction: String, CaseIterable, Identifiable {
    case photoOrVideo
    case takePhoto
    case chooseFile

    public var id: String { rawValue }

    public var title: String {
        switch self {
        case .photoOrVideo: "Photo or video"
        case .takePhoto: "Take photo"
        case .chooseFile: "Choose file"
        }
    }

    public var systemImage: String {
        switch self {
        case .photoOrVideo: "photo"
        case .takePhoto: "camera.fill"
        case .chooseFile: "folder.fill"
        }
    }

    public var badgeColor: Color {
        switch self {
        case .photoOrVideo: Color(red: 30 / 255, green: 160 / 255, blue: 67 / 255)
        case .takePhoto:    Color(red: 142 / 255, green: 142 / 255, blue: 147 / 255)
        case .chooseFile:   Color(red: 2 / 255, green: 113 / 255, blue: 255 / 255)
        }
    }
}

public enum PickedAttachment: Identifiable {
    case image(id: UUID = UUID(), image: UIImage)
    case file(id: UUID = UUID(), url: URL)

    public var id: UUID {
        switch self {
        case let .image(id, _): id
        case let .file(id, _): id
        }
    }
}

// MARK: - Anchor Preference Key

public struct AttachmentTriggerFrameKey: PreferenceKey {
    nonisolated(unsafe) public static var defaultValue: CGRect = .zero
    public static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next.width > 1 { value = next }
    }
}

// MARK: - Drop-In Morphing Attachment Picker (iOS 26+ Liquid Glass)

public struct MorphingAttachmentPicker: View {
    @Binding public var state: AttachmentPanelState
    public let triggerFrame: CGRect
    public let onPick: ([PickedAttachment]) -> Void

    @StateObject private var library = RecentPhotosModel()
    @State private var selectedAssetIDs: [String] = []
    @State private var showSystemPhotosPicker = false
    @State private var systemPickerItems: [PhotosPickerItem] = []
    @State private var showFileImporter = false
    @State private var showCamera = false
    @Namespace private var controlsNamespace

    private let menuWidth: CGFloat = 256
    private let menuRowHeight: CGFloat = 52
    private let menuVerticalPadding: CGFloat = 14
    private let menuCornerRadius: CGFloat = 34
    private let sheetInset: CGFloat = 10
    private let sheetCornerRadius: CGFloat = 45

    private var menuHeight: CGFloat { menuRowHeight * 3 + menuVerticalPadding * 2 }

    public init(
        state: Binding<AttachmentPanelState>,
        triggerFrame: CGRect,
        onPick: @escaping ([PickedAttachment]) -> Void
    ) {
        self._state = state
        self.triggerFrame = triggerFrame
        self.onPick = onPick
    }

    public var body: some View {
        GeometryReader { geo in
            let stageSize = geo.size
            let sheetSize = CGSize(
                width: min(stageSize.width - sheetInset * 2, 430),
                height: min(max(stageSize.height * 0.575, 440), 530)
            )
            let geom = panelGeometry(
                stageSize: stageSize,
                bottomSafeArea: geo.safeAreaInsets.bottom,
                sheetSize: sheetSize
            )
            let shape = RoundedRectangle(cornerRadius: geom.radius, style: .continuous)
            let isOpen = state != .closed

            ZStack(alignment: .topLeading) {
                if isOpen {
                    Color.black.opacity(0.001)
                        .ignoresSafeArea()
                        .onTapGesture { close() }
                }

                ZStack(alignment: .topLeading) {
                    // Unclipped Liquid Glass material (never clip or animate opacity directly on .glassEffect)
                    Color.clear
                        .frame(width: geom.rect.width, height: geom.rect.height)
                        .glassEffect(isOpen ? .regular : .identity, in: shape)
                        .shadow(
                            color: .black.opacity(isOpen ? 0.14 : 0),
                            radius: state == .menu ? 22 : 28,
                            y: state == .menu ? 10 : 12
                        )

                    // Sibling clipped content scaled from natural size so nothing reflows mid-morph
                    ZStack(alignment: .topLeading) {
                        menuContent
                            .frame(width: menuWidth, height: menuHeight)
                            .scaleEffect(
                                x: max(0.01, geom.rect.width / menuWidth),
                                y: max(0.01, geom.rect.height / menuHeight),
                                anchor: .topLeading
                            )
                            .opacity(state == .menu ? 1 : 0)
                            .allowsHitTesting(state == .menu)

                        photoGridContent(sheetSize: sheetSize)
                            .frame(width: sheetSize.width, height: sheetSize.height)
                            .scaleEffect(
                                x: max(0.01, geom.rect.width / sheetSize.width),
                                y: max(0.01, geom.rect.height / sheetSize.height),
                                anchor: .topLeading
                            )
                            .opacity(state == .photos ? 1 : 0)
                            .allowsHitTesting(state == .photos)
                    }
                    .frame(width: geom.rect.width, height: geom.rect.height, alignment: .topLeading)
                    .clipShape(shape)
                }
                .offset(x: geom.rect.minX, y: geom.rect.minY)
                .allowsHitTesting(isOpen)
            }
        }
        .background(
            Color.clear
                .photosPicker(
                    isPresented: $showSystemPhotosPicker,
                    selection: $systemPickerItems,
                    maxSelectionCount: 10,
                    matching: .any(of: [.images, .videos])
                )
        )
        .background(
            Color.clear
                .fileImporter(
                    isPresented: $showFileImporter,
                    allowedContentTypes: [.item],
                    allowsMultipleSelection: true
                ) { result in
                    if case let .success(urls) = result {
                        onPick(urls.map { .file(url: $0) })
                    }
                }
        )
        .onChange(of: systemPickerItems) { _, items in
            guard !items.isEmpty else { return }
            Task {
                var picked: [PickedAttachment] = []
                for item in items {
                    if let data = try? await item.loadTransferable(type: Data.self),
                       let image = UIImage(data: data) {
                        picked.append(.image(image: image))
                    }
                }
                systemPickerItems = []
                if !picked.isEmpty { onPick(picked) }
            }
        }
        .fullScreenCover(isPresented: $showCamera) {
            CameraPickerRepresentable { image in
                if let image { onPick([.image(image: image)]) }
            }
            .ignoresSafeArea()
        }
    }

    // MARK: - 4-Row Menu

    private var menuContent: some View {
        VStack(alignment: .leading, spacing: 0) {
            ForEach(AttachmentAction.allCases) { action in
                Button {
                    UIImpactFeedbackGenerator(style: .light).impactOccurred()
                    handleAction(action)
                } label: {
                    HStack(spacing: 14) {
                        ZStack {
                            Circle()
                                .fill(action.badgeColor)
                                .frame(width: 34, height: 34)
                            Image(systemName: action.systemImage)
                                .font(.system(size: 15.5, weight: .semibold))
                                .foregroundStyle(.white)
                        }
                        Text(action.title)
                            .font(.system(size: 17))
                            .foregroundStyle(.primary)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 18)
                    .frame(height: menuRowHeight)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.vertical, menuVerticalPadding)
    }

    // MARK: - Floating 3-Column Photo Grid

    private func photoGridContent(sheetSize: CGSize) -> some View {
        let spacing: CGFloat = 1.5
        let cellSide = (sheetSize.width - spacing * 2) / 3
        let columns = Array(repeating: GridItem(.fixed(cellSide), spacing: spacing), count: 3)

        return ZStack(alignment: .bottom) {
            Color(.systemBackground).opacity(0.94)

            if library.assets.isEmpty {
                VStack(spacing: 10) {
                    Image(systemName: "photo.on.rectangle.angled")
                        .font(.system(size: 32))
                        .foregroundStyle(.secondary)
                    Text(library.authorizationDenied ? "Tap All Photos to browse without full library access." : "Loading Photos…")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                        .multilineTextAlignment(.center)
                        .padding(.horizontal, 32)
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                ScrollView(showsIndicators: false) {
                    LazyVGrid(columns: columns, spacing: spacing) {
                        ForEach(library.assets, id: \.localIdentifier) { asset in
                            let order = selectedAssetIDs.firstIndex(of: asset.localIdentifier).map { $0 + 1 }
                            AssetGridCell(
                                asset: asset,
                                side: cellSide,
                                selectionOrder: order,
                                imageManager: library.imageManager
                            ) {
                                toggleSelection(asset.localIdentifier)
                            }
                        }
                    }
                    .padding(.bottom, 84)
                }
            }

            // Floating Liquid Glass controls over the live scrolling grid
            GlassEffectContainer(spacing: 16) {
                HStack {
                    Button {
                        UIImpactFeedbackGenerator(style: .light).impactOccurred()
                        selectedAssetIDs = []
                        withAnimation(.spring(duration: 0.42, bounce: 0.16)) {
                            state = .menu
                        }
                    } label: {
                        Image(systemName: "chevron.left")
                            .font(.system(size: 18, weight: .medium))
                            .foregroundStyle(.primary)
                            .frame(width: 44, height: 44)
                    }
                    .buttonStyle(.plain)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .glassEffectID("back", in: controlsNamespace)

                    Spacer()

                    if selectedAssetIDs.isEmpty {
                        Button {
                            UIImpactFeedbackGenerator(style: .light).impactOccurred()
                            close()
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) {
                                showSystemPhotosPicker = true
                            }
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
                    } else {
                        let count = selectedAssetIDs.count
                        Button {
                            UIImpactFeedbackGenerator(style: .medium).impactOccurred()
                            confirmSelectedAssets()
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
                    }
                }
                .padding(.horizontal, 18)
                .padding(.bottom, 18)
            }
            .animation(.spring(duration: 0.34, bounce: 0.2), value: selectedAssetIDs.count)
        }
    }

    // MARK: - Geometry & Actions

    private func panelGeometry(
        stageSize: CGSize,
        bottomSafeArea: CGFloat,
        sheetSize: CGSize
    ) -> (rect: CGRect, radius: CGFloat) {
        let anchor = triggerFrame.width > 1
            ? triggerFrame
            : CGRect(x: 26, y: stageSize.height - 86, width: 34, height: 34)

        switch state {
        case .closed:
            return (anchor, anchor.width / 2)

        case .menu:
            let x = max(16, anchor.minX - 10)
            let y = max(90, anchor.maxY + 10 - menuHeight)
            return (CGRect(x: x, y: y, width: menuWidth, height: menuHeight), menuCornerRadius)

        case .photos:
            let x = (stageSize.width - sheetSize.width) / 2
            let y = (stageSize.height + bottomSafeArea) - sheetInset - sheetSize.height
            return (CGRect(x: x, y: y, width: sheetSize.width, height: sheetSize.height), sheetCornerRadius)
        }
    }

    private func handleAction(_ action: AttachmentAction) {
        switch action {
        case .photoOrVideo:
            selectedAssetIDs = []
            library.requestAndLoadIfNeeded()
            withAnimation(.spring(duration: 0.42, bounce: 0.16)) {
                state = .photos
            }
        case .takePhoto:
            close()
            if UIImagePickerController.isSourceTypeAvailable(.camera) {
                DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { showCamera = true }
            }
        case .chooseFile:
            close()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.18) { showFileImporter = true }
        }
    }

    private func toggleSelection(_ id: String) {
        UIImpactFeedbackGenerator(style: .light).impactOccurred()
        withAnimation(.spring(duration: 0.25, bounce: 0.25)) {
            if let idx = selectedAssetIDs.firstIndex(of: id) {
                selectedAssetIDs.remove(at: idx)
            } else {
                selectedAssetIDs.append(id)
            }
        }
    }

    private func confirmSelectedAssets() {
        let ids = selectedAssetIDs
        let chosen = ids.compactMap { id in library.assets.first { $0.localIdentifier == id } }
        close()
        Task {
            let images = await library.loadFullImages(for: chosen)
            if !images.isEmpty {
                onPick(images.map { .image(image: $0) })
            }
        }
    }

    private func close() {
        selectedAssetIDs = []
        withAnimation(.spring(duration: 0.34, bounce: 0.0)) {
            state = .closed
        }
    }
}

// MARK: - PhotoKit Backing Store

@MainActor
private final class RecentPhotosModel: ObservableObject {
    @Published var assets: [PHAsset] = []
    @Published var authorizationDenied = false
    let imageManager = PHCachingImageManager()

    func requestAndLoadIfNeeded() {
        guard assets.isEmpty else { return }
        let status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        switch status {
        case .authorized, .limited:
            fetchAssets()
        case .notDetermined:
            PHPhotoLibrary.requestAuthorization(for: .readWrite) { [weak self] newStatus in
                Task { @MainActor in
                    if newStatus == .authorized || newStatus == .limited {
                        self?.fetchAssets()
                    } else {
                        self?.authorizationDenied = true
                    }
                }
            }
        default:
            authorizationDenied = true
        }
    }

    private func fetchAssets() {
        let options = PHFetchOptions()
        options.sortDescriptors = [NSSortDescriptor(key: "creationDate", ascending: false)]
        options.fetchLimit = 90
        let result = PHAsset.fetchAssets(with: options)
        var fetched: [PHAsset] = []
        fetched.reserveCapacity(result.count)
        result.enumerateObjects { asset, _, _ in fetched.append(asset) }
        assets = fetched
    }

    func loadFullImages(for assets: [PHAsset]) async -> [UIImage] {
        var results: [UIImage] = []
        let options = PHImageRequestOptions()
        options.deliveryMode = .highQualityFormat
        options.isNetworkAccessAllowed = true

        for asset in assets {
            let img: UIImage? = await withCheckedContinuation { continuation in
                var resumed = false
                imageManager.requestImage(
                    for: asset,
                    targetSize: CGSize(width: 1600, height: 1600),
                    contentMode: .aspectFit,
                    options: options
                ) { image, info in
                    let isDegraded = (info?[PHImageResultIsDegradedKey] as? Bool) ?? false
                    if !isDegraded && !resumed {
                        resumed = true
                        continuation.resume(returning: image)
                    }
                }
            }
            if let img { results.append(img) }
        }
        return results
    }
}

private struct AssetGridCell: View {
    let asset: PHAsset
    let side: CGFloat
    let selectionOrder: Int?
    let imageManager: PHCachingImageManager
    let onTap: () -> Void

    @Environment(\.displayScale) private var displayScale
    @State private var thumbnail: UIImage?

    var body: some View {
        Button(action: onTap) {
            ZStack(alignment: .bottomTrailing) {
                Color(UIColor.secondarySystemFill)

                if let thumbnail {
                    Image(uiImage: thumbnail)
                        .resizable()
                        .scaledToFill()
                        .frame(width: side, height: side)
                        .clipped()
                }

                if asset.mediaType == .video {
                    LinearGradient(
                        colors: [.clear, .black.opacity(0.42)],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                    .frame(height: 36)

                    Text(formatDuration(asset.duration))
                        .font(.system(size: 13.5, weight: .semibold).monospacedDigit())
                        .foregroundStyle(.white)
                        .shadow(color: .black.opacity(0.45), radius: 2, y: 1)
                        .padding(.trailing, 7)
                        .padding(.bottom, 6)
                }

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
                                .padding(7)
                        }
                        Spacer()
                    }
                    .overlay(Rectangle().strokeBorder(Color.blue, lineWidth: 2.5))
                }
            }
            .frame(width: side, height: side)
            .clipped()
        }
        .buttonStyle(.plain)
        .task(id: asset.localIdentifier) {
            let target = CGSize(width: side * displayScale, height: side * displayScale)
            let options = PHImageRequestOptions()
            options.deliveryMode = .opportunistic
            options.resizeMode = .fast
            options.isNetworkAccessAllowed = true
            imageManager.requestImage(
                for: asset,
                targetSize: target,
                contentMode: .aspectFill,
                options: options
            ) { image, _ in
                if let image { thumbnail = image }
            }
        }
    }

    private func formatDuration(_ seconds: TimeInterval) -> String {
        let total = max(0, Int(seconds.rounded()))
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

// MARK: - UIKit Camera Bridge

private struct CameraPickerRepresentable: UIViewControllerRepresentable {
    let onCapture: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(onCapture: onCapture) }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UINavigationControllerDelegate, UIImagePickerControllerDelegate {
        let onCapture: (UIImage?) -> Void
        init(onCapture: @escaping (UIImage?) -> Void) { self.onCapture = onCapture }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onCapture(info[.originalImage] as? UIImage)
            picker.dismiss(animated: true)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onCapture(nil)
            picker.dismiss(animated: true)
        }
    }
}

