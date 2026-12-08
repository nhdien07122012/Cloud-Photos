import SwiftUI
import UniformTypeIdentifiers

private enum SettingsSection: String, CaseIterable, Identifiable {
    case api
    case login
    case backup

    var id: String { rawValue }

    var title: String {
        switch self {
        case .api: return "Thông số API"
        case .login: return "MTProto"
        case .backup: return "Sao lưu"
        }
    }
}

struct SettingsView: View {
    @ObservedObject private var store = CloudDriveStore.shared

    @State private var section: SettingsSection = .api
    @State private var apiId = ""
    @State private var apiHash = ""
    @State private var channelId = ""
    @State private var channelTitle = ""
    @State private var phone = ""
    @State private var code = ""
    @State private var password = ""

    @State private var showRestoreImporter = false
    @State private var showClearCacheConfirm = false
    @State private var showFreeUpConfirm = false
    @State private var showLogoutConfirm = false

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                Picker("Mục cài đặt", selection: $section) {
                    ForEach(SettingsSection.allCases) { s in
                        Text(s.title).tag(s)
                    }
                }
                .pickerStyle(.segmented)

                if !store.settingsStatusMessage.isEmpty {
                    statusBanner
                }

                switch section {
                case .api: apiSection
                case .login: loginSection
                case .backup: backupSection
                }

