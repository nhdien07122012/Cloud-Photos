import Foundation
import Capacitor

/**
 * LiveActivity - Plugin Capacitor cung cấp cầu nối điều khiển Live Activity và Tác vụ chạy nền iOS
 */
@objc(LiveActivity)
public class LiveActivity: CAPPlugin, CAPBridgedPlugin {
    public let identifier = "LiveActivity"
    public let jsName = "LiveActivity"
    public let pluginMethods: [CAPPluginMethod] = [
        CAPPluginMethod(name: "startActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "updateActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "pauseActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "endActivity", returnType: CAPPluginReturnPromise),
        CAPPluginMethod(name: "isSupported", returnType: CAPPluginReturnPromise)
    ]

    @objc func startActivity(_ call: CAPPluginCall) {
        let taskId = call.getString("taskId") ?? UUID().uuidString
        let fileName = call.getString("fileName") ?? "Đang tải tệp"
        let fileSizeFormatted = call.getString("fileSizeFormatted") ?? ""
        let fileCategory = call.getString("fileCategory") ?? "app"

        DispatchQueue.main.async {
            let res = DownloadBackgroundManager.shared.startDownload(
                taskId: taskId,
                fileName: fileName,
                fileSizeFormatted: fileSizeFormatted,
                fileCategory: fileCategory
            )
            call.resolve([
                "success": res["success"] as? Bool ?? true,
                "error": res["error"] as? String ?? "",
                "taskId": taskId
            ])
        }
    }

    @objc func pauseActivity(_ call: CAPPluginCall) {
        guard let taskId = call.getString("taskId") else {
            call.reject("Thiếu taskId")
            return
        }
        let progress = call.getDouble("progress") ?? 0.0
        let downloadedFormatted = call.getString("downloadedFormatted") ?? ""
        DispatchQueue.main.async {
            DownloadBackgroundManager.shared.updateProgress(
                taskId: taskId,
                progress: progress,
                speed: "Đã tạm dừng",
                downloadedFormatted: downloadedFormatted,
                statusMessage: "Tạm dừng tải"
            )
            call.resolve(["success": true])
        }
    }

    @objc func updateActivity(_ call: CAPPluginCall) {
        guard let taskId = call.getString("taskId") else {
            call.reject("Thiếu taskId")
            return
        }

        let progress = call.getDouble("progress") ?? 0.0
        let speed = call.getString("speed") ?? "Đang tải..."
        let downloadedFormatted = call.getString("downloadedFormatted") ?? ""
        let statusMessage = call.getString("statusMessage") ?? "Đang tải xuống..."

        DispatchQueue.main.async {
            DownloadBackgroundManager.shared.updateProgress(
                taskId: taskId,
                progress: progress,
                speed: speed,
                downloadedFormatted: downloadedFormatted,
                statusMessage: statusMessage
            )
            call.resolve(["success": true])
        }
    }

    @objc func endActivity(_ call: CAPPluginCall) {
        guard let taskId = call.getString("taskId") else {
            call.reject("Thiếu taskId")
            return
        }

        let fileName = call.getString("fileName") ?? "Tệp tin"
        let isCompleted = call.getBool("isCompleted") ?? true
        let isError = call.getBool("isError") ?? false
        let statusMessage = call.getString("statusMessage") ?? (isCompleted ? "Đã lưu vào Cloud app" : "Lỗi")

        DispatchQueue.main.async {
            DownloadBackgroundManager.shared.endDownload(
                taskId: taskId,
                fileName: fileName,
                isCompleted: isCompleted,
                isError: isError,
                statusMessage: statusMessage
            )
            call.resolve(["success": true])
        }
    }

    @objc func isSupported(_ call: CAPPluginCall) {
        let supported = DownloadBackgroundManager.shared.isLiveActivitySupported()
        call.resolve(["supported": supported])
    }
}
