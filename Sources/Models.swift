import SwiftUI
import UIKit

enum AttachmentPanelState: Equatable {
    case closed
    case menu
    case photos
    case camera
}

enum AttachmentMenuAction: String, CaseIterable, Identifiable {
    case photoOrVideo
    case takePhoto
    case chooseFile

    var id: String { rawValue }

    var title: String {
        switch self {
        case .photoOrVideo: "Photo or video"
        case .takePhoto: "Take photo"
        case .chooseFile: "Choose file"
        }
    }

    var systemImage: String {
        switch self {
        case .photoOrVideo: "photo"
        case .takePhoto: "camera.fill"
        case .chooseFile: "folder.fill"
        }
    }

    /// Exact RGB colors measured from the Grok Bot iOS 26 recording (@3x frames)
    var badgeColor: Color {
        switch self {
        case .photoOrVideo: Color(red: 30/255, green: 160/255, blue: 67/255)   // #1EA043
        case .takePhoto:    Color(red: 142/255, green: 142/255, blue: 147/255) // #8E8E93
        case .chooseFile:   Color(red: 2/255, green: 113/255, blue: 255/255)   // #0271FF
        }
    }
}

struct MediaItem: Identifiable, Hashable {
    let id: String
    let title: String
    let duration: String? // e.g. "0:19" for videos, nil for photos
    let loadBatch: Int    // simulates realistic staggered PhotoKit decode batches (0, 1, 2)
    let sceneKind: SampleSceneKind
}

enum SampleSceneKind: Int, CaseIterable, Hashable {
    case nightStreetTraffic
    case tweetCardMockup
    case aerialHighway
    case notesDocScreenshot
    case minimalIconsUI
    case goldenCoastline
    case pianoGameCard
    case alpineSunset
    case rainyNeonWindow
    case studioLatte
    case botanicalGlasshouse
    case retroProductDesk
    case twilightCityscape
    case desertDunes
    case oceanWaveMacro
}

struct ChatAttachment: Identifiable, Equatable {
    enum Kind: Equatable {
        case image(UIImage, duration: String?)
        case document(name: String, subtitle: String, icon: String, tint: Color)
    }

    let id: String
    let kind: Kind

    static func == (lhs: ChatAttachment, rhs: ChatAttachment) -> Bool {
        lhs.id == rhs.id
    }
}

struct ChatMessage: Identifiable {
    let id = UUID()
    let isUser: Bool
    let text: String
    let attachments: [ChatAttachment]
}

struct FlyingPhotoItem: Identifiable {
    let id: String
    let image: UIImage
    let duration: String?
    let sourceRect: CGRect
    let targetSlotIndex: Int
}
