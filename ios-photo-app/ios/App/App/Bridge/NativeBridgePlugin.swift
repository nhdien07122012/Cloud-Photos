import Foundation
import UIKit
import SwiftUI
import Capacitor
import UniformTypeIdentifiers

// MARK: - Helpers

func stripEmojis(_ text: String) -> String {
    var result = String.UnicodeScalarView()
    for scalar in text.unicodeScalars {
        let props = scalar.properties
        let isEmoji = props.isEmojiPresentation || (props.isEmoji && scalar.value > 0x238C)
        if isEmoji || scalar.value == 0xFE0F || scalar.value == 0x200D { continue }
        result.append(scalar)
    }
    return String(result).trimmingCharacters(in: .whitespaces)
}

struct FileRoute: Identifiable, Hashable {
    let id: Int
}

// MARK: - Store (single source of truth for SwiftUI, fed by the headless JS engine)

@MainActor
public final class CloudDriveStore: ObservableObject {
    public static let shared = CloudDriveStore()

    // Engine state (pushed from JS)
    @Published var isEngineReady = false
    @Published var config = TelegramConfigModel()
    @Published var files: [CloudFileItem] = []
    @Published var folders: [FolderItemModel] = []
    @Published var downloadedMessageIds: Set<Int> = []
    @Published var activeDownloads: [Int: ActiveDownloadState] = [:]
    @Published var transferTasks: [TransferTaskModel] = []
    @Published var detectedChannels: [TelegramChannelModel] = []
    @Published var isScanningChannels = false
    @Published var isLoading = false
    @Published var cacheStats = CacheStatsModel()
    @Published var freeableCount = 0
    @Published var isScanningFreeable = false
    @Published var isFreeingUp = false
    @Published var cleanupMessage = ""
    @Published var authStep: AuthStep = .phone
    @Published var authLoading = false
    @Published var settingsStatusMessage = ""

    // Toast
    @Published var toastMessage: String?
    @Published var toastIcon: String = "info.circle.fill"

    // Preview files exported by JS (messageId -> file URL)
    @Published var previewFileURLs: [Int: URL] = [:]
    @Published var thumbnailVersion = 0

    // Preferences
    @Published var themePreference: ThemePreference {
        didSet { UserDefaults.standard.set(themePreference.rawValue, forKey: "cd_theme_pref") }
    }

    // UI state
    @Published var selectedTab: AppTab = .drive
    @Published var currentFolder: String = "/"
    @Published var searchQuery: String = ""
    @Published var selectedCategory: FileCategoryFilter = .all
    @Published var viewMode: ViewDisplayMode = .list
    @Published var sortOption: SortOption = .dateDesc
    @Published var isSelectionMode = false
    @Published var selectedFileIds: Set<Int> = []
    @Published var detailRoute: FileRoute?
    @Published var showCreateFolderSheet = false
    @Published var showChannelSwitcherSheet = false

    private weak var bridgeViewController: CAPBridgeViewController?
    private var pendingCommands: [String] = []
    private var toastTask: Task<Void, Never>?
    private let thumbCache = NSCache<NSNumber, UIImage>()

    private init() {
        let raw = UserDefaults.standard.string(forKey: "cd_theme_pref") ?? ThemePreference.dark.rawValue
        themePreference = ThemePreference(rawValue: raw) ?? .dark
    }

    // MARK: Attach

    func attachBridgeViewController(_ vc: CAPBridgeViewController) {
        bridgeViewController = vc
    }

    // MARK: Engine lifecycle

    func engineDidBecomeReady() {
        isEngineReady = true
        let queued = pendingCommands
        pendingCommands.removeAll()
        for js in queued { evaluate(js) }
    }

    private func evaluate(_ js: String) {
        guard let webView = bridgeViewController?.webView else {
            pendingCommands.append(js)
            return
        }
        webView.evaluateJavaScript(js, completionHandler: nil)
    }

    func sendCommand(_ cmd: String, args: [String: Any] = [:]) {
        let payload: [String: Any] = ["cmd": cmd, "args": args]
        guard let data = try? JSONSerialization.data(withJSONObject: payload),
              var json = String(data: data, encoding: .utf8) else { return }
        json = json
            .replacingOccurrences(of: "\u{2028}", with: "\\u2028")
            .replacingOccurrences(of: "\u{2029}", with: "\\u2029")
        let js = "window.__cloudDriveNativeCommand && window.__cloudDriveNativeCommand(\(json));"
        if isEngineReady {
            evaluate(js)
        } else {
            pendingCommands.append(js)
        }
    }

