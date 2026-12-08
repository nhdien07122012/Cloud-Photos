import SwiftUI
import AVKit
import QuickLook

struct FileDetailView: View {
    let fileId: Int
    @ObservedObject private var store = CloudDriveStore.shared
    @Environment(\.dismiss) private var dismiss

    @State private var showDeleteConfirm = false
    @State private var quickLookURL: URL?
    @State private var pendingQuickLook = false
    @State private var player: AVPlayer?
    @State private var zoomScale: CGFloat = 1

    var body: some View {
        NavigationStack {
            Group {
                if let file = store.file(for: fileId) {
                    content(for: file)
                } else {
                    ContentUnavailableView("Tệp không còn tồn tại", systemImage: "questionmark.folder")
                }
            }
            .navigationTitle(store.file(for: fileId)?.name ?? "Chi tiết")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { toolbarContent }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        ToolbarItem(placement: .topBarLeading) {
            Button {
                dismiss()
            } label: {
                Image(systemName: "xmark")
            }
        }
        ToolbarItem(placement: .topBarTrailing) {
            Menu {
                if let file = store.file(for: fileId) {
                    Button {
                        store.toggleStar(file)
                    } label: {
                        Label(file.isStarred ? "Bỏ gắn sao" : "Gắn sao", systemImage: file.isStarred ? "star.slash" : "star")
                    }
                    if store.downloadedMessageIds.contains(file.messageId) && !file.isSideloadable {
                        Button {
                            requestQuickLook(file)
                        } label: {
                            Label("Xem trước nhanh", systemImage: "eye")
                        }
                    }
                    Button(role: .destructive) {
                        showDeleteConfirm = true
                    } label: {
                        Label("Xóa khỏi Kênh", systemImage: "trash")
                    }
                }
            } label: {
                Image(systemName: "ellipsis")
            }
        }
        ToolbarItem(placement: .confirmationAction) {
            Button("Chia sẻ") {
                if let file = store.file(for: fileId) {
                    store.shareFile(file)
                }
            }
        }
    }

    // MARK: Content

    @ViewBuilder
    private func content(for file: CloudFileItem) -> some View {
        let isCached = store.downloadedMessageIds.contains(file.messageId)
        ScrollView {
            VStack(spacing: 16) {
                previewSection(for: file, isCached: isCached)
                titleSection(for: file)
                infoCard(for: file, isCached: isCached)
                actionPanel(for: file, isCached: isCached)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .quickLookPreview($quickLookURL)
        .confirmationDialog("Xóa vĩnh viễn tệp này khỏi Kênh Telegram?", isPresented: $showDeleteConfirm, titleVisibility: .visible) {
            Button("Xóa", role: .destructive) {
                store.deleteFiles([file.messageId])
                dismiss()
            }
            Button("Hủy", role: .cancel) {}
        }
        .onAppear {
            if isCached && file.isPreviewableMedia {
                store.preparePreview(file)
            }
            configurePlayer(for: file)
        }
        .onChange(of: isCached) { _, nowCached in
            if nowCached && file.isPreviewableMedia {
                store.preparePreview(file)
            }
        }
        .onChange(of: store.previewFileURLs[file.messageId]) { _, newURL in
            guard let newURL else { return }
            if pendingQuickLook {
                pendingQuickLook = false
                quickLookURL = newURL
            }
            configurePlayer(for: file)
        }
        .onDisappear {
            player?.pause()
        }
    }

    // MARK: Preview

    @ViewBuilder
    private func previewSection(for file: CloudFileItem, isCached: Bool) -> some View {
        let previewURL = store.previewFileURLs[file.messageId]
        if file.category == "image", isCached, let url = previewURL, let image = UIImage(contentsOfFile: url.path) {
            Image(uiImage: image)
                .resizable()
                .scaledToFit()
                .frame(maxWidth: .infinity)
                .frame(maxHeight: 360)
                .scaleEffect(zoomScale)
                .gesture(
                    MagnifyGesture()
                        .onChanged { value in zoomScale = max(1, value.magnification) }
                        .onEnded { _ in withAnimation(.spring) { zoomScale = max(1, min(zoomScale, 4)) } }
                )
                .onTapGesture(count: 2) {
                    withAnimation(.spring) { zoomScale = 1 }
                }
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else if (file.category == "video" || file.category == "audio"), isCached, let player {
            VideoPlayer(player: player)
                .frame(height: file.category == "video" ? 240 : 120)
                .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
        } else {
            FileThumbView(file: file, size: 120)
                .padding(.top, 16)
        }
    }

    private func configurePlayer(for file: CloudFileItem) {
        guard file.category == "video" || file.category == "audio",
              player == nil,
              let url = store.previewFileURLs[file.messageId] else { return }
        player = AVPlayer(url: url)
    }

    private func titleSection(for file: CloudFileItem) -> some View {
        VStack(spacing: 4) {
            Text(file.name)
                .font(.headline)
                .multilineTextAlignment(.center)
                .lineLimit(3)
            Text("\(file.sizeFormatted) · \(file.fileExtension.uppercased())")
                .font(.subheadline)
                .foregroundStyle(Color.blue)
        }
        .frame(maxWidth: .infinity)
    }

    private func infoCard(for file: CloudFileItem, isCached: Bool) -> some View {
        VStack(spacing: 0) {
            infoRow(symbol: "calendar", title: "Ngày tải lên", value: file.formattedDate)
            Divider().padding(.leading, 44)
            infoRow(symbol: "externaldrive.fill", title: "Dung lượng", value: file.sizeFormatted)
            Divider().padding(.leading, 44)
            infoRow(
                symbol: isCached ? "checkmark.icloud.fill" : "icloud.fill",
                title: "Trạng thái",
                value: isCached ? "Đã lưu trong Cloud app" : "Lưu trữ trên Telegram"
            )
            if !file.caption.isEmpty {
                Divider().padding(.leading, 44)
                infoRow(symbol: "text.alignleft", title: "Chú thích", value: stripEmojis(file.caption))
            }
        }
        .driveContentCard()
    }

    private func infoRow(symbol: String, title: String, value: String) -> some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.body)
                .foregroundStyle(.secondary)
                .frame(width: 24)
            Text(title)
                .font(.subheadline)
                .foregroundStyle(.secondary)
            Spacer(minLength: 8)
            Text(value)
                .font(.subheadline.weight(.semibold))
                .multilineTextAlignment(.trailing)
                .lineLimit(2)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
    }

    // MARK: Action panel (flat card + glass action buttons)

    @ViewBuilder
    private func actionPanel(for file: CloudFileItem, isCached: Bool) -> some View {
        if let dl = store.activeDownloads[file.messageId] {
            downloadingPanel(for: file, dl: dl)
        } else if isCached {
            cachedPanel(for: file)
        } else {
            VStack(spacing: 10) {
                Button {
                    store.downloadFile(file)
                } label: {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.down.circle.fill")
                        Text("Tải vào Cloud app (Lưu tạm)")
                            .lineLimit(1)
                    }
                    .font(.subheadline.weight(.semibold))
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .liquidGlassButton(prominent: true, tint: .blue)
                Text("Tệp được lưu tạm trong ứng dụng, không ghi vào bộ nhớ Tệp của thiết bị.")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
    }

    private func downloadingPanel(for file: CloudFileItem, dl: ActiveDownloadState) -> some View {
        let tint: Color = dl.isPaused ? Color.orange : Color.blue
        return VStack(spacing: 12) {
            HStack {
                Label(dl.isPaused ? "Đã tạm dừng tải" : "Đang tải vào Cloud app", systemImage: dl.isPaused ? "pause.circle.fill" : "arrow.down.circle.fill")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(tint)
                Spacer()
                Text("\(dl.progress)%")
                    .font(.subheadline.weight(.bold).monospacedDigit())
                    .foregroundStyle(tint)
            }
            ProgressView(value: Double(dl.progress) / 100.0)
                .tint(tint)
            HStack {
                Text(dl.isPaused ? "Tạm dừng" : "Tốc độ: \(dl.speed.isEmpty ? "Đang đo..." : dl.speed)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                Spacer()
                Text(file.sizeFormatted)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
            }
            LiquidGlassGroup(spacing: 12) {
                HStack(spacing: 12) {
                    if dl.isPaused {
                        Button {
                            store.resumeDownload(file.messageId)
                        } label: {
                            Label("Tiếp tục tải", systemImage: "play.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .liquidGlassButton(prominent: true, tint: .blue)
                    } else {
                        Button {
                            store.pauseDownload(file.messageId)
                        } label: {
                            Label("Tạm dừng tải", systemImage: "pause.fill")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .liquidGlassButton(prominent: true, tint: .orange)
                    }
                    Button {
                        store.cancelDownload(file.messageId)
                    } label: {
                        Label("Hủy", systemImage: "xmark")
                            .font(.subheadline.weight(.semibold))
                    }
                    .liquidGlassButton()
                }
            }
        }
        .padding(14)
        .driveContentCard()
    }

    private func cachedPanel(for file: CloudFileItem) -> some View {
        VStack(spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                Text("Đã lưu trong Cloud app, mở được ngay không cần mạng")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(Color.green)
                    .lineLimit(2)
                Spacer()
            }
            LiquidGlassGroup(spacing: 12) {
                VStack(spacing: 10) {
                    Button {
                        store.shareFile(file)
                    } label: {
                        HStack(spacing: 8) {
                            Image(systemName: file.isSideloadable ? "arrow.down.app.fill" : "square.and.arrow.up")
                            Text(file.isSideloadable ? "Cài đặt Sideload (TrollStore, ESign...)" : "Mở bằng ứng dụng khác / Chia sẻ")
                                .lineLimit(1)
                                .minimumScaleFactor(0.8)
                        }
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                    }
                    .liquidGlassButton(prominent: true, tint: .blue)

                    if !file.isSideloadable && file.category != "archive" {
                        Button {
                            requestQuickLook(file)
                        } label: {
                            Label("Xem trước nhanh", systemImage: "eye")
                                .font(.subheadline.weight(.semibold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 6)
                        }
                        .liquidGlassButton()
                    }
                }
            }
        }
        .padding(14)
        .driveContentCard()
    }

    private func requestQuickLook(_ file: CloudFileItem) {
        if let url = store.previewFileURLs[file.messageId] {
            quickLookURL = url
        } else {
            pendingQuickLook = true
            store.preparePreview(file)
        }
    }
}