                Text("CloudDrive v2.0 · Build 36 · iOS 26 Liquid Glass")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.secondary)
                    .padding(.top, 6)
            }
            .padding(.horizontal, 16)
            .padding(.top, 8)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .navigationTitle("Cài đặt")
        .navigationBarTitleDisplayMode(.inline)
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Menu {
                    Button {
                        showRestoreImporter = true
                    } label: {
                        Label("Khôi phục từ tệp sao lưu", systemImage: "square.and.arrow.down")
                    }
                    Button {
                        store.copyConfig()
                    } label: {
                        Label("Sao chép cấu hình", systemImage: "doc.on.doc")
                    }
                    Button {
                        store.scanChannels()
                    } label: {
                        Label("Quét danh sách Kênh", systemImage: "antenna.radiowaves.left.and.right")
                    }
                    Button(role: .destructive) {
                        showClearCacheConfirm = true
                    } label: {
                        Label("Dọn bộ nhớ đệm", systemImage: "trash")
                    }
                } label: {
                    Image(systemName: "ellipsis")
                }
            }
            ToolbarItem(placement: .confirmationAction) {
                Button("Lưu") { saveConfig() }
            }
        }
        .onAppear {
            loadFromConfig()
            store.refreshCacheStats()
            store.scanFreeablePhotos()
        }
        .onChange(of: store.config) { _, _ in loadFromConfig() }
        .fileImporter(
            isPresented: $showRestoreImporter,
            allowedContentTypes: [UTType.json, UTType.plainText],
            allowsMultipleSelection: false
        ) { result in
            if case .success(let urls) = result, let url = urls.first {
                store.restoreBackup(from: url)
            }
        }
        .confirmationDialog(
            "Xóa bộ nhớ đệm tạm thời trên iPhone? Dữ liệu trên Telegram vẫn an toàn.",
            isPresented: $showClearCacheConfirm,
            titleVisibility: .visible
        ) {
            Button("Dọn dẹp", role: .destructive) { store.clearCache() }
            Button("Hủy", role: .cancel) {}
        }
        .confirmationDialog(
            "Xóa \(store.freeableCount) ảnh đã sao lưu khỏi iPhone? Ảnh vẫn an toàn trên Telegram và nằm trong mục Đã xóa gần đây.",
            isPresented: $showFreeUpConfirm,
            titleVisibility: .visible
        ) {
            Button("Giải phóng", role: .destructive) { store.freeUpDeviceStorage() }
            Button("Hủy", role: .cancel) {}
        }
        .confirmationDialog(
            "Đăng xuất tài khoản Telegram này?",
            isPresented: $showLogoutConfirm,
            titleVisibility: .visible
        ) {
            Button("Đăng xuất", role: .destructive) { store.logout() }
            Button("Hủy", role: .cancel) {}
        }
    }

    // MARK: Helpers

    private func loadFromConfig() {
        apiId = store.config.apiId
        apiHash = store.config.apiHash
        channelId = store.config.channelId
        channelTitle = store.config.channelTitle
        if phone.isEmpty { phone = store.config.phoneNumber }
    }

    private func saveConfig() {
        store.saveConfig(apiId: apiId, apiHash: apiHash, channelId: channelId, channelTitle: channelTitle)
        if !store.config.isLoggedIn && !apiId.isEmpty && !apiHash.isEmpty {
            section = .login
        }
    }

    private var statusBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "info.circle.fill")
                .foregroundStyle(Color.blue)
            Text(store.settingsStatusMessage)
                .font(.footnote.weight(.medium))
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(12)
        .driveContentCard()
    }

    private func field(_ title: String, symbol: String, text: Binding<String>, prompt: String, secure: Bool = false, keyboard: UIKeyboardType = .default) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(title, systemImage: symbol)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(.secondary)
            Group {
                if secure {
                    SecureField(prompt, text: text)
                } else {
                    TextField(prompt, text: text)
                        .keyboardType(keyboard)
                }
            }
            .textInputAutocapitalization(.never)
            .autocorrectionDisabled()
            .padding(12)
            .background(RoundedRectangle(cornerRadius: 10, style: .continuous).fill(Color(uiColor: .tertiarySystemFill)))
        }
    }

    // MARK: API section

    private var apiSection: some View {
        VStack(spacing: 14) {
            if apiId.isEmpty || apiHash.isEmpty {
                HStack(spacing: 10) {
                    Image(systemName: "icloud.and.arrow.down")
                        .foregroundStyle(Color.blue)
                    Text("Đã có tệp sao lưu cấu hình?")
                        .font(.subheadline.weight(.medium))
                    Spacer()
                    Button("Khôi phục") { showRestoreImporter = true }
                        .font(.subheadline.weight(.semibold))
                }
                .padding(14)
                .driveContentCard()
            }

            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 4) {
                    Text("Lấy API ID và API Hash miễn phí tại")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                    Link("my.telegram.org", destination: URL(string: "https://my.telegram.org/")!)
                        .font(.footnote.weight(.semibold))
                }
                field("API ID", symbol: "key.fill", text: $apiId, prompt: "Ví dụ: 28471923", keyboard: .numberPad)
                field("API Hash", symbol: "checkmark.shield.fill", text: $apiHash, prompt: "Chuỗi hash 32 ký tự")
                field("Kênh lưu trữ", symbol: "megaphone.fill", text: $channelId, prompt: "Tên Kênh, @username hoặc ID")
            }
            .padding(14)
            .driveContentCard()

            channelsCard
        }
    }

    private var channelsCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("Kênh Telegram của bạn", systemImage: "megaphone")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Spacer()
                Button {
                    store.scanChannels()
                } label: {
                    if store.isScanningChannels {
                        ProgressView()
                    } else {
                        Label("Quét", systemImage: "arrow.clockwise")
                            .font(.footnote.weight(.semibold))
                    }
                }
                .disabled(store.isScanningChannels || !store.config.isLoggedIn)
            }

            if store.detectedChannels.isEmpty {
                Text(store.config.isLoggedIn
                     ? "Chạm Quét để lấy danh sách Kênh và chuyển Kênh lưu trữ."
                     : "Đăng nhập MTProto để quét danh sách Kênh.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            } else {
                VStack(spacing: 0) {
                    ForEach(store.detectedChannels) { channel in
                        Button {
                            channelId = channel.id
                            channelTitle = channel.title
                            store.switchChannel(channel)
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: "megaphone.fill")
                                    .foregroundStyle(Color.blue)
                                    .frame(width: 26)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(channel.title)
                                        .font(.subheadline.weight(.semibold))
                                        .foregroundStyle(Color.primary)
                                        .lineLimit(1)
                                    if !channel.username.isEmpty {
                                        Text("@\(channel.username)")
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                                Spacer()
                                if channel.isCurrent || channel.id == store.config.channelId {
                                    Image(systemName: "checkmark.circle.fill")
                                        .foregroundStyle(Color.green)
                                }
                            }
                            .padding(.vertical, 8)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        if channel.id != store.detectedChannels.last?.id {
                            Divider().padding(.leading, 38)
                        }
                    }
                }
            }
        }
        .padding(14)
        .driveContentCard()
    }

    // MARK: Login section

    private var loginSection: some View {
        VStack(spacing: 14) {
            if store.config.isLoggedIn {
                VStack(spacing: 12) {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.seal.fill")
                            .font(.title2)
                            .foregroundStyle(Color.green)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Đã kết nối Telegram MTProto")
                                .font(.subheadline.weight(.semibold))
                            Text(store.config.phoneNumber.isEmpty ? "Phiên đăng nhập đang hoạt động" : store.config.phoneNumber)
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        Spacer()
                    }
                    Button(role: .destructive) {
                        showLogoutConfirm = true
                    } label: {
                        Label("Đăng xuất", systemImage: "rectangle.portrait.and.arrow.right")
                            .font(.subheadline.weight(.semibold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 6)
                    }
                    .liquidGlassButton(prominent: true, tint: .red)
                }
                .padding(14)
                .driveContentCard()
            } else {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Đăng nhập tài khoản Telegram để quản lý tệp trong Kênh.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)

                    switch store.authStep {
                    case .phone:
                        field("Số điện thoại", symbol: "phone.fill", text: $phone, prompt: "+84...", keyboard: .phonePad)
                        loginButton(title: "Gửi mã xác thực", symbol: "paperplane.fill") {
                            store.sendLoginCode(apiId: apiId, apiHash: apiHash, phone: phone)
                        }
                    case .code:
                        field("Mã xác thực", symbol: "number", text: $code, prompt: "Mã nhận từ Telegram", keyboard: .numberPad)
                        loginButton(title: "Xác nhận mã", symbol: "checkmark") {
                            store.verifyLoginCode(code: code, password: password)
                        }
                    case .password:
                        field("Mật khẩu 2 lớp", symbol: "lock.fill", text: $password, prompt: "Mật khẩu xác thực 2 lớp", secure: true)
                        loginButton(title: "Xác nhận mật khẩu", symbol: "checkmark") {
                            store.verifyLoginCode(code: code, password: password)
                        }
                    }
                }
                .padding(14)
                .driveContentCard()
            }
        }
    }

    private func loginButton(title: String, symbol: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 8) {
                if store.authLoading {
                    ProgressView()
                } else {
                    Image(systemName: symbol)
                }
                Text(title).lineLimit(1)
            }
            .font(.subheadline.weight(.semibold))
            .frame(maxWidth: .infinity)
            .padding(.vertical, 6)
        }
        .liquidGlassButton(prominent: true, tint: .blue)
        .disabled(store.authLoading)
    }

    // MARK: Backup / system section

    private var backupSection: some View {
        VStack(spacing: 14) {
            VStack(alignment: .leading, spacing: 12) {
                Label("Sao lưu cấu hình", systemImage: "icloud.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                actionRow(title: "Xuất tệp sao lưu (.json)", symbol: "square.and.arrow.up") { store.exportBackup() }
                Divider()
                actionRow(title: "Khôi phục từ tệp sao lưu", symbol: "square.and.arrow.down") { showRestoreImporter = true }
                Divider()
                actionRow(title: "Sao chép cấu hình", symbol: "doc.on.doc") { store.copyConfig() }
            }
            .padding(14)
            .driveContentCard()

            VStack(alignment: .leading, spacing: 12) {
                Label("Bộ nhớ đệm ứng dụng", systemImage: "internaldrive.fill")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack {
                    Text("\(store.cacheStats.count) tệp · \(store.cacheStats.sizeMB) MB")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                }
                actionRow(title: "Dọn dẹp bộ nhớ đệm", symbol: "trash", destructive: true) {
                    showClearCacheConfirm = true
                }
            }
            .padding(14)
            .driveContentCard()

            VStack(alignment: .leading, spacing: 12) {
                Label("Giải phóng dung lượng iPhone", systemImage: "iphone")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                HStack {
                    Text("\(store.freeableCount) ảnh đã sao lưu có thể xóa khỏi máy")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    if store.isScanningFreeable {
                        ProgressView()
                    }
                }
                actionRow(title: "Quét lại", symbol: "arrow.clockwise") { store.scanFreeablePhotos() }
                Divider()
                actionRow(title: "Giải phóng bộ nhớ", symbol: "sparkles", destructive: true) {
                    showFreeUpConfirm = true
                }
                .disabled(store.freeableCount == 0 || store.isFreeingUp)
                if !store.cleanupMessage.isEmpty {
                    Text(store.cleanupMessage)
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .padding(14)
            .driveContentCard()

            VStack(alignment: .leading, spacing: 12) {
                Label("Giao diện", systemImage: "circle.lefthalf.filled")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                Picker("Giao diện", selection: $store.themePreference) {
                    ForEach(ThemePreference.allCases) { pref in
                        Text(pref.title).tag(pref)
                    }
                }
                .pickerStyle(.segmented)
            }
            .padding(14)
            .driveContentCard()
        }
    }

    private func actionRow(title: String, symbol: String, destructive: Bool = false, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: 12) {
                Image(systemName: symbol)
                    .frame(width: 24)
                Text(title)
                    .font(.subheadline.weight(.medium))
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.tertiary)
            }
            .foregroundStyle(destructive ? Color.red : Color.blue)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}