    // MARK: Apply state from JS

    func applyState(jsonString: String) {
        guard let data = jsonString.data(using: .utf8),
              let root = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else { return }

        if let c = root["config"] as? [String: Any] {
            config = TelegramConfigModel(
                apiId: c["apiId"] as? String ?? "",
                apiHash: c["apiHash"] as? String ?? "",
                channelId: c["channelId"] as? String ?? "",
                channelTitle: c["channelTitle"] as? String ?? "",
                phoneNumber: c["phoneNumber"] as? String ?? "",
                isLoggedIn: c["isLoggedIn"] as? Bool ?? false
            )
        }

        if let arr = root["files"] as? [[String: Any]] {
            files = arr.compactMap { d in
                guard let id = (d["messageId"] as? NSNumber)?.intValue else { return nil }
                return CloudFileItem(
                    messageId: id,
                    name: d["name"] as? String ?? "Tệp \(id)",
                    size: (d["size"] as? NSNumber)?.doubleValue ?? 0,
                    sizeFormatted: d["sizeFormatted"] as? String ?? "",
                    mimeType: d["mimeType"] as? String ?? "application/octet-stream",
                    fileExtension: d["extension"] as? String ?? "",
                    category: d["category"] as? String ?? "other",
                    date: Date(timeIntervalSince1970: ((d["dateMs"] as? NSNumber)?.doubleValue ?? 0) / 1000),
                    folder: d["folder"] as? String ?? "/",
                    caption: d["caption"] as? String ?? "",
                    isStarred: d["isStarred"] as? Bool ?? false
                )
            }
        }

        if let arr = root["folders"] as? [[String: Any]] {
            folders = arr.map { d in
                FolderItemModel(
                    name: d["name"] as? String ?? "",
                    fileCount: (d["fileCount"] as? NSNumber)?.intValue ?? 0,
                    totalSizeFormatted: d["totalSizeFormatted"] as? String ?? ""
                )
            }
        }

        if let ids = root["downloadedIds"] as? [NSNumber] {
            downloadedMessageIds = Set(ids.map { $0.intValue })
        }

        if let arr = root["activeDownloads"] as? [[String: Any]] {
            var map: [Int: ActiveDownloadState] = [:]
            for d in arr {
                guard let id = (d["messageId"] as? NSNumber)?.intValue else { continue }
                map[id] = ActiveDownloadState(
                    progress: (d["progress"] as? NSNumber)?.intValue ?? 0,
                    speed: d["speed"] as? String ?? "",
                    isPaused: d["isPaused"] as? Bool ?? false
                )
            }
            activeDownloads = map
        }

        if let arr = root["transfers"] as? [[String: Any]] {
            transferTasks = arr.map { d in
                TransferTaskModel(
                    id: d["id"] as? String ?? UUID().uuidString,
                    name: d["name"] as? String ?? "",
                    sizeFormatted: d["sizeFormatted"] as? String ?? "",
                    type: d["type"] as? String ?? "download",
                    status: d["status"] as? String ?? "pending",
                    progress: (d["progress"] as? NSNumber)?.intValue ?? 0,
                    speed: d["speed"] as? String ?? "",
                    error: d["error"] as? String ?? "",
                    messageId: (d["messageId"] as? NSNumber)?.intValue
                )
            }
        }

        if let arr = root["channels"] as? [[String: Any]] {
            detectedChannels = arr.map { d in
                TelegramChannelModel(
                    id: d["id"] as? String ?? "",
                    title: d["title"] as? String ?? "",
                    username: d["username"] as? String ?? "",
                    isCurrent: d["isCurrent"] as? Bool ?? false
                )
            }
        }

        if let v = root["isScanningChannels"] as? Bool { isScanningChannels = v }
        if let v = root["isLoading"] as? Bool { isLoading = v }
        if let s = root["cacheStats"] as? [String: Any] {
            cacheStats = CacheStatsModel(
                count: (s["count"] as? NSNumber)?.intValue ?? 0,
                sizeMB: s["sizeMB"] as? String ?? "0"
            )
        }
        if let v = (root["freeableCount"] as? NSNumber)?.intValue { freeableCount = v }
        if let v = root["isScanningFreeable"] as? Bool { isScanningFreeable = v }
        if let v = root["isFreeingUp"] as? Bool { isFreeingUp = v }
        if let v = root["cleanupMessage"] as? String { cleanupMessage = stripEmojis(v) }
        if let v = root["authStep"] as? String, let step = AuthStep(rawValue: v) { authStep = step }
        if let v = root["authLoading"] as? Bool { authLoading = v }
        if let v = root["statusMessage"] as? String { settingsStatusMessage = stripEmojis(v) }
    }

