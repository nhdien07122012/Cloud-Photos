import ActivityKit
import WidgetKit
import SwiftUI

/**
 * CloudPhotosDownloadWidget - Giao diện Live Activity cho Màn hình khóa (Lock Screen) và Dynamic Island
 * Thiết kế chuẩn phong cách Apple Dark Glass UI với thanh tiến trình gradient và thông số trực tiếp.
 */
struct CloudPhotosDownloadWidget: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: DownloadActivityAttributes.self) { context in
            // ==========================================
            // Giao diện trên Màn hình khóa (Lock Screen Banner)
            // ==========================================
            VStack(alignment: .leading, spacing: 10) {
                // Hàng 1: Tiêu đề ứng dụng & Trạng thái / Tốc độ
                HStack(alignment: .center) {
                    HStack(spacing: 6) {
                        ZStack {
                            Circle()
                                .fill(LinearGradient(
                                    colors: [Color.blue.opacity(0.8), Color.indigo.opacity(0.8)],
                                    startPoint: .topLeading,
                                    endPoint: .bottomTrailing
                                ))
                                .frame(width: 22, height: 22)

                            Image(systemName: context.state.isCompleted ? "checkmark" : "icloud.and.arrow.down.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundColor(.white)
                        }

                        Text("Cloud Drive")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(.white)

                        if !context.attributes.fileCategory.isEmpty {
                            Text(context.attributes.fileCategory.uppercased())
                                .font(.system(size: 9, weight: .heavy))
                                .foregroundColor(.cyan)
                                .padding(.horizontal, 5)
                                .padding(.vertical, 1.5)
                                .background(Color.cyan.opacity(0.18))
                                .cornerRadius(4)
                        }
                    }

                    Spacer()

                    // Huy hiệu tốc độ tải hoặc hoàn tất
                    if context.state.isCompleted {
                        HStack(spacing: 3) {
                            Image(systemName: "checkmark.circle.fill")
                                .font(.system(size: 11))
                            Text("Đã tải xong")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.green)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.green.opacity(0.15))
                        .cornerRadius(12)
                    } else if context.state.isError {
                        HStack(spacing: 3) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.system(size: 11))
                            Text("Lỗi tải")
                                .font(.system(size: 11, weight: .bold))
                        }
                        .foregroundColor(.red)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.red.opacity(0.15))
                        .cornerRadius(12)
                    } else {
                        HStack(spacing: 4) {
                            Circle()
                                .fill(Color.blue)
                                .frame(width: 6, height: 6)

                            Text(context.state.speed.isEmpty ? "Đang tải..." : context.state.speed)
                                .font(.system(size: 11, weight: .semibold, design: .monospaced))
                                .foregroundColor(.blue)
                        }
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(Color.blue.opacity(0.15))
                        .cornerRadius(12)
                    }
                }

                // Hàng 2: Tên tệp tin
                Text(context.attributes.fileName)
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(.white)
                    .lineLimit(1)
                    .truncationMode(.middle)

                // Hàng 3: Thanh tiến trình Gradient động
                GeometryReader { geometry in
                    ZStack(alignment: .leading) {
                        // Nền thanh ray (Track)
                        Capsule()
                            .fill(Color.white.opacity(0.12))
                            .frame(height: 7)

                        // Vệt chạy tiến trình (Fill)
                        let fillWidth = max(7, geometry.size.width * CGFloat(min(1.0, max(0.0, context.state.progress))))
                        Capsule()
                            .fill(LinearGradient(
                                colors: context.state.isCompleted
                                    ? [Color.green, Color.mint]
                                    : [Color.blue, Color.indigo, Color.purple],
                                startPoint: .leading,
                                endPoint: .trailing
                            ))
                            .frame(width: fillWidth, height: 7)

                        // Điểm sáng đầu mũi tiến trình (Leading Glow Head)
                        if !context.state.isCompleted && context.state.progress > 0.03 && context.state.progress < 0.98 {
                            Circle()
                                .fill(Color.white)
                                .frame(width: 9, height: 9)
                                .shadow(color: Color.blue, radius: 4, x: 0, y: 0)
                                .offset(x: fillWidth - 5)
                        }
                    }
                }
                .frame(height: 7)

                // Hàng 4: Dung lượng chi tiết và Phần trăm
                HStack {
                    Text(context.state.downloadedFormatted.isEmpty
                         ? context.attributes.fileSizeFormatted
                         : context.state.downloadedFormatted)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundColor(.gray)

                    Spacer()

                    Text("\(context.state.percent)%")
                        .font(.system(size: 12, weight: .bold, design: .monospaced))
                        .foregroundColor(context.state.isCompleted ? .green : .blue)
                }
            }
            .padding(14)
            .background(Color(red: 0.11, green: 0.11, blue: 0.13).opacity(0.96))
            .cornerRadius(20)

        } dynamicIsland: { context in
            // ==========================================
            // Giao diện trên Đảo động (Dynamic Island)
            // ==========================================
            DynamicIsland {
                // Giao diện khi nhấn giữ mở rộng (Expanded)
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 4) {
                        Image(systemName: context.state.isCompleted ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                            .font(.system(size: 18))
                            .foregroundColor(context.state.isCompleted ? .green : .blue)

                        VStack(alignment: .leading, spacing: 1) {
                            Text("Cloud Drive")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundColor(.gray)
                            Text("\(context.state.percent)%")
                                .font(.system(size: 13, weight: .bold, design: .monospaced))
                                .foregroundColor(.white)
                        }
                    }
                }

                DynamicIslandExpandedRegion(.trailing) {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text(context.state.speed.isEmpty ? "Đang tải" : context.state.speed)
                            .font(.system(size: 11, weight: .bold, design: .monospaced))
                            .foregroundColor(context.state.isCompleted ? .green : .cyan)

                        Text(context.attributes.fileSizeFormatted)
                            .font(.system(size: 10))
                            .foregroundColor(.gray)
                    }
                }

                DynamicIslandExpandedRegion(.bottom) {
                    VStack(alignment: .leading, spacing: 6) {
                        Text(context.attributes.fileName)
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(.white)
                            .lineLimit(1)
                            .truncationMode(.middle)

                        ProgressView(value: context.state.progress)
                            .progressViewStyle(.linear)
                            .tint(context.state.isCompleted ? Color.green : Color.blue)
                    }
                    .padding(.top, 4)
                }
            } compactLeading: {
                // Thu gọn bên trái (Compact Leading)
                Image(systemName: context.state.isCompleted ? "checkmark" : "arrow.down")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(context.state.isCompleted ? .green : .blue)
            } compactTrailing: {
                // Thu gọn bên phải (Compact Trailing)
                Text("\(context.state.percent)%")
                    .font(.system(size: 11, weight: .bold, design: .monospaced))
                    .foregroundColor(context.state.isCompleted ? .green : .blue)
            } minimal: {
                // Chế độ siêu nhỏ (Minimal)
                Image(systemName: context.state.isCompleted ? "checkmark.circle.fill" : "arrow.down.circle.fill")
                    .font(.system(size: 11))
                    .foregroundColor(context.state.isCompleted ? .green : .blue)
            }
        }
    }
}
