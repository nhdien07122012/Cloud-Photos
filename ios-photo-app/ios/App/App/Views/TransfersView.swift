import SwiftUI

struct TransfersView: View {
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                if store.transferTasks.isEmpty {
                    ContentUnavailableView(
                        "Không có tiến trình",
                        systemImage: "arrow.up.arrow.down.circle",
                        description: Text("Các tệp đang tải lên hoặc tải xuống sẽ hiển thị tại đây.")
                    )
                    .padding(.top, 60)
                } else {
                    summaryHeader
                    ForEach(store.transferTasks) { task in
                        TransferRow(task: task)
                    }
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .navigationTitle("Tiến trình")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        store.clearCompletedTasks()
                    } label: {
                        Label("Xóa đã xong", systemImage: "checkmark.circle")
                    }
                    Button {
                        store.refreshFiles()
                    } label: {
                        Label("Làm mới danh sách tệp", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
        }
    }

    private var summaryHeader: some View {
        HStack {
            Text(store.activeTransfersCount > 0
                 ? "Đang xử lý \(store.activeTransfersCount) tệp"
                 : "Tất cả đã hoàn tất")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Spacer()
        }
        .padding(.horizontal, 4)
    }
}

struct TransferRow: View {
    let task: TransferTaskModel
    @ObservedObject private var store = CloudDriveStore.shared

    private var tint: Color {
        switch task.status {
        case "completed": return Color.green
        case "error": return Color.red
        case "paused": return Color.orange
        default: return Color.blue
        }
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(tint.opacity(0.16))
                    Image(systemName: task.isDownload ? "arrow.down.circle.fill" : "arrow.up.circle.fill")
                        .foregroundStyle(tint)
                }
                .frame(width: 38, height: 38)

                VStack(alignment: .leading, spacing: 2) {
                    Text(task.name)
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .truncationMode(.middle)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 6)
                trailingStatus
            }

            if task.status == "running" || task.status == "paused" || task.status == "pending" {
                ProgressView(value: Double(task.progress) / 100.0)
                    .tint(tint)
            }

            if task.status == "error" && !task.error.isEmpty {
                Text(task.error)
                    .font(.caption)
                    .foregroundStyle(Color.red)
                    .lineLimit(2)
            }
        }
        .padding(14)
        .driveContentCard()
    }

    private var subtitle: String {
        var parts: [String] = [task.sizeFormatted, task.isDownload ? "Tải xuống" : "Tải lên"]
        if !task.speed.isEmpty { parts.append(task.speed) }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder
    private var trailingStatus: some View {
        HStack(spacing: 10) {
            switch task.status {
            case "completed":
                Label("Xong", systemImage: "checkmark.circle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.green)
                    .labelStyle(.titleAndIcon)
            case "error":
                Label("Lỗi", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.red)
                    .labelStyle(.titleAndIcon)
            default:
                Text("\(task.progress)%")
                    .font(.caption.weight(.bold).monospacedDigit())
                    .foregroundStyle(tint)
            }

            if task.isDownload, let id = task.messageId, task.status == "running" || task.status == "paused" {
                Button {
                    if task.status == "paused" {
                        store.resumeDownload(id)
                    } else {
                        store.pauseDownload(id)
                    }
                } label: {
                    Image(systemName: task.status == "paused" ? "play.fill" : "pause.fill")
                        .font(.caption.weight(.bold))
                        .foregroundStyle(tint)
                        .frame(width: 28, height: 28)
                        .background(Circle().fill(tint.opacity(0.16)))
                }
                .buttonStyle(.plain)
            }

            Button {
                if task.isDownload, let id = task.messageId {
                    store.cancelDownload(id)
                } else {
                    store.removeTask(task.id)
                }
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(Color.secondary)
                    .frame(width: 28, height: 28)
                    .background(Circle().fill(Color(uiColor: .tertiarySystemFill)))
            }
            .buttonStyle(.plain)
        }
    }
}