    // MARK: Thumbnails & previews

    func saveThumbnail(messageId: Int, base64: String) {
        guard let data = Data(base64Encoded: base64) else { return }
        let dir = Self.cachesSubdirectory("thumbnails")
        let url = dir.appendingPathComponent("\(messageId).jpg")
        try? data.write(to: url, options: .atomic)
        thumbCache.removeObject(forKey: NSNumber(value: messageId))
        thumbnailVersion += 1
    }

    func thumbnail(for messageId: Int) -> UIImage? {
        let key = NSNumber(value: messageId)
        if let img = thumbCache.object(forKey: key) { return img }
        let url = Self.cachesSubdirectory("thumbnails").appendingPathComponent("\(messageId).jpg")
        guard let data = try? Data(contentsOf: url), let img = UIImage(data: data) else { return nil }
        thumbCache.setObject(img, forKey: key)
        return img
    }

    func registerPreview(messageId: Int, fileURL: URL) {
        previewFileURLs[messageId] = fileURL
    }

    nonisolated static func cachesSubdirectory(_ name: String) -> URL {
        let base = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask)[0]
        let dir = base.appendingPathComponent(name, isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir
    }

    // MARK: Toast

    func showToast(_ message: String, icon: String = "info.circle.fill") {
        let clean = stripEmojis(message)
        guard !clean.isEmpty else { return }
        toastMessage = clean
        toastIcon = icon
        toastTask?.cancel()
        toastTask = Task { [weak self] in
            try? await Task.sleep(nanoseconds: 2_800_000_000)
            if !Task.isCancelled {
                self?.toastMessage = nil
            }
        }
    }

    // MARK: Derived

    var totalStorageFormatted: String {
        let total = files.reduce(0.0) { $0 + $1.size }
        return Self.formatBytes(total)
    }

    var cleanChannelTitle: String {
        let raw = (config.channelTitle.isEmpty ? config.channelId : config.channelTitle)
            .trimmingCharacters(in: .whitespaces)
        if raw.isEmpty { return "Chọn kênh" }
        if raw.range(of: "^-?\\d+$", options: .regularExpression) != nil { return "Chọn kênh" }
        let simplified = raw
            .replacingOccurrences(of: "\\[.*?\\]", with: "", options: .regularExpression)
            .trimmingCharacters(in: .whitespaces)
        return simplified.isEmpty ? raw : simplified
    }

    var activeTransfersCount: Int {
        transferTasks.filter { $0.isActive }.count
    }

    var activeDownloadProgress: Int? {
        guard let running = transferTasks.first(where: { $0.isDownload && $0.status == "running" }) else { return nil }
        return running.progress
    }

    func file(for id: Int) -> CloudFileItem? {
        files.first { $0.messageId == id }
    }

    func displayedFiles(isRecentOnly: Bool) -> [CloudFileItem] {
        var result = files
        if isRecentOnly {
            result.sort { $0.date > $1.date }
            return Array(result.prefix(40))
        }

        let query = searchQuery.trimmingCharacters(in: .whitespaces).lowercased()

        if selectedCategory == .all && query.isEmpty {
            if currentFolder == "/" {
                result = result.filter { $0.folder.isEmpty || $0.folder == "/" }
            } else {
                result = result.filter { $0.folder == currentFolder }
            }
        }

        if selectedCategory == .starred {
            result = result.filter { $0.isStarred }
        } else if selectedCategory != .all {
            result = result.filter { $0.category == selectedCategory.rawValue }
        }

        if !query.isEmpty {
            result = result.filter {
                $0.name.lowercased().contains(query)
                    || $0.fileExtension.lowercased().contains(query)
                    || $0.caption.lowercased().contains(query)
            }
        }

        switch sortOption {
        case .dateDesc: result.sort { $0.date > $1.date }
        case .dateAsc: result.sort { $0.date < $1.date }
        case .nameAsc: result.sort { $0.name.localizedCompare($1.name) == .orderedAscending }
        case .sizeDesc: result.sort { $0.size > $1.size }
        }
        return result
    }

