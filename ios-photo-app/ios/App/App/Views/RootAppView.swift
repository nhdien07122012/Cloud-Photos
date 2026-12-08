import SwiftUI
import PhotosUI
import UniformTypeIdentifiers

/// Imports a picked photo/video as a real file copied into Caches/uploads/<uuid>/<name>.
struct PickedFile: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .item) { received in
            let dir = CloudDriveStore.cachesSubdirectory("uploads")
                .appendingPathComponent(UUID().uuidString, isDirectory: true)
            try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
            let dest = dir.appendingPathComponent(received.file.lastPathComponent)
            if FileManager.default.fileExists(atPath: dest.path) {
                try FileManager.default.removeItem(at: dest)
            }
            try FileManager.default.copyItem(at: received.file, to: dest)
            return PickedFile(url: dest)
        }
    }
}

struct RootAppView: View {
    @ObservedObject private var store = CloudDriveStore.shared

    var body: some View {
        TabView(selection: $store.selectedTab) {
            Tab(AppTab.drive.title, systemImage: AppTab.drive.symbolName, value: AppTab.drive) {
                NavigationStack {
                    DriveFilesView(isRecentOnly: false)
                }
            }

            Tab(AppTab.recent.title, systemImage: AppTab.recent.symbolName, value: AppTab.recent) {
                NavigationStack {
                    DriveFilesView(isRecentOnly: true)
                }
            }

            Tab(AppTab.transfers.title, systemImage: AppTab.transfers.symbolName, value: AppTab.transfers) {
                NavigationStack {
                    TransfersView()
                }
            }
            .badge(store.activeTransfersCount)

            Tab(AppTab.settings.title, systemImage: AppTab.settings.symbolName, value: AppTab.settings) {
                NavigationStack {
                    SettingsView()
                }
            }
        }
        .overlay(alignment: .top) {
            toastBanner
        }
        .animation(.spring(response: 0.35, dampingFraction: 0.85), value: store.toastMessage)
        .preferredColorScheme(store.themePreference.colorScheme)
        .sheet(item: $store.detailRoute) { route in
            FileDetailView(fileId: route.id)
                .preferredColorScheme(store.themePreference.colorScheme)
        }
        .sheet(isPresented: $store.showCreateFolderSheet) {
            CreateFolderSheet()
                .preferredColorScheme(store.themePreference.colorScheme)
        }
        .sheet(isPresented: $store.showChannelSwitcherSheet) {
            ChannelSwitcherSheet()
                .preferredColorScheme(store.themePreference.colorScheme)
        }
    }

    @ViewBuilder
    private var toastBanner: some View {
        if let message = store.toastMessage {
            HStack(spacing: 8) {
                Image(systemName: store.toastIcon)
                    .font(.subheadline.weight(.semibold))
                Text(message)
                    .font(.footnote.weight(.semibold))
                    .lineLimit(2)
                    .multilineTextAlignment(.leading)
            }
            .padding(.horizontal, 16)
            .padding(.vertical, 10)
            .liquidGlassCapsule()
            .padding(.top, 8)
            .padding(.horizontal, 20)
            .transition(.move(edge: .top).combined(with: .opacity))
        }
    }
}
