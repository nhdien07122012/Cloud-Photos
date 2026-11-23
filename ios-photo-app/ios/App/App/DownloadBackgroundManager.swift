import Foundation
import UIKit
import ActivityKit
import UserNotifications

/**
 * DownloadBackgroundManager - Quản lý tác vụ chạy nền iOS và Live Activity (ActivityKit / Dynamic Island)
 * Đảm bảo ứng dụng tiếp tục tải khi người dùng thoát app và hiển thị tiến trình trực tiếp trên Màn hình khóa.
 */
@objc(DownloadBackgroundManager)
public class DownloadBackgroundManager: NSObject {
    @objc public static let shared = DownloadBackgroundManager()

    private var bgTaskId: UIBackgroundTaskIdentifier = .invalid
    private var activeActivities: [String: Any] = [:] // taskId -> Activity<DownloadActivityAttributes>
    private var lastUpdateTimes: [String: Double] = [:]

    private override init() {
        super.init()
        requestNotificationPermissions()
    }

    private func requestNotificationPermissions() {
        UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { granted, error in
            if let error = error {
                print("[DownloadBackgroundManager] Lỗi cấp quyền thông báo:", error.localizedDescription)
            }
        }
    }

    /**
     * Bắt đầu một phiên tải tệp: Kích hoạt chạy ngầm (Background Task) và tạo Live Activity
     */
    @objc public func startDownload(
        taskId: String,
        fileName: String,
        fileSizeFormatted: String,
        fileCategory: String
    ) -> [String: Any] {
        // 1. Kích hoạt iOS Background Task để duy trì kết nối mạng và WKWebView khi thoát app
        if bgTaskId == .invalid {
            bgTaskId = UIApplication.shared.beginBackgroundTask(withName: "CloudDriveDownloadTask") { [weak self] in
                guard let self = self else { return }
                print("[DownloadBackgroundManager] Hết thời gian nền được cấp bởi iOS")
                if self.bgTaskId != .invalid {
                    UIApplication.shared.endBackgroundTask(self.bgTaskId)
                    self.bgTaskId = .invalid
                }
            }
            print("[DownloadBackgroundManager] Đã đăng ký tác vụ chạy nền, thời gian khả dụng:", UIApplication.shared.backgroundTimeRemaining)
        }

        // 2. Kích hoạt Live Activity nếu thiết bị hỗ trợ (iOS 16.1+)
        if #available(iOS 16.1, *) {
            guard ActivityAuthorizationInfo().areActivitiesEnabled else {
                let msg = "Cần bật 'Hoạt động trực tiếp' (Live Activities) trong Cài đặt iPhone > CloudPhotos"
                print("[DownloadBackgroundManager] WARNING:", msg)
                return ["success": false, "error": msg]
            }

            let attributes = DownloadActivityAttributes(
                fileName: fileName,
                fileSizeFormatted: fileSizeFormatted,
                fileCategory: fileCategory
            )

            let initialState = DownloadActivityAttributes.ContentState(
                progress: 0.0,
                percent: 0,
                speed: "Đang kết nối...",
                downloadedFormatted: "0 B / \(fileSizeFormatted)",
                isCompleted: false,
                isError: false,
                statusMessage: "Đang tải xuống..."
            )

            do {
                if #available(iOS 16.2, *) {
                    let activity = try Activity.request(
                        attributes: attributes,
                        content: .init(state: initialState, staleDate: nil)
                    )
                    activeActivities[taskId] = activity
                    lastUpdateTimes[taskId] = Date().timeIntervalSince1970
                    print("[DownloadBackgroundManager] Đã tạo Live Activity thành công (iOS 16.2+), ID:", activity.id)
                } else {
                    let activity = try Activity.request(
                        attributes: attributes,
                        contentState: initialState,
                        pushType: nil
                    )
                    activeActivities[taskId] = activity
                    lastUpdateTimes[taskId] = Date().timeIntervalSince1970
                    print("[DownloadBackgroundManager] Đã tạo Live Activity thành công (iOS 16.1), ID:", activity.id)
                }
                return ["success": true]
            } catch {
                print("[DownloadBackgroundManager] Không thể tạo Live Activity:", error.localizedDescription)
                return ["success": false, "error": error.localizedDescription]
            }
        }
        return ["success": false, "error": "Thiết bị iOS < 16.1 không hỗ trợ Live Activities"]
    }

    /**
     * Cập nhật tiến trình tải xuống thời gian thực lên Live Activity và Dynamic Island
     */
    @objc public func updateProgress(
        taskId: String,
        progress: Double,
        speed: String,
        downloadedFormatted: String,
        statusMessage: String
    ) {
        let now = Date().timeIntervalSince1970
        // Giới hạn tần suất cập nhật tối đa 2.5 lần/giây để tránh áp lực ActivityKit
        if let last = lastUpdateTimes[taskId], (now - last) < 0.35 && progress < 1.0 {
            return
        }
        lastUpdateTimes[taskId] = now

        if #available(iOS 16.2, *),
           let activity = activeActivities[taskId] as? Activity<DownloadActivityAttributes> {
            let percent = min(100, max(0, Int(progress * 100)))
            let state = DownloadActivityAttributes.ContentState(
                progress: progress,
                percent: percent,
                speed: speed,
                downloadedFormatted: downloadedFormatted,
                isCompleted: progress >= 1.0,
                isError: false,
                statusMessage: statusMessage
            )

            Task {
                await activity.update(.init(state: state, staleDate: nil))
            }
        }
    }

    /**
     * Kết thúc phiên tải: Cập nhật hoàn tất Live Activity, đóng chạy ngầm và gửi thông báo nếu đang ở chế độ nền
     */
    @objc public func endDownload(
        taskId: String,
        fileName: String,
        isCompleted: Bool,
        isError: Bool,
        statusMessage: String
    ) {
        // 1. Cập nhật và kết thúc Live Activity
        if #available(iOS 16.2, *),
           let activity = activeActivities[taskId] as? Activity<DownloadActivityAttributes> {
            let finalState = DownloadActivityAttributes.ContentState(
                progress: isCompleted ? 1.0 : 0.0,
                percent: isCompleted ? 100 : 0,
                speed: isCompleted ? "Hoàn tất" : "Lỗi",
                downloadedFormatted: isCompleted ? "100%" : "",
                isCompleted: isCompleted,
                isError: isError,
                statusMessage: statusMessage
            )

            Task {
                // Giữ Live Activity hiển thị trạng thái hoàn tất thêm 3.5 giây rồi tự đóng
                await activity.end(
                    .init(state: finalState, staleDate: nil),
                    dismissalPolicy: .after(Date().addingTimeInterval(3.5))
                )
            }
            activeActivities.removeValue(forKey: taskId)
            lastUpdateTimes.removeValue(forKey: taskId)
        }

        // 2. Gửi thông báo đẩy cục bộ (Local Notification) nếu người dùng đang thoát app
        if UIApplication.shared.applicationState != .active {
            let content = UNMutableNotificationContent()
            content.title = isCompleted ? "✅ Tải tệp hoàn tất" : "⚠️ Lỗi tải tệp"
            content.body = isCompleted
                ? "Tệp \"\(fileName)\" đã được lưu an toàn vào Cloud app."
                : "Không thể tải \"\(fileName)\": \(statusMessage)"
            content.sound = .default

            let request = UNNotificationRequest(
                identifier: "download-\(UUID().uuidString)",
                content: content,
                trigger: nil
            )
            UNUserNotificationCenter.current().add(request, withCompletionHandler: nil)
        }

        // 3. Đóng tác vụ chạy ngầm nếu không còn file nào đang tải
        if activeActivities.isEmpty && bgTaskId != .invalid {
            UIApplication.shared.endBackgroundTask(bgTaskId)
            bgTaskId = .invalid
            print("[DownloadBackgroundManager] Đã đóng Background Task sau khi tải xong toàn bộ tệp")
        }
    }

    @objc public func isLiveActivitySupported() -> Bool {
        if #available(iOS 16.2, *) {
            return ActivityAuthorizationInfo().areActivitiesEnabled
        }
        return false
    }
}