    nonisolated static func formatBytes(_ bytes: Double) -> String {
        guard bytes > 0 else { return "0 B" }
        let units = ["B", "KB", "MB", "GB", "TB"]
        let i = min(Int(log(bytes) / log(1024)), units.count - 1)
        let value = bytes / pow(1024, Double(i))
        let rounded = (value * 10).rounded() / 10
        let text = rounded == rounded.rounded() ? String(Int(rounded)) : String(rounded)
        return "\(text) \(units[i])"
    }

    // MARK: Actions -> JS engine

    func refreshFiles() { sendCommand("refresh") }

    func uploadLocalFiles(urls: [URL]) {
        var items: [[String: Any]] = []
        let uploadsDir = Self.cachesSubdirectory("uploads")
        for url in urls {
            let scoped = url.startAccessingSecurityScopedResource()
            defer { if scoped { url.stopAccessingSecurityScopedResource() } }
            let dest = uploadsDir.appendingPathComponent("\(UUID().uuidString)_\(url.lastPathComponent)")
            do {
                if FileManager.default.fileExists(atPath: dest.path) {
                    try FileManager.default.removeItem(at: dest)
                }
                try FileManager.default.copyItem(at: url, to: dest)
                items.append(Self.uploadDescriptor(path: dest.path, name: url.lastPathComponent))
            } catch {
                showToast("Không thể đọc tệp \(url.lastPathComponent)", icon: "exclamationmark.triangle.fill")
            }
        }
        if !items.isEmpty { sendCommand("upload", args: ["files": items, "folder": currentFolder]) }
    }

    func uploadPreparedFiles(_ entries: [(path: String, name: String)]) {
        let items = entries.map { Self.uploadDescriptor(path: $0.path, name: $0.name) }
        if !items.isEmpty { sendCommand("upload", args: ["files": items, "folder": currentFolder]) }
    }

    private static func uploadDescriptor(path: String, name: String) -> [String: Any] {
        let ext = (name as NSString).pathExtension
        let mime = UTType(filenameExtension: ext)?.preferredMIMEType ?? "application/octet-stream"
        return ["path": path, "name": name, "mimeType": mime]
    }

    func downloadFile(_ file: CloudFileItem) { sendCommand("download", args: ["messageId": file.messageId]) }
    func pauseDownload(_ messageId: Int) { sendCommand("pause", args: ["messageId": messageId]) }
    func resumeDownload(_ messageId: Int) { sendCommand("resume", args: ["messageId": messageId]) }
    func cancelDownload(_ messageId: Int) { sendCommand("cancel", args: ["messageId": messageId]) }
    func shareFile(_ file: CloudFileItem) { sendCommand("share", args: ["messageId": file.messageId]) }
    func preparePreview(_ file: CloudFileItem) { sendCommand("preview", args: ["messageId": file.messageId]) }
    func toggleStar(_ file: CloudFileItem) { sendCommand("toggleStar", args: ["messageId": file.messageId]) }
    func deleteFiles(_ ids: [Int]) { sendCommand("delete", args: ["messageIds": ids]) }
    func createFolder(name: String) { sendCommand("createFolder", args: ["name": name]) }
    func clearCompletedTasks() { sendCommand("clearCompleted") }
    func removeTask(_ id: String) { sendCommand("removeTask", args: ["id": id]) }

    func saveConfig(apiId: String, apiHash: String, channelId: String, channelTitle: String) {
        sendCommand("saveConfig", args: [
            "apiId": apiId, "apiHash": apiHash, "channelId": channelId, "channelTitle": channelTitle
        ])
    }

    func switchChannel(_ channel: TelegramChannelModel) {
        sendCommand("switchChannel", args: ["id": channel.id, "title": channel.title])
    }

    func scanChannels() { sendCommand("scanChannels") }
    func sendLoginCode(apiId: String, apiHash: String, phone: String) {
        sendCommand("sendCode", args: ["apiId": apiId, "apiHash": apiHash, "phone": phone])
    }
    func verifyLoginCode(code: String, password: String) {
        sendCommand("verifyCode", args: ["code": code, "password": password])
    }
    func logout() { sendCommand("logout") }
    func clearCache() { sendCommand("clearCache") }
    func refreshCacheStats() { sendCommand("refreshCacheStats") }
    func scanFreeablePhotos() { sendCommand("scanFreeable") }
    func freeUpDeviceStorage() { sendCommand("freeUp") }
    func exportBackup() { sendCommand("exportBackup") }
    func copyConfig() { sendCommand("copyConfig") }

