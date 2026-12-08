import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

// MARK: - Shared small components

struct FileThumbView: View {
    let file: CloudFileItem
    let size: CGFloat
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        let radius = size * 0.22
        ZStack {
            RoundedRectangle(cornerRadius: radius, style: .continuous)
                .fill(file.accentColor.opacity(0.16))
            if let image = store.thumbnail(for: file.messageId) {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(width: size, height: size)
                    .clipShape(RoundedRectangle(cornerRadius: radius, style: .continuous))
            } else {
                Image(systemName: file.sfSymbolName)
                    .font(.system(size: size * 0.42, weight: .semibold))
                    .foregroundStyle(file.accentColor)
            }
        }
        .frame(width: size, height: size)
    }
}

struct FileStatusControl: View {
    let file: CloudFileItem
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        if let dl = store.activeDownloads[file.messageId] {
            let tint: Color = dl.isPaused ? Color.orange : Color.blue
            Button {
                if dl.isPaused {
                    store.resumeDownload(file.messageId)
                } else {
                    store.pauseDownload(file.messageId)
                }
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: dl.isPaused ? "play.fill" : "pause.fill")
                    Text("\(dl.progress)%")
                }
                .font(.caption.weight(.bold).monospacedDigit())
                .foregroundStyle(tint)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(tint.opacity(0.16)))
            }
            .buttonStyle(.plain)
        } else if store.downloadedMessageIds.contains(file.messageId) {
            HStack(spacing: 10) {
                Image(systemName: "checkmark.circle.fill")
                    .foregroundStyle(Color.green)
                Button {
                    store.shareFile(file)
                } label: {
                    Image(systemName: file.isSideloadable ? "arrow.down.app.fill" : "square.and.arrow.up")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(Color.blue)
                }
                .buttonStyle(.plain)
            }
        } else {
            Button {
                store.downloadFile(file)
            } label: {
                Image(systemName: "arrow.down.circle")
                    .font(.title3)
                    .foregroundStyle(Color.blue)
            }
            .buttonStyle(.plain)
        }
    }
}

private struct OptionalSearchModifier: ViewModifier {
    let enabled: Bool
    @Binding var text: String

    @ViewBuilder
    func body(content: Content) -> some View {
        if enabled {
            content.searchable(text: $text, prompt: "Tìm tệp, đuôi mở rộng...")
        } else {
            content
        }
    }
}

// MARK: - Drive / Recent screen

struct DriveFilesView: View {
    let isRecentOnly: Bool
    @ObservedObject private var store = CloudDriveStore.shared

    @State private var showUploadDialog = false
    @State private var showFileImporter = false
    @State private var showPhotosPicker = false
    @State private var photoItems: [PhotosPickerItem] = []
    @State private var showDeleteConfirm = false
    @State private var pendingDeleteIds: [Int] = []

