import SwiftUI

struct CreateFolderSheet: View {
    @ObservedObject private var store = CloudDriveStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var name = ""

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    TextField("Tên thư mục", text: $name)
                        .autocorrectionDisabled()
                } footer: {
                    Text("Thư mục giúp bạn sắp xếp tệp trong ứng dụng.")
                }
            }
            .navigationTitle("Thư mục mới")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Hủy") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Tạo") {
                        let trimmed = name.trimmingCharacters(in: .whitespaces)
                        guard !trimmed.isEmpty else { return }
                        store.createFolder(name: trimmed)
                        dismiss()
                    }
                    .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
        }
        .presentationDetents([.medium])
    }
}

struct ChannelSwitcherSheet: View {
    @ObservedObject private var store = CloudDriveStore.shared
    @Environment(\.dismiss) private var dismiss
    @State private var manualChannel = ""

    var body: some View {
        NavigationStack {
            List {
                Section {
                    HStack(spacing: 12) {
                        Image(systemName: "megaphone.fill")
                            .foregroundStyle(Color.blue)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Kênh hiện tại")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(store.cleanChannelTitle)
                                .font(.subheadline.weight(.semibold))
                        }
                    }
                }

                Section("Kênh Telegram của bạn") {
                    if store.isScanningChannels {
                        HStack {
                            ProgressView()
                            Text("Đang quét danh sách Kênh...")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                    } else if store.detectedChannels.isEmpty {
                        Text(store.config.isLoggedIn
                             ? "Chưa có danh sách. Chạm Quét để tải."
                             : "Vào Cài đặt để đăng nhập MTProto trước.")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    } else {
                        ForEach(store.detectedChannels) { channel in
                            Button {
                                store.switchChannel(channel)
                                dismiss()
                            } label: {
                                HStack(spacing: 12) {
                                    Image(systemName: "megaphone")
                                        .foregroundStyle(Color.blue)
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(channel.title)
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
                            }
                        }
                    }
                }

                Section("Nhập tên Kênh thủ công") {
                    TextField("Tên Kênh, @username hoặc ID", text: $manualChannel)
                        .textInputAutocapitalization(.never)
                        .autocorrectionDisabled()
                    Button {
                        let value = manualChannel.trimmingCharacters(in: .whitespaces)
                        guard !value.isEmpty else { return }
                        store.saveConfig(
                            apiId: store.config.apiId,
                            apiHash: store.config.apiHash,
                            channelId: value,
                            channelTitle: value
                        )
                        dismiss()
                    } label: {
                        Label("Dùng Kênh này", systemImage: "checkmark")
                    }
                    .disabled(manualChannel.trimmingCharacters(in: .whitespaces).isEmpty)
                }
            }
            .navigationTitle("Đổi kênh lưu trữ")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Đóng") { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Quét") { store.scanChannels() }
                        .disabled(store.isScanningChannels || !store.config.isLoggedIn)
                }
            }
            .onAppear {
                if store.config.isLoggedIn && store.detectedChannels.isEmpty {
                    store.scanChannels()
                }
            }
        }
        .presentationDetents([.large])
    }
}