    func restoreBackup(from url: URL) {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        guard let text = try? String(contentsOf: url, encoding: .utf8) else {
            showToast("Không đọc được tệp sao lưu", icon: "exclamationmark.triangle.fill")
            return
        }
        sendCommand("restoreBackup", args: ["text": text])
    }
}

// MARK: - Capacitor plugin (JS -> Swift)

@objc(NativeBridge)
public class NativeBridge: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "NativeBridge"
    public let jsName = "NativeBridge"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "engineReady", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "syncState", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "cacheThumbnail", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "presentShareSheet", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "previewReady", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "showToast", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "copyToClipboard", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "exportBackupFile", returnType: CAPPluginReturnPromise)
    ]

    @objc func engineReady(_ call: CAPPluginCall) {
        DispatchQueue.main.async {
            CloudDriveStore.shared.engineDidBecomeReady()
            call.resolve(["success": true])
        }
    }

    @objc func syncState(_ call: CAPPluginCall) {
        let json = call.getString("json") ?? ""
        DispatchQueue.main.async {
            CloudDriveStore.shared.applyState(jsonString: json)
            call.resolve()
        }
    }

    @objc func cacheThumbnail(_ call: CAPPluginCall) {
        guard let id = call.getInt("messageId"), let b64 = call.getString("base64") else {
            call.reject("Thiếu tham số")
            return
        }
        DispatchQueue.main.async {
            CloudDriveStore.shared.saveThumbnail(messageId: id, base64: b64)
            call.resolve()
        }
    }

    @objc func presentShareSheet(_ call: CAPPluginCall) {
        guard let uri = call.getString("fileUri") else {
            call.reject("Thiếu đường dẫn tệp")
            return
        }
        DispatchQueue.main.async {
            let url: URL
            if let parsed = URL(string: uri), parsed.isFileURL {
                url = parsed
            } else {
                url = URL(fileURLWithPath: uri)
            }
            Self.presentActivity(items: [url])
            call.resolve(["success": true])
        }
    }

    @objc func previewReady(_ call: CAPPluginCall) {
        guard let id = call.getInt("messageId"), let uri = call.getString("fileUri") else {
            call.reject("Thiếu tham số")
            return
        }
        DispatchQueue.main.async {
            let url: URL
            if let parsed = URL(string: uri), parsed.isFileURL {
                url = parsed
            } else {
                url = URL(fileURLWithPath: uri)
            }
            CloudDriveStore.shared.registerPreview(messageId: id, fileURL: url)
            call.resolve()
        }
    }

    @objc func showToast(_ call: CAPPluginCall) {
        let message = call.getString("message") ?? ""
        let icon = call.getString("icon") ?? "info.circle.fill"
        DispatchQueue.main.async {
            CloudDriveStore.shared.showToast(message, icon: icon)
            call.resolve()
        }
    }

    @objc func copyToClipboard(_ call: CAPPluginCall) {
        let text = call.getString("text") ?? ""
        DispatchQueue.main.async {
            UIPasteboard.general.string = text
            call.resolve()
        }
    }

    @objc func exportBackupFile(_ call: CAPPluginCall) {
        guard let name = call.getString("fileName"), let json = call.getString("json") else {
            call.reject("Thiếu dữ liệu sao lưu")
            return
        }
        DispatchQueue.main.async {
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(name)
            do {
                try json.write(to: url, atomically: true, encoding: .utf8)
                Self.presentActivity(items: [url])
                call.resolve(["success": true])
            } catch {
                call.reject("Không thể tạo tệp sao lưu")
            }
        }
    }

    static func presentActivity(items: [Any]) {
        guard let top = UIApplication.topMostViewController() else { return }
        let vc = UIActivityViewController(activityItems: items, applicationActivities: nil)
        if let popover = vc.popoverPresentationController {
            popover.sourceView = top.view
            popover.sourceRect = CGRect(x: top.view.bounds.midX, y: top.view.bounds.maxY - 80, width: 1, height: 1)
            popover.permittedArrowDirections = []
        }
        top.present(vc, animated: true)
    }
}
