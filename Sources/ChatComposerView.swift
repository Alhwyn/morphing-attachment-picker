import SwiftUI

struct PlusButtonFrameKey: PreferenceKey {
    nonisolated(unsafe) static var defaultValue: CGRect = .zero
    static func reduce(value: inout CGRect, nextValue: () -> CGRect) {
        let next = nextValue()
        if next.width > 1 { value = next }
    }
}

struct AttachmentSlotFramesKey: PreferenceKey {
    nonisolated(unsafe) static var defaultValue: [Int: CGRect] = [:]
    static func reduce(value: inout [Int: CGRect], nextValue: () -> [Int: CGRect]) {
        value.merge(nextValue(), uniquingKeysWith: { _, new in new })
    }
}

struct ChatComposerView: View {
    @Binding var draftText: String
    @Binding var attachments: [ChatAttachment]
    let hiddenAttachmentIDs: Set<String>
    let panelState: AttachmentPanelState
    let isTextFocused: FocusState<Bool>.Binding
    let onTapPlus: () -> Void
    let onRemoveAttachment: (String) -> Void
    let onSend: () -> Void

    private var hasAttachments: Bool { !attachments.isEmpty }
    private var canSend: Bool {
        !draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty || hasAttachments
    }
    private var composerRadius: CGFloat { hasAttachments ? 26 : 26 }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            if hasAttachments {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: AttachmentMetrics.composerThumbSpacing) {
                        ForEach(Array(attachments.enumerated()), id: \.element.id) { index, item in
                            AttachmentThumbView(
                                attachment: item,
                                isHiddenForFlight: hiddenAttachmentIDs.contains(item.id),
                                onRemove: { onRemoveAttachment(item.id) }
                            )
                            .background(
                                GeometryReader { geo in
                                    Color.clear.preference(
                                        key: AttachmentSlotFramesKey.self,
                                        value: [index: geo.frame(in: .named("stage"))]
                                    )
                                }
                            )
                        }
                    }
                    .padding(.horizontal, 12)
                    .padding(.top, 12)
                    .padding(.bottom, 6)
                }
                .transition(.move(edge: .bottom).combined(with: .opacity))
            }

            HStack(spacing: 10) {
                Button(action: onTapPlus) {
                    Image(systemName: "plus")
                        .font(.system(size: 18, weight: .medium))
                        .foregroundStyle(.primary.opacity(0.78))
                        .frame(
                            width: AttachmentMetrics.plusDiameter,
                            height: AttachmentMetrics.plusDiameter
                        )
                        .background(Color(.systemGray5).opacity(0.85), in: Circle())
                        // Hide the '+' cleanly as the continuous glass surface takes over from this exact circle
                        .opacity(panelState == .closed ? 1 : 0)
                        .scaleEffect(panelState == .closed ? 1 : 0.72)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Attach")
                .background(
                    GeometryReader { geo in
                        Color.clear.preference(
                            key: PlusButtonFrameKey.self,
                            value: geo.frame(in: .named("stage"))
                        )
                    }
                )

                TextField("Ask anything", text: $draftText)
                    .focused(isTextFocused)
                    .font(.system(size: 16.5))
                    .submitLabel(.send)
                    .onSubmit {
                        if canSend { onSend() }
                    }
                    .accessibilityLabel("Message input")

                if canSend {
                    Button {
                        onSend()
                    } label: {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(.black)
                            .frame(width: 34, height: 34)
                            .background(.white, in: Circle())
                    }
                    .buttonStyle(.plain)
                    .transition(.scale.combined(with: .opacity))
                    .accessibilityLabel("Send")
                }
            }
            .animation(.spring(duration: 0.25, bounce: 0.2), value: canSend)
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
        }
        .glassEffect(
            .regular,
            in: RoundedRectangle(cornerRadius: composerRadius, style: .continuous)
        )
        .padding(.horizontal, AttachmentMetrics.composerHorizontalInset)
    }
}

private struct AttachmentThumbView: View {
    let attachment: ChatAttachment
    let isHiddenForFlight: Bool
    let onRemove: () -> Void

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Group {
                switch attachment.kind {
                case let .image(uiImage, duration):
                    ZStack(alignment: .bottomTrailing) {
                        Image(uiImage: uiImage)
                            .resizable()
                            .scaledToFill()
                            .frame(
                                width: AttachmentMetrics.composerThumbSize,
                                height: AttachmentMetrics.composerThumbSize
                            )
                            .clipShape(
                                RoundedRectangle(
                                    cornerRadius: AttachmentMetrics.composerThumbRadius,
                                    style: .continuous
                                )
                            )

                        if let duration {
                            Text(duration)
                                .font(.system(size: 10.5, weight: .semibold).monospacedDigit())
                                .foregroundStyle(.white)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 2)
                                .background(.black.opacity(0.55), in: Capsule())
                                .padding(5)
                        }
                    }

                case let .document(name, subtitle, icon, tint):
                    VStack(alignment: .leading, spacing: 4) {
                        Image(systemName: icon)
                            .font(.system(size: 20, weight: .semibold))
                            .foregroundStyle(tint)
                        Spacer(minLength: 0)
                        Text(name)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                        Text(subtitle)
                            .font(.system(size: 9.5))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    .padding(9)
                    .frame(
                        width: AttachmentMetrics.composerThumbSize + 36,
                        height: AttachmentMetrics.composerThumbSize,
                        alignment: .leading
                    )
                    .background(
                        Color(.secondarySystemBackground),
                        in: RoundedRectangle(
                            cornerRadius: AttachmentMetrics.composerThumbRadius,
                            style: .continuous
                        )
                    )
                    .overlay(
                        RoundedRectangle(
                            cornerRadius: AttachmentMetrics.composerThumbRadius,
                            style: .continuous
                        )
                        .strokeBorder(.primary.opacity(0.08), lineWidth: 1)
                    )
                }
            }
            .opacity(isHiddenForFlight ? 0 : 1)

            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .font(.system(size: 9.5, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(width: 20, height: 20)
                    .background(.black.opacity(0.65), in: Circle())
            }
            .buttonStyle(.plain)
            .padding(4)
            .opacity(isHiddenForFlight ? 0 : 1)
            .accessibilityLabel("Remove attachment")
        }
    }
}