    var body: some View {
        let files = store.displayedFiles(isRecentOnly: isRecentOnly)
        ScrollView {
            VStack(spacing: 14) {
                summaryCard

                if !isRecentOnly {
                    if store.currentFolder != "/" {
                        breadcrumbBar
                    }
                    categoryPills
                    if showFolders {
                        foldersSection
                    }
                }

                if store.isLoading && store.files.isEmpty {
                    loadingState
                } else if files.isEmpty {
                    emptyState
                } else if store.viewMode == .list || isRecentOnly {
                    listSection(files)
                } else {
                    gridSection(files)
                }
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .refreshable {
            store.refreshFiles()
            try? await Task.sleep(nanoseconds: 900_000_000)
        }
        .navigationTitle(isRecentOnly ? "Gần đây" : "Tệp")
        .navigationBarTitleDisplayMode(.inline)
        .modifier(OptionalSearchModifier(enabled: !isRecentOnly, text: $store.searchQuery))
        .toolbar { toolbarContent }
        .safeAreaInset(edge: .bottom) {
            if store.isSelectionMode && !store.selectedFileIds.isEmpty {
                selectionBar
            }
        }
        .confirmationDialog("Tải lên Kênh Telegram", isPresented: $showUploadDialog, titleVisibility: .visible) {
            Button("Chọn tệp từ ứng dụng Tệp") { showFileImporter = true }
            Button("Chọn ảnh và video từ Thư viện") { showPhotosPicker = true }
            Button("Hủy", role: .cancel) {}
        }
        .fileImporter(
            isPresented: $showFileImporter,
            allowedContentTypes: [UTType.item],
            allowsMultipleSelection: true
        ) { result in
            if case .success(let urls) = result {
                store.uploadLocalFiles(urls: urls)
            }
        }
        .photosPicker(
            isPresented: $showPhotosPicker,
            selection: $photoItems,
            maxSelectionCount: 30,
            matching: .any(of: [.images, .videos])
        )
        .onChange(of: photoItems) { _, newItems in
            guard !newItems.isEmpty else { return }
            let items = newItems
            photoItems = []
            Task { await importPhotoItems(items) }
        }
        .confirmationDialog(
            "Xóa vĩnh viễn \(pendingDeleteIds.count) tệp khỏi Kênh Telegram?",
            isPresented: $showDeleteConfirm,
            titleVisibility: .visible
        ) {
            Button("Xóa", role: .destructive) {
                store.deleteFiles(pendingDeleteIds)
                pendingDeleteIds = []
                store.selectedFileIds = []
                store.isSelectionMode = false
            }
            Button("Hủy", role: .cancel) { pendingDeleteIds = [] }
        }
    }

    // MARK: Toolbar

    @ToolbarContentBuilder
    private var toolbarContent: some ToolbarContent {
        if store.isSelectionMode {
            ToolbarItem(placement: .topBarLeading) {
                Button("Hủy") { exitSelection() }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Xong") { exitSelection() }
            }
        } else {
            ToolbarItemGroup(placement: .topBarLeading) {
                Button {
                    store.showChannelSwitcherSheet = true
                } label: {
                    Image(systemName: "megaphone.fill")
                }
                Button {
                    store.refreshFiles()
                } label: {
                    Image(systemName: "arrow.clockwise")
                }
            }
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        store.viewMode = (store.viewMode == .list) ? .grid : .list
                    } label: {
                        Label(
                            store.viewMode == .list ? "Dạng lưới" : "Dạng danh sách",
                            systemImage: store.viewMode == .list ? "square.grid.2x2" : "list.bullet"
                        )
                    }
                    Menu("Sắp xếp", systemImage: "arrow.up.arrow.down") {
                        Picker("Sắp xếp", selection: $store.sortOption) {
                            ForEach(SortOption.allCases) { option in
                                Text(option.title).tag(option)
                            }
                        }
                    }
                    Divider()
                    Button {
                        store.showCreateFolderSheet = true
                    } label: {
                        Label("Tạo thư mục mới", systemImage: "folder.badge.plus")
                    }
                    Button {
                        store.isSelectionMode = true
                    } label: {
                        Label("Chọn nhiều tệp", systemImage: "checkmark.circle")
                    }
                    Button {
                        store.showChannelSwitcherSheet = true
                    } label: {
                        Label("Đổi kênh lưu trữ", systemImage: "megaphone")
                    }
                    Button {
                        store.refreshFiles()
                    } label: {
                        Label("Làm mới", systemImage: "arrow.clockwise")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Tải lên") { showUploadDialog = true }
            }
        }
    }

    private func exitSelection() {
        store.isSelectionMode = false
        store.selectedFileIds = []
    }

    // MARK: Sections

    private var summaryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .center) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(store.cleanChannelTitle)
                        .font(.headline)
                        .lineLimit(1)
                    Text("\(store.files.count) tệp · \(store.totalStorageFormatted) đám mây")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                connectionBadge
            }
            if let progress = store.activeDownloadProgress {
                ProgressView(value: Double(progress) / 100.0)
                    .tint(Color.blue)
            }
        }
        .padding(14)
        .driveContentCard()
        .contentShape(Rectangle())
        .onTapGesture { store.selectedTab = .settings }
    }

    private var connectionBadge: some View {
        let connected = store.config.isLoggedIn
        let tint: Color = connected ? Color.green : Color.orange
        return HStack(spacing: 6) {
            Circle().fill(tint).frame(width: 8, height: 8)
            Text(connected ? "Đã kết nối" : "Chưa đăng nhập")
                .font(.caption.weight(.semibold))
                .lineLimit(1)
                .fixedSize()
        }
        .foregroundStyle(tint)
        .padding(.horizontal, 10)
        .padding(.vertical, 6)
        .background(Capsule().fill(tint.opacity(0.15)))
    }

    private var breadcrumbBar: some View {
        HStack(spacing: 8) {
            Button {
                store.currentFolder = "/"
            } label: {
                HStack(spacing: 4) {
                    Image(systemName: "chevron.left")
                    Text("Drive")
                }
                .font(.subheadline.weight(.semibold))
            }
            Text("/")
                .foregroundStyle(.secondary)
            Text(store.currentFolder)
                .font(.subheadline.weight(.semibold))
                .lineLimit(1)
            Spacer()
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .driveContentCard()
    }

    private var categoryPills: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 8) {
                ForEach(FileCategoryFilter.allCases) { cat in
                    let active = store.selectedCategory == cat
                    Button {
                        store.selectedCategory = cat
                    } label: {
                        HStack(spacing: 6) {
                            Image(systemName: cat.symbolName)
                                .font(.caption.weight(.semibold))
                            Text(cat.title)
                                .font(.footnote.weight(.semibold))
                                .lineLimit(1)
                        }
                        .foregroundStyle(active ? Color.white : Color.primary)
                        .padding(.horizontal, 12)
                        .padding(.vertical, 8)
                        .background(
                            Capsule().fill(active ? Color.blue : Color(uiColor: .tertiarySystemFill))
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
        }
    }

    private var showFolders: Bool {
        store.currentFolder == "/"
            && store.selectedCategory == .all
            && store.searchQuery.trimmingCharacters(in: .whitespaces).isEmpty
    }

    private var foldersSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Thư mục")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    store.showCreateFolderSheet = true
                } label: {
                    Label("Thư mục mới", systemImage: "folder.badge.plus")
                        .font(.footnote.weight(.semibold))
                }
            }
            if !store.folders.isEmpty {
                VStack(spacing: 0) {
                    ForEach(store.folders) { folder in
                        Button {
                            store.currentFolder = folder.name
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "folder.fill")
                                    .font(.title3)
                                    .foregroundStyle(Color.blue)
                                    .frame(width: 32)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(folder.name)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)
                                    Text("\(folder.fileCount) tệp · \(folder.totalSizeFormatted)")
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                                Spacer()
                                Image(systemName: "chevron.right")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(.tertiary)
                            }
                            .padding(.horizontal, 14)
                            .padding(.vertical, 10)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if folder.id != store.folders.last?.id {
                            Divider().padding(.leading, 58)
                        }
                    }
                }
                .driveContentCard()
            }
        }
    }

    private var loadingState: some View {
        VStack(spacing: 12) {
            ProgressView()
            Text("Đang tải danh sách tệp từ Telegram...")
                .font(.footnote)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 60)
    }

    private var emptyState: some View {
        ContentUnavailableView(
            "Chưa có tệp nào",
            systemImage: "tray",
            description: Text(store.config.isLoggedIn
                              ? "Chạm Tải lên để thêm tệp vào Kênh Telegram."
                              : "Vào Cài đặt để kết nối tài khoản Telegram.")
        )
        .padding(.top, 30)
    }

    // MARK: List / Grid

    private func listSection(_ files: [CloudFileItem]) -> some View {
        VStack(spacing: 0) {
            ForEach(files) { file in
                FileRowView(file: file, onDelete: { requestDelete([file.messageId]) })
                if file.id != files.last?.id {
                    Divider().padding(.leading, 74)
                }
            }
        }
        .driveContentCard()
    }

    private func gridSection(_ files: [CloudFileItem]) -> some View {
        let columns = [GridItem(.flexible(), spacing: 12), GridItem(.flexible(), spacing: 12)]
        return LazyVGrid(columns: columns, spacing: 12) {
            ForEach(files) { file in
                FileGridCard(file: file, onDelete: { requestDelete([file.messageId]) })
            }
        }
    }

    private func requestDelete(_ ids: [Int]) {
        pendingDeleteIds = ids
        showDeleteConfirm = true
    }

    private var selectionBar: some View {
        LiquidGlassGroup(spacing: 12) {
            HStack(spacing: 12) {
                Button {
                    exitSelection()
                } label: {
                    Text("Hủy")
                        .font(.subheadline.weight(.semibold))
                        .lineLimit(1)
                        .padding(.horizontal, 12)
                }
                .liquidGlassButton()

                Button {
                    requestDelete(Array(store.selectedFileIds))
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "trash")
                        Text("Xóa (\(store.selectedFileIds.count))")
                            .lineLimit(1)
                    }
                    .font(.subheadline.weight(.semibold))
                    .padding(.horizontal, 12)
                }
                .liquidGlassButton(prominent: true, tint: .red)
            }
        }
        .padding(.bottom, 8)
    }

    // MARK: Photo import

    private func importPhotoItems(_ items: [PhotosPickerItem]) async {
        var prepared: [(path: String, name: String)] = []
        for item in items {
            if let picked = try? await item.loadTransferable(type: PickedFile.self) {
                prepared.append((path: picked.url.path, name: picked.url.lastPathComponent))
            }
        }
        if prepared.isEmpty {
            store.showToast("Không thể đọc ảnh hoặc video đã chọn", icon: "exclamationmark.triangle.fill")
        } else {
            store.uploadPreparedFiles(prepared)
        }
    }
}

