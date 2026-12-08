import SwiftUI

// MARK: - Tabs

enum AppTab: String, CaseIterable, Identifiable, Hashable {
    case drive
    case recent
    case transfers
    case settings

    var id: String { rawValue }

    var title: String {
        switch self {
        case .drive: return "Tệp"
        case .recent: return "Gần đây"
        case .transfers: return "Tiến trình"
        case .settings: return "Cài đặt"
        }
    }

    var symbolName: String {
        switch self {
        case .drive: return "folder.fill"
        case .recent: return "clock.fill"
        case .transfers: return "arrow.up.arrow.down.circle.fill"
        case .settings: return "gearshape.fill"
        }
    }
}

// MARK: - Filters

enum FileCategoryFilter: String, CaseIterable, Identifiable {
    case all
    case document
    case image
    case video
    case archive
    case app
    case audio
    case starred

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "Tất cả"
        case .document: return "Tài liệu"
        case .image: return "Hình ảnh"
        case .video: return "Video"
        case .archive: return "File nén"
        case .app: return "Cài đặt"
        case .audio: return "Âm thanh"
        case .starred: return "Gắn sao"
        }
    }

    var symbolName: String {
        switch self {
        case .all: return "square.grid.2x2"
        case .document: return "doc.text.fill"
        case .image: return "photo.fill"
        case .video: return "film.fill"
        case .archive: return "doc.zipper"
        case .app: return "shippingbox.fill"
        case .audio: return "music.note"
        case .starred: return "star.fill"
        }
    }
}

enum SortOption: String, CaseIterable, Identifiable {
    case dateDesc = "date_desc"
    case dateAsc = "date_asc"
    case nameAsc = "name_asc"
    case sizeDesc = "size_desc"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dateDesc: return "Mới nhất"
        case .dateAsc: return "Cũ nhất"
        case .nameAsc: return "Tên A-Z"
        case .sizeDesc: return "Dung lượng"
        }
    }
}

enum ViewDisplayMode: String {
    case list
    case grid
}

enum ThemePreference: String, CaseIterable, Identifiable {
    case dark
    case light
    case system

    var id: String { rawValue }

    var title: String {
        switch self {
        case .dark: return "Tối"
        case .light: return "Sáng"
        case .system: return "Hệ thống"
        }
    }

    var colorScheme: ColorScheme? {
        switch self {
        case .dark: return .dark
        case .light: return .light
        case .system: return nil
        }
    }
}

// MARK: - Data models (mirror src/types/index.ts)

struct CloudFileItem: Identifiable, Hashable {
    let messageId: Int
    var name: String
    var size: Double
    var sizeFormatted: String
    var mimeType: String
    var fileExtension: String
    var category: String
    var date: Date
    var folder: String
    var caption: String
    var isStarred: Bool

    var id: Int { messageId }

    var isSideloadable: Bool {
        let ext = fileExtension.lowercased()
        return ["ipa", "tipa", "deb", "dylib", "mobileprovision", "p12"].contains(ext) || category == "app"
    }

    var sfSymbolName: String {
        switch category {
        case "image": return "photo.fill"
        case "video": return "film.fill"
        case "audio": return "music.note"
        case "document": return "doc.text.fill"
        case "archive": return "doc.zipper"
        case "app": return "shippingbox.fill"
        case "code": return "chevron.left.forwardslash.chevron.right"
        default: return "doc.fill"
        }
    }

    var accentColor: Color {
        switch category {
        case "image": return .green
        case "video": return .pink
        case "audio": return .purple
        case "document": return .blue
        case "archive": return .brown
        case "app": return .orange
        case "code": return .teal
        default: return .gray
        }
    }

    var isPreviewableMedia: Bool {
        category == "image" || category == "video" || category == "audio"
    }

    var formattedDate: String {
        CloudFileItem.dateFormatter.string(from: date)
    }

    static let dateFormatter: DateFormatter = {
        let f = DateFormatter()
        f.locale = Locale(identifier: "vi_VN")
        f.dateStyle = .medium
        f.timeStyle = .none
        return f
    }()
}

struct FolderItemModel: Identifiable, Hashable {
    let name: String
    var fileCount: Int
    var totalSizeFormatted: String
    var id: String { name }
}

struct TransferTaskModel: Identifiable, Hashable {
    let id: String
    var name: String
    var sizeFormatted: String
    var type: String
    var status: String
    var progress: Int
    var speed: String
    var error: String
    var messageId: Int?

    var isDownload: Bool { type == "download" }
    var isActive: Bool { status == "running" || status == "pending" }
}

struct ActiveDownloadState: Hashable {
    var progress: Int
    var speed: String
    var isPaused: Bool
}

struct TelegramChannelModel: Identifiable, Hashable {
    let id: String
    var title: String
    var username: String
    var isCurrent: Bool
}

struct TelegramConfigModel: Equatable {
    var apiId: String = ""
    var apiHash: String = ""
    var channelId: String = ""
    var channelTitle: String = ""
    var phoneNumber: String = ""
    var isLoggedIn: Bool = false
}

struct CacheStatsModel: Equatable {
    var count: Int = 0
    var sizeMB: String = "0"
}

enum AuthStep: String {
    case phone
    case code
    case password
}
