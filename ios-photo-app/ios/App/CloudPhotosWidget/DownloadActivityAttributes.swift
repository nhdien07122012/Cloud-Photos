import ActivityKit
import Foundation

/**
 * Thuộc tính và trạng thái dữ liệu thời gian thực của Live Activity tải tệp
 * Dùng chung giữa Ứng dụng chính (CloudPhotos) và Widget Extension (CloudPhotosWidget)
 */
public struct DownloadActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Tiến trình tải từ 0.0 đến 1.0 (phục vụ thanh bar và vòng tròn tiến trình)
        public var progress: Double
        /// Phần trăm số nguyên từ 0 đến 100
        public var percent: Int
        /// Tốc độ truyền tải dạng chuỗi (ví dụ: "18.5 MB/s")
        public var speed: String
        /// Dung lượng đã tải / Tổng dung lượng (ví dụ: "45.2 MB / 78.9 MB")
        public var downloadedFormatted: String
        /// Đã hoàn tất tải xuống hay chưa
        public var isCompleted: Bool
        /// Có phát sinh lỗi hay không
        public var isError: Bool
        /// Thông điệp trạng thái (ví dụ: "Đang tải xuống...", "Đã lưu vào Cloud app")
        public var statusMessage: String

        public init(
            progress: Double,
            percent: Int,
            speed: String,
            downloadedFormatted: String,
            isCompleted: Bool = false,
            isError: Bool = false,
            statusMessage: String = "Đang tải xuống..."
        ) {
            self.progress = progress
            self.percent = percent
            self.speed = speed
            self.downloadedFormatted = downloadedFormatted
            self.isCompleted = isCompleted
            self.isError = isError
            self.statusMessage = statusMessage
        }
    }

    /// Tên tệp tin đang tải (ví dụ: "Swiftgram_13.2_全功能.ipa")
    public var fileName: String
    /// Dung lượng định dạng tệp (ví dụ: "78.9 MB")
    public var fileSizeFormatted: String
    /// Định dạng tệp / Loại tệp (ví dụ: "ipa", "video", "archive", "document")
    public var fileCategory: String

    public init(fileName: String, fileSizeFormatted: String, fileCategory: String = "app") {
        self.fileName = fileName
        self.fileSizeFormatted = fileSizeFormatted
        self.fileCategory = fileCategory
    }
}