// MARK: - Row (list)

struct FileRowView: View {
    let file: CloudFileItem
    let onDelete: () -> Void
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        HStack(spacing: 12) {
            if store.isSelectionMode {
                Image(systemName: store.selectedFileIds.contains(file.messageId) ? "checkmark.circle.fill" : "circle")
                    .font(.title3)
                    .foregroundStyle(store.selectedFileIds.contains(file.messageId) ? Color.blue : Color.secondary)
            }
            FileThumbView(file: file, size: 48)
            VStack(alignment: .leading, spacing: 3) {
                Text(file.name)
                    .font(.subheadline.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("\(file.sizeFormatted) · \(file.formattedDate)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Spacer(minLength: 6)
            if !store.isSelectionMode {
                Button {
                    store.toggleStar(file)
                } label: {
                    Image(systemName: file.isStarred ? "star.fill" : "star")
                        .foregroundStyle(file.isStarred ? Color.yellow : Color.secondary)
                }
                .buttonStyle(.plain)
                FileStatusControl(file: file)
            }
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 10)
        .contentShape(Rectangle())
        .onTapGesture {
            if store.isSelectionMode {
                toggleSelection()
            } else {
                store.detailRoute = FileRoute(id: file.messageId)
            }
        }
        .contextMenu {
            FileContextMenu(file: file, onDelete: onDelete)
        }
    }

    private func toggleSelection() {
        if store.selectedFileIds.contains(file.messageId) {
            store.selectedFileIds.remove(file.messageId)
        } else {
            store.selectedFileIds.insert(file.messageId)
        }
    }
}

// MARK: - Card (grid)

struct FileGridCard: View {
    let file: CloudFileItem
    let onDelete: () -> Void
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        VStack(spacing: 10) {
            ZStack(alignment: .topTrailing) {
                FileThumbView(file: file, size: 84)
                    .frame(maxWidth: .infinity)
                if store.isSelectionMode {
                    Image(systemName: store.selectedFileIds.contains(file.messageId) ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(store.selectedFileIds.contains(file.messageId) ? Color.blue : Color.secondary)
                } else {
                    Button {
                        store.toggleStar(file)
                    } label: {
                        Image(systemName: file.isStarred ? "star.fill" : "star")
                            .font(.subheadline)
                            .foregroundStyle(file.isStarred ? Color.yellow : Color.secondary)
                    }
                    .buttonStyle(.plain)
                }
            }
            VStack(spacing: 3) {
                Text(file.name)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text(file.sizeFormatted)
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            if !store.isSelectionMode {
                FileStatusControl(file: file)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity)
        .driveContentCard()
        .contentShape(Rectangle())
        .onTapGesture {
            if store.isSelectionMode {
                if store.selectedFileIds.contains(file.messageId) {
                    store.selectedFileIds.remove(file.messageId)
                } else {
                    store.selectedFileIds.insert(file.messageId)
                }
            } else {
                store.detailRoute = FileRoute(id: file.messageId)
            }
        }
        .contextMenu {
            FileContextMenu(file: file, onDelete: onDelete)
        }
    }
}

struct FileContextMenu: View {
    let file: CloudFileItem
    let onDelete: () -> Void
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        Button {
            store.detailRoute = FileRoute(id: file.messageId)
        } label: {
            Label("Mở", systemImage: "doc.text.magnifyingglass")
        }
        if !store.downloadedMessageIds.contains(file.messageId) && store.activeDownloads[file.messageId] == nil {
            Button {
                store.downloadFile(file)
            } label: {
                Label("Tải vào Cloud app", systemImage: "arrow.down.circle")
            }
        }
        Button {
            store.shareFile(file)
        } label: {
            Label(file.isSideloadable ? "Cài đặt Sideload / Chia sẻ" : "Chia sẻ", systemImage: "square.and.arrow.up")
        }
        Button {
            store.toggleStar(file)
        } label: {
            Label(file.isStarred ? "Bỏ gắn sao" : "Gắn sao", systemImage: file.isStarred ? "star.slash" : "star")
        }
        Button(role: .destructive) {
            onDelete()
        } label: {
            Label("Xóa khỏi Kênh", systemImage: "trash")
        }
    }
}
