# 📝 Nhật Ký Thay Đổi (Changelog) - Cloud-Photos / CloudDrive

Toàn bộ các phiên bản cập nhật, mã bản dựng (build number), chi tiết kỹ thuật và lệnh hoàn tác (rollback) của dự án Cloud-Photos / CloudDrive.

---

## [v2.0 (Build 36)] - 2026-12-09
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Thiết kế lại toàn bộ giao diện ứng dụng sang Native SwiftUI Liquid Glass chuẩn Apple iOS 26+ (giữ nguyên 100% chức năng & phiên đăng nhập MTProto / bộ nhớ đệm IndexedDB)**:
     - **Kiến trúc Engine Headless + SwiftUI Native**:
       + `RootContainerViewController` hiển thị lớp giao diện SwiftUI `RootAppView` toàn màn hình và giữ engine Capacitor/GramJS chạy ngầm phía sau thông qua `NativeBridgePlugin` + `CloudDriveStore`, bảo toàn 100% session MTProto, cache offline IndexedDB, tải đa luồng có tạm dừng/tiếp tục/hủy, chia sẻ/cài đặt Sideload, sao lưu/khôi phục iCloud JSON, dọn bộ nhớ iPhone và Live Activity.
     - **4 Nguyên tắc Liquid Glass chuẩn Apple iOS 26+**:
       + **Menu Bar đáy native `TabView` + `Tab(..., systemImage:, value:)`**: 4 tab (`Tệp`, `Gần đây`, `Tiến trình`, `Cài đặt`) kích hoạt hiệu ứng giọt thấu kính quang học gốc iOS 26; `ScrollView` trải xuống dưới vùng an toàn đáy (`.padding(.bottom, 24)`) để nội dung trượt và khúc xạ trực tiếp qua thanh tab nổi.
       + **Thanh điều hướng `NavigationStack` + `.toolbar`**: Phân tách rõ `.topBarLeading`, `Menu` gom chức năng phụ ở `.topBarTrailing`, và nút hành động chính ở `.confirmationAction` (`Tải lên`, `Chia sẻ`, `Lưu`, `Xong`).
       + **Phân tầng vật liệu — Không lồng kính trong kính**: Chỉ dùng Liquid Glass cho điều khiển nổi (`TabView`, `.toolbar`, Toast banner nổi, `.liquidGlassButton(...)`, `LiquidGlassGroup`), các thẻ nội dung trong `ScrollView` dùng `driveContentCard()` tối phẳng sắc nét.
       + **100% SF Symbols, 0 emoji** trên toàn bộ giao diện SwiftUI và thông báo native.
     - **Helper `LiquidGlassStyle.swift`**: Tích hợp `LiquidGlassGroup`, `.liquidGlassSurface`, `.liquidGlassCapsule`, `.liquidGlassCircle`, `.liquidGlassButton` dùng `#if compiler(>=6.2)` + `if #available(iOS 26.0, *)` kèm fallback tương thích mượt từ iOS 18–25.
  2. **Bộ App Icon 3 biến thể chuẩn iOS 18+ / iOS 26 (`AppIcon.appiconset`)**:
     - `AppIcon-Light.png` (`1024x1024`, `RGB` không kênh alpha).
     - `AppIcon-Dark.png` (`1024x1024`, `RGBA` nền trong suốt).
     - `AppIcon-Tinted.png` (`1024x1024`, `RGBA` mặt nạ đơn sắc xám-trắng trên nền trong suốt).
     - Biên dịch sạch qua `Assets.car`, xóa bỏ cấu hình icon cũ trong `Info.plist`.
  3. **Nâng cấp CI/CD lên Xcode 26 SDK (`macos-15`) & Deployment Target iOS 18.0 / Swift 5.10**:
     - Tự động chọn `/Applications/Xcode_26*.app` và kiểm tra iOS SDK `26.x` trước khi build `.ipa`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/Theme/LiquidGlassStyle.swift`: Tạo tầng helper Liquid Glass chuẩn iOS 26+ & fallback iOS 18–25.
  - `ios-photo-app/ios/App/App/Models/CloudDriveModels.swift`: Tạo model Swift ánh xạ dữ liệu Drive, Transfer, Channel, Config.
  - `ios-photo-app/ios/App/App/Bridge/NativeBridgePlugin.swift` & `RootContainerViewController.swift`: Cầu nối 2 chiều giữa JS engine và SwiftUI.
  - `ios-photo-app/ios/App/App/Views/*.swift`: Toàn bộ màn hình SwiftUI (`RootAppView`, `DriveFilesView`, `TransfersView`, `FileDetailView`, `SettingsView`, `AuxiliarySheets`).
  - `ios-photo-app/ios/App/App/SceneDelegate.swift`, `AppDelegate.swift`, `DownloadBackgroundManager.swift`, `Info.plist`: Khởi chạy `RootContainerViewController`, đăng ký `NativeBridge`, gỡ emoji thông báo, gỡ icon cũ trong `Info.plist`.
  - `ios-photo-app/src/services/nativeBridge.ts`, `src/services/shareService.ts`, `src/App.tsx`: Đồng bộ state headless, thumbnail, preview file, và Native Share Sheet lên SwiftUI.
  - `ios-photo-app/scripts/generate_icons.py` & `ios-photo-app/ios/App/App/Assets.xcassets/AppIcon.appiconset/`: Bộ 3 App Icon mới Light/Dark/Tinted.
  - `ios-photo-app/setup-widget-project.cjs` & `.github/workflows/build-ipa.yml`: Cấu hình Xcode 26 SDK, `IPHONEOS_DEPLOYMENT_TARGET = 18.0`, `SWIFT_VERSION = 5.10`, Build 36.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 35)] - 2026-11-23
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Bổ sung tính năng Tạm dừng (Pause ⏸️), Tiếp tục (Resume ▶️) và Hủy (Cancel ✕) tiến trình đang tải**:
     - **Giải pháp kỹ thuật tải nối tiếp thông minh (Resumable Chunk Session)**:
       + Khởi tạo cơ chế quản lý phiên tải `ActiveDownloadSession` bên trong `telegramDriveService.ts`.
       + Toàn bộ các khối dữ liệu 512KB (`Api.upload.GetFile`) đã tải về thành công trước khi người dùng bấm Tạm dừng đều được lưu giữ nguyên vẹn trong bộ nhớ đệm phiên.
       + Khi người dùng bấm **Tiếp tục (Resume ▶️)**, 6 luồng tải song song sẽ tự động quét và chỉ tải nốt các khối dữ liệu còn thiếu (`if (session.chunks[i]) continue`), thanh tiến trình tiếp tục chạy ngay từ số % đã tạm dừng (ví dụ: từ 43% -> 44% -> ... -> 100%) mà không bị tải lại từ đầu, tiết kiệm 100% dữ liệu di động và thời gian chờ đợi.
     - **Giao diện trực quan trên toàn bộ ứng dụng**:
       + **Trong Trình xem tệp (`FileViewer.tsx`)**:
         * Khi đang tải: Hiển thị nút **"Tạm dừng tải ⏸️"** (nền màu hổ phách/amber) và nút **"Hủy ✕"**.
         * Khi đã tạm dừng: Thẻ tiến trình đổi sang tông màu cảnh báo hổ phách với tiêu đề `"⏸️ Đã tạm dừng tải (43%)"`, hiển thị nút nổi bật **"Tiếp tục tải ▶️"** và nút **"Hủy ✕"**.
         * Thanh công cụ ở đáy (Bottom Bar): Nút % tiến trình có thể bấm trực tiếp để chuyển đổi qua lại giữa Tạm dừng `[⏸️ 43%]` và Tiếp tục `[▶️ 43%]`.
       + **Trong Bảng tiến trình truyền tệp (`TransfersModal.tsx`)**:
         * Bổ sung nút bấm Tạm dừng `[⏸️]` cho các tác vụ đang tải và nút Tiếp tục `[▶️]` cho các tác vụ đang tạm dừng.
       + **Trong Danh sách tệp (`FileList.tsx`)**:
         * Huy hiệu tiến trình trên từng thẻ tệp tự động hiển thị nhãn `"43% Tạm dừng"` với màu hổ phách khi tác vụ được tạm dừng.
  2. **Khắc phục triệt để lỗi Live Activity không hiển thị khi thoát app**:
     - **Nguyên nhân cốt lõi**:
       + Trước đây tạo 2 file `DownloadActivityAttributes.swift` độc lập ở 2 thư mục `App/` và `CloudPhotosWidget/`. Trong trình biên dịch Swift, hai file này thuộc 2 Swift Module khác nhau (`App` vs `CloudPhotosWidget`), dẫn đến Swift Type Mangling khác nhau (`App.DownloadActivityAttributes` != `CloudPhotosWidget.DownloadActivityAttributes`). Khi `Activity.request` được gọi từ App, iOS SpringBoard không tìm thấy Widget Extension nào khớp thuộc tính và từ chối khởi chạy.
     - **Khắc phục**:
       + Gộp chung một file `App/DownloadActivityAttributes.swift` duy nhất và thêm file reference vào cả 2 Target Membership (`App` và `CloudPhotosWidget`).
       + Chuẩn hóa identifier của Capacitor Plugin thành `"LiveActivity"` đồng nhất giữa Swift và TypeScript.
       + Bổ sung kiểm tra và thông báo rõ ràng cho người dùng nếu "Hoạt động trực tiếp" (Live Activities) bị tắt trong mục **Cài đặt iPhone > CloudPhotos**.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/telegramDriveService.ts`: Bổ sung `pauseTelegramDownload`, `cancelTelegramDownload`, `DownloadPausedError`, `DownloadCancelledError` và quản lý phiên chunk.
  - `ios-photo-app/src/types/index.ts`: Bổ sung trạng thái `"paused"` trong `TransferTask`.
  - `ios-photo-app/src/components/FileViewer.tsx`: Thêm nút Tạm dừng, Tiếp tục, Hủy trong thẻ tiến trình và Bottom Toolbar.
  - `ios-photo-app/src/components/TransfersModal.tsx`: Thêm nút Tạm dừng và Tiếp tục trên từng mục tải.
  - `ios-photo-app/src/components/FileList.tsx`: Cập nhật hiển thị trạng thái tạm dừng trên thẻ tệp.
  - `ios-photo-app/src/App.tsx`: Xử lý `handlePauseDownload`, `handleResumeDownload`, `handleCancelDownload`.
  - `ios-photo-app/src/services/liveActivityService.ts`: Thêm `pauseDownloadLiveActivity`.
  - `ios-photo-app/ios/App/App/LiveActivityPlugin.swift`: Cập nhật `@objc(LiveActivity)` và phương thức `pauseActivity`.
  - `ios-photo-app/ios/App/App/DownloadBackgroundManager.swift`: Bổ sung ghi log chi tiết lỗi Live Activities.
  - `ios-photo-app/setup-widget-project.cjs`: Đồng bộ Target Membership dùng chung `App/DownloadActivityAttributes.swift`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Hiển thị Build 35.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 34)] - 2026-11-23
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Tích hợp iOS Live Activity & Dynamic Island theo dõi tiến trình tải tệp thời gian thực**:
     - **Vấn đề trước đây**: Khi người dùng bắt đầu tải một tệp tin lớn (như file `.ipa` 80MB - 1GB+) và chuyển sang ứng dụng khác hoặc khóa màn hình, iOS sẽ đóng băng tiến trình WKWebView / JavaScript, khiến việc tải bị ngắt quãng hoặc người dùng không thể biết tiến độ còn bao nhiêu.
     - **Giải pháp Live Activity (ActivityKit) chuẩn phong cách Apple Dark Glass UI**:
       + **Thiết kế banner Màn hình khóa (Lock Screen)**: Lấy cảm hứng từ giao diện thẻ của Uber (đúng theo hình ảnh người dùng cung cấp). Bao gồm:
         * Icon đám mây đồng bộ kèm nhãn danh mục tệp (`IPA`, `VIDEO`, `DOCUMENT`).
         * Tên tệp tin cắt gọn đẹp mắt giữa chuỗi (`truncationMode: .middle`).
         * Thanh tiến trình gradient màu chuyển tiếp sống động (`LinearGradient(blue -> indigo -> purple)` khi đang tải và `green -> mint` khi hoàn tất).
         * Điểm sáng đầu mũi tiến trình (Leading Glow Head) di chuyển mượt mà theo tỷ lệ % hoàn thành.
         * Tốc độ tải trực tiếp (MB/s hoặc KB/s), dung lượng đã tải / tổng dung lượng, và % tiến trình.
       + **Hỗ trợ toàn diện Đảo Động (Dynamic Island)**:
         * Chế độ **Thu gọn (Compact)**: Hiển thị icon mũi tên tải xuống ở bên trái và số % tải ở bên phải viền camera.
         * Chế độ **Siêu nhỏ (Minimal)**: Icon tải động khi có nhiều tác vụ cùng hoạt động.
         * Chế độ **Mở rộng (Expanded)**: Khi người dùng nhấn giữ Dynamic Island, giao diện hiển thị đầy đủ tên tệp, thanh tiến trình, tốc độ tải và nút trạng thái.
  2. **Duy trì tác vụ tải chạy ngầm (iOS Background Task)**:
     - Tích hợp `UIApplication.shared.beginBackgroundTask` vào `DownloadBackgroundManager.swift`.
     - Ngăn ngừa hệ điều hành iOS đưa WebView vào trạng thái "Sleep" khi người dùng vuốt về màn hình Home hoặc mở app khác.
     - Nhờ tốc độ tải nhanh của Build 32 (10-25 MB/s), các tệp 80MB - 200MB sẽ hoàn tất trong 3-8 giây ngay trong nền.
  3. **Thông báo cục bộ khi hoàn tất tải ngầm (Local Notifications)**:
     - Tự động kiểm tra `UIApplication.shared.applicationState != .active`.
     - Khi tải xong trong chế độ nền, phát thông báo đẩy: `✅ Tải tệp hoàn tất: Tệp "..." đã được lưu an toàn vào Cloud app` kèm âm thanh thông báo chuẩn iOS.
  4. **Kiến trúc Native Extension & An toàn dự phòng**:
     - Tạo riêng Widget Extension `CloudPhotosWidget` độc lập với App chính để tuân thủ kiến trúc ActivityKit của Apple.
     - Cơ chế fallback an toàn: Thiết bị iOS < 16.2 hoặc Web/Desktop sẽ tự động bỏ qua Live Activity mà không phát sinh bất kỳ lỗi nào.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/CloudPhotosWidget/DownloadActivityAttributes.swift`: Cấu trúc dữ liệu chia sẻ `ActivityAttributes` và `ContentState`.
  - `ios-photo-app/ios/App/CloudPhotosWidget/CloudPhotosWidget.swift`: Giao diện SwiftUI cho Lock Screen & Dynamic Island.
  - `ios-photo-app/ios/App/CloudPhotosWidget/CloudPhotosWidgetBundle.swift`: Entry point `@main` cho Widget Extension.
  - `ios-photo-app/ios/App/CloudPhotosWidget/Info.plist`: Khai báo `com.apple.widgetkit-extension`.
  - `ios-photo-app/ios/App/App/DownloadActivityAttributes.swift`: Bản sao thuộc tính bên trong App Target.
  - `ios-photo-app/ios/App/App/DownloadBackgroundManager.swift`: Quản lý `UIBackgroundTaskIdentifier`, `Activity<DownloadActivityAttributes>`, và `UNUserNotificationCenter`.
  - `ios-photo-app/ios/App/App/LiveActivityPlugin.swift`: Capacitor Native Plugin điều khiển Live Activity.
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Đăng ký `LiveActivityPlugin` vào Capacitor Bridge.
  - `ios-photo-app/ios/App/App/Info.plist`: Bổ sung `NSSupportsLiveActivities` và `NSSupportsLiveActivitiesFrequentUpdates`.
  - `ios-photo-app/src/services/liveActivityService.ts`: Dịch vụ TypeScript điều phối Live Activity với throttle 3 lần/giây.
  - `ios-photo-app/src/App.tsx`: Tích hợp vòng đời Live Activity vào `handleDownloadFileToApp`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Hiển thị Build 34.
  - `ios-photo-app/setup-widget-project.cjs`: Tự động cấu hình Target Dependency và Settings trong `project.pbxproj`.
  - `.github/workflows/build-ipa.yml`: Tự động build widget extension và đóng gói vào `PlugIns/`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 33)] - 2026-11-23
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Phát triển tính năng Chia sẻ & Cài đặt qua ứng dụng Sideload / Chứng chỉ (TrollStore, ESign, Scarlet, Feather, AltStore, SideStore...)**:
     - **Nguyên nhân trước đây chỉ thấy tùy chọn "Lưu vào Tệp"**:
       + Trước đây tính năng chia sẻ trong `FileViewer` sử dụng Web Share API (`navigator.share({ files: [blob] })`) chạy bên trong WKWebView.
       + Trình duyệt WKWebView của iOS coi Blob web là dữ liệu chia sẻ web tạm thời, không có định danh tài liệu thực (Document UTI) trên đĩa hệ thống.
       + Do đó, hệ điều hành iOS chỉ hiển thị các tác vụ web cơ bản như AirDrop và "Lưu vào Tệp", hoàn toàn không kích hoạt các ứng dụng Document Handler của bên thứ 3.
     - **Giải pháp toàn diện với Bộ kết nối tệp Native iOS (Native Document Sharing)**:
       + **Tích hợp `@capacitor/filesystem` & `@capacitor/share` chuẩn native**: Khi người dùng chia sẻ tệp, dữ liệu nhị phân tải về sẽ được trích xuất an toàn thành tệp tin thực trên hệ thống tệp iOS (`Directory.Cache`) với đúng tên và phần mở rộng `.ipa` (hoặc `.zip`, `.pdf`, v.v.).
       + **Xử lý tệp lớn không giật lag (Chunked Base64 Streaming)**: Tự động chia các tệp dung lượng lớn (80MB - 1GB+) thành các khối nhỏ 5MB để truyền qua Bridge mà không làm tràn bộ nhớ hay đứng màn hình.
       + **Khai báo chuẩn iOS Uniform Type Identifiers (UTI) trong `Info.plist`**: Khai báo `com.apple.itunes.ipa` cho các định dạng `.ipa` và `.tipa` (kế thừa `public.data`, `public.archive`, `com.pkware.zip-archive`). Nhờ vậy, khi gọi `Share.share` với `file://.../*.ipa`, hệ điều hành iOS lập tức khớp và hiển thị toàn bộ các ứng dụng Sideload / Ký chứng chỉ đã cài đặt trên máy:
         * **TrollStore** (Cài đặt vĩnh viễn không cần chứng chỉ)
         * **ESign** (Ký chứng chỉ P12 / Mobileprovision)
         * **Scarlet** (Ký và cài đặt trực tiếp)
         * **Feather** (Ký mã nguồn mở hiện đại)
         * **AltStore / SideStore / GBox** (Cài đặt qua Apple ID / Sideload)
         * Cùng các tùy chọn chuẩn: AirDrop, Lưu vào Tệp, Sao chép.
       + **Bật iTunes File Sharing (`UIFileSharingEnabled` & `LSSupportsOpeningDocumentsInPlace`)**: Cho phép người dùng và các ứng dụng bên thứ 3 có thể duyệt trực tiếp thư mục của CloudPhotos ngay trong ứng dụng **Tệp (Files)** của iOS.
       + **Giao diện thân thiện & Nút Cài đặt Sideload nhanh**:
         * Trong `FileList`: Thêm nút chia sẻ / cài đặt nhanh (biểu tượng Tên lửa 🚀 cho file IPA hoặc biểu tượng Share ↗️) ngay trên từng thẻ tệp đã tải xong mà không cần mở vào trình xem.
         * Trong `FileViewer`: Thêm nút nổi bật **"Cài đặt Sideload (TrollStore, ESign, Scarlet...)"** cho các tệp IPA kèm chú thích hướng dẫn trực quan.
- **Chi tiết thay đổi**:
  - `ios-photo-app/package.json`: Bổ sung `@capacitor/filesystem@^8.1.5`.
  - `ios-photo-app/src/services/shareService.ts`: Tạo mới module xử lý chia sẻ native và sideload.
  - `ios-photo-app/src/components/FileViewer.tsx`: Nâng cấp xử lý chia sẻ và nút cài đặt Sideload trực tiếp.
  - `ios-photo-app/src/components/FileList.tsx`: Bổ sung nút chia sẻ & cài đặt Sideload nhanh trên thẻ tệp (cả chế độ Danh sách và Lưới).
  - `ios-photo-app/src/App.tsx`: Kết nối sự kiện `onShareFile` toàn cục.
  - `ios-photo-app/ios/App/App/Info.plist`: Bổ sung `UIFileSharingEnabled`, `LSSupportsOpeningDocumentsInPlace`, `LSApplicationQueriesSchemes`, `UTImportedTypeDeclarations`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị Build 33.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 33.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 32)] - 2026-11-20
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Tăng tốc độ tải tệp vượt bậc từ 200-300 KB/s lên 10-25 MB/s (Tăng 30x - 50x lần)**:
     - **Nguyên nhân tốc độ tải trước đây bị giới hạn ở 200-300 KB/s**:
       + Thư viện GramJS gốc sử dụng cơ chế tải tuần tự đơn luồng (`DirectDownloadIter` / `GenericDownloadIter` với `for await chunk`).
       + Mỗi khối dữ liệu (chunk) chỉ có kích thước 64KB hoặc 128KB.
       + Mỗi khối phải gửi một yêu cầu MTProto `upload.GetFile` từ thiết bị đến máy chủ Telegram (đặt tại Châu Âu / Hà Lan / London), chờ gói tin đi qua cáp quang biển với độ trễ (RTT latency) ~180-220ms, rồi mới gửi yêu cầu khối tiếp theo.
       + Giới hạn vật lý của đơn luồng có độ trễ: $\frac{1 \text{ request}}{0.2 \text{s}} \times 64 \text{ KB} \approx 320 \text{ KB/s}$. Đây là lý do vì sao mạng cáp quang hay 5G rất mạnh nhưng tải file vẫn chỉ loanh quanh 200-300 KB/s.
     - **Giải pháp bứt phá với Bộ tải song song đa luồng (Parallel Multi-Worker Downloader)**:
       + **Nâng chunk size lên mức tối đa của giao thức Telegram MTProto**: Nâng từ 64KB lên `512 KB` (`524,288 bytes` - giới hạn tối đa mà hàm `upload.GetFile` cho phép). Riêng bước này đã tăng lượng dữ liệu tải về mỗi chuyến đi về lên gấp 8 lần.
       + **Đa luồng song song (6 Concurrent Workers)**: Khởi chạy đồng thời 6 luồng tải độc lập song song qua `MTProtoSender` ghép kênh (multiplexed channel).
       + Băng thông lý thuyết: $\frac{6 \text{ luồng} \times 512 \text{ KB}}{0.2 \text{s}} \approx 15.36 \text{ MB/s}$ (thực tế có thể đạt 10 - 25 MB/s tùy chất lượng đường truyền).
       + **Cơ chế tự động chuyển vùng DC (Auto DC Migration)**: Bắt lỗi `FileMigrateError` và tự động điều phối `client.getSender(newDc)` cho toàn bộ các luồng tải mà không bị gián đoạn.
       + **Cơ chế phục hồi lỗi khối (Fault Tolerant Retry)**: Mỗi khối 512KB nếu gặp lỗi mạng chập chờn sẽ được tự động thử lại 3 lần trước khi ném ngoại lệ.
       + **Cơ chế dự phòng an toàn (Safe Fallback)**: Với các tệp dung lượng nhỏ ($\le 512\text{ KB}$) hoặc nếu giao thức song song gặp sự cố bất ngờ, hệ thống tự động chuyển sang `client.downloadMedia` chuẩn để đảm bảo file luôn tải về thành công 100%.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/telegramDriveService.ts`: Triển khai hàm `downloadMediaFast` với kỹ thuật 6 workers song song, chunk 512KB, DC migration handling và fallback an toàn.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp số hiệu bản dựng lên Build 32.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 32.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 31)] - 2026-11-20
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Khắc phục triệt để lỗi xung đột 2 tiến trình tải cùng 1 file (Duplicate Concurrent Downloads)**:
     - **Nguyên nhân cốt lõi**:
       + Trong `FileViewer.tsx`: Hàm `handleDownloadToApp` trước đây vừa gọi `onDownloadToApp(file)` (ủy thác cho `App.tsx`) đồng thời không dừng lại mà tiếp tục tự gọi `downloadTelegramFile()` một lần nữa. Khi người dùng bấm tải từ màn hình xem chi tiết hoặc khi bấm tải ở ngoài danh sách rồi mở file vào xem, 2 kết nối tải độc lập cùng lúc được kích hoạt vào Telegram MTProto.
       + Trong `App.tsx`: Hàm `handleDownloadFileToApp` dùng ID động theo thời gian `dl-${messageId}-${Date.now()}` và thiếu cơ chế chặn (guard check) khi file đang được tải dở, dẫn đến việc mỗi lần kích hoạt lại sinh thêm 1 task mới cùng chạy song song (ví dụ task 10% và task 50% cùng một file).
       + Tại tầng kết nối (`telegramDriveService.ts`): Thiếu cơ chế khử trùng lặp tiến trình tải đang bay (In-flight Singleton Promise).
     - **Giải pháp xử lý 3 tầng bảo vệ**:
       + **Tầng 1 (Network / Service Singleton)**: Bổ sung `inFlightDownloads` (Map cache Promise đang chạy) và `downloadListeners` (tập hợp các callback lắng nghe tiến trình). Nếu bất kỳ đâu trong app gọi tải cùng một `messageId`, dịch vụ sẽ tái sử dụng 1 Promise tải duy nhất từ Telegram, chia sẻ tiến trình real-time cho tất cả các bên mà không bao giờ mở 2 kết nối trùng lặp.
       + **Tầng 2 (State / App Guard)**: Đổi `taskId` thành định danh duy nhất `dl-${file.messageId}` và bổ sung chốt chặn `isAlreadyRunning`: Nếu file đã có trong danh sách đang tải hoặc trong `activeDownloads`, lập tức báo toast `"Tệp đang được tải rồi (X%)"` và ngăn tạo thêm task trùng lặp.
       + **Tầng 3 (Component Synchronization)**: `FileViewer` được đồng bộ toàn diện với `App.tsx` qua props `isDownloading`, `downloadProgress`, `downloadSpeed`. Khi bấm tải, `FileViewer` chỉ gọi `onDownloadToApp` và hiển thị trực tiếp tiến trình toàn cục, không tự ý kích hoạt thêm tiến trình riêng.
       + **Tầng 4 (Transfers Modal)**: Bổ sung cơ chế tự động khử trùng lặp (Deduplicate) task trong bảng Quản lý tiến trình, và thêm nút `X` cho phép hủy / xóa riêng từng tác vụ theo ý muốn.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/telegramDriveService.ts`: Triển khai In-flight Singleton Promise và Multi-listener Event Emitter cho `downloadTelegramFile`.
  - `ios-photo-app/src/App.tsx`: Khóa chặn tải đúp, chuẩn hóa `taskId`, kết nối props tiến trình vào `FileViewer` và bổ sung `onRemoveTask` cho `TransfersModal`.
  - `ios-photo-app/src/components/FileViewer.tsx`: Xóa bỏ lệnh gọi trùng lặp, đồng bộ trạng thái tải từ `App.tsx`.
  - `ios-photo-app/src/components/TransfersModal.tsx`: Lọc tác vụ trùng lặp và thêm nút `X` xóa từng tác vụ.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị Build 31.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 31.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 30)] - 2026-11-20
- **Commit SHA**: *(Tự động gắn sau khi commit)*
- **Mục tiêu**:
  1. **Khắc phục triệt để lỗi giao diện chồng lấn (UI overlap) tại thanh điều hướng đáy**:
     - **Nguyên nhân**: Bản dựng trước đó (Build 29) tạo thêm khung nổi tiến trình (`Floating Download Progress Banner`) đặt ở `bottom-20` (80px), nằm trùng và bị che khuất bởi thanh công cụ đáy (`DriveTabBar` cao ~98px gồm Safe Area Inset) cùng nút tròn dấu cộng `(+)` nhô cao 24px (`-mt-6`). Do đó, nút dấu cộng và thanh tab bar đè lên nửa dưới của banner, che khuất chữ "Lưu tạm vào Cloud app" và nút xem chi tiết.
     - **Giải pháp xử lý toàn diện**:
       + **Loại bỏ banner nổi bị lỗi chồng lấn ở đáy**: Xóa bỏ hoàn toàn phần tử banner đè lên tab bar.
       + **Tích hợp thanh tiến trình toàn cục thanh mảnh (Global Slim Header Progress Bar)**: Đặt trực tiếp tại mép dưới của thanh tiêu đề `DriveHeader`, với vệt sáng gradient gradient xanh ngọc/xanh dương chuyển động theo tiến trình tải (0 - 100%), không gây vướng víu hay đè lên bất kỳ thành phần nào trên màn hình.
       + **Nâng cấp hiển thị tiến trình trực tiếp trên thẻ tệp (FileList)**:
         * Chuyển cách hiển thị tên tệp từ `truncate` cứng sang `line-clamp-2 break-all leading-snug`, khắc phục triệt để việc tên tệp dài bị cắt cụt (ví dụ `Swiftgram_13.2_全...` nay hiển thị đầy đủ cả đuôi `.ipa`).
         * Khi đang tải tệp: Dòng phụ chú tự động chuyển sang hiển thị chữ xanh `Đang lưu tạm: 4% (2.5 MB/s)` kèm thanh tiến trình mini ngay trong card tệp. Nút tiến trình xoay `🔄 4%` trở thành nút bấm mở nhanh bảng chi tiết Tiến trình truyền tệp (`TransfersModal`).
         * Khi tải xong (đã lưu tạm): Hiển thị huy hiệu `Offline • 78.9 MB • 20 thg 11` với biểu tượng tích xanh `CheckCircle2`.
       + **Tối ưu thanh công cụ chọn nhiều tệp (Selection Mode Toolbar)**:
         * Chuyển đổi từ khung nổi `bottom-20` sang thanh bottom bar gắn liền sát đáy chuẩn Apple (`fixed bottom-0 inset-x-0 z-50 pb-[calc(0.75rem+var(--sab))]`), tự động đè lên tab bar an toàn khi chọn file và trả lại thanh tab bar khi hủy chọn.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/DriveHeader.tsx`: Tiếp nhận `activeDownloadProgress` và hiển thị thanh tiến trình 2px tinh tế ở đáy header.
  - `ios-photo-app/src/components/FileList.tsx`: Cho phép tiêu đề tệp hiển thị 2 dòng không cắt đuôi, bổ sung thông số tốc độ/tiến trình và thanh mini progress trong thẻ tệp, hỗ trợ bấm vào % để mở danh sách tiến trình.
  - `ios-photo-app/src/App.tsx`: Xóa bỏ floating banner gây lỗi đè giao diện; kết nối tiến trình tải lên header và danh sách tệp; hoàn thiện thanh chọn tệp theo phong cách Apple Files.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị Build 30.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 30.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 29)] - 2026-11-20
- **Commit SHA**: `72beb5a`
- **Mục tiêu**:
  1. **Hiển thị tiến trình tải xuống tệp tin thời gian thực (Download Progress Tracking)**:
     - Tích hợp tính toán tốc độ truyền tải (MB/s), phần trăm hoàn thành (0 - 100%) và dung lượng đã tải / tổng dung lượng tệp.
     - **Hiển thị trực quan đa điểm**:
       + **Trên từng tệp (FileList)**: Biểu tượng tiến trình xoay kèm phần trăm trực tiếp ngay cạnh tên tệp (cả chế độ Danh sách và Lưới).
       + **Trong trình xem chi tiết (FileViewer)**: Thanh tiến trình đổi màu gradient sinh động, hiển thị số % cực lớn, tốc độ tải (MB/s) và dung lượng tệp chi tiết.
       + **Khung nổi Banner tiến trình (Floating Download Banner)**: Tự động xuất hiện phía trên thanh điều hướng đáy khi có tệp đang tải, cho phép người dùng theo dõi liền mạch mà không bị gián đoạn khi đang lướt duyệt tệp khác; chạm 1 chạm để mở bảng Quản lý Tiến trình (Transfers Modal).
       + **Huy hiệu động trên Tab điều hướng**: Bật nhịp đập và đếm số lượng tác vụ đang tải trên tab Tiến trình ở thanh công cụ dưới.
  2. **Tối ưu hóa nút Download: Lưu tạm vào ứng dụng Cloud, không ghi vào tệp thiết bị**:
     - Đúng theo yêu cầu của người dùng: Nút Download tải dữ liệu từ Telegram về lưu trực tiếp vào bộ nhớ đệm an toàn của ứng dụng Cloud (`TeleDriveCacheDB` IndexedDB) để người dùng mở xem, nghe nhạc, phát video tức thì offline mà **hoàn toàn không ghi vào ứng dụng Tệp (Files) hoặc bộ nhớ máy**.
     - Đánh dấu trạng thái **"Đã lưu tạm"** (`CheckCircle2` màu xanh ngọc) trên các tệp đã tải xong, sẵn sàng mở offline mọi lúc không tốn 3G/4G/Wifi.
     - Tách biệt rõ ràng với chức năng **"Chia sẻ / Xuất ra Tệp thiết bị"** (chỉ kích hoạt khi người dùng chủ động bấm nút Chia sẻ `Share2` để xuất ra bên ngoài).
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/fileStorage.ts`: Bổ sung `getDownloadedMessageIds()`, `isFileContentCached()`.
  - `ios-photo-app/src/services/telegramDriveService.ts`: Bổ sung tính toán tốc độ tải (speed) trong `downloadTelegramFile()`.
  - `ios-photo-app/src/components/FileViewer.tsx`: Thiết kế lại giao diện nút tải lưu tạm vào Cloud app, thanh tiến trình % và nút chia sẻ riêng biệt.
  - `ios-photo-app/src/components/FileList.tsx`: Bổ sung huy hiệu tiến trình tải và huy hiệu đã lưu tạm trên từng dòng tệp (List và Grid).
  - `ios-photo-app/src/App.tsx`: Tích hợp `handleDownloadFileToApp`, banner tiến trình nổi, theo dõi `downloadedFileIds` và `activeDownloads`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị Build 29.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 29.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 28)] - 2026-11-19
- **Commit SHA**: `a030f5c`
- **Mục tiêu**:
  1. **Khắc phục triệt để lỗi chuyển kênh không load lại được các file trong kênh mới**:
     - **Nguyên nhân cốt lõi**:
       + Cơ chế lưu trữ IndexedDB trước đây lưu chung tất cả tệp vào bảng `cached_files` mà không phân loại theo kênh. Khi đổi kênh, `getCachedFiles()` vẫn trả về toàn bộ tệp của kênh cũ, đồng thời cơ chế kiểm tra `cachedIds.has(msg.id)` đã bỏ qua các tin nhắn mới của kênh vừa chọn do trùng ID số.
       + Khi giải mã kênh, GramJS không thể tìm trực tiếp tên kênh như `"IPA-MOD [DienNguyen]"` qua `getEntity` thông thường (chỉ chấp nhận username hoặc ID số), dẫn đến việc văng lỗi và kích hoạt khối catch ngầm trả về file cache cũ mà không thông báo cho người dùng.
       + Việc lưu đè ID số âm (`-100...`) vào cấu hình làm mất tên hiển thị của kênh và gây lỗi truy xuất tin nhắn trong các phiên tiếp theo nếu entity chưa được cache.
     - **Giải pháp xử lý toàn diện**:
       + Triển khai hàm phân giải kênh thông minh `resolveChannelPeer()`: Quét toàn bộ danh sách hội thoại (lên đến 200 dialogs), so khớp đa tầng từ ID số, Username, Tên chính xác, Tên chuẩn hóa (loại bỏ dấu ngoặc, khoảng trắng), và tìm chuỗi tương đối (`IPA-MOD`). Trích xuất chính xác `inputEntity` kèm `accessHash` bảo đảm 100% quyền truy cập.
       + Bổ sung cơ chế phát hiện chuyển kênh tự động (`isChannelSwitch`): Ngay khi người dùng chuyển sang kênh khác, hệ thống tự động làm sạch bộ nhớ đệm kênh cũ bằng `clearDriveCache()` và giải phóng UI để tải nạp toàn bộ danh sách tệp mới tinh từ kênh vừa chọn.
       + Bổ sung cơ chế timeout 1.5s khi tải thumbnail media, triệt tiêu nguy cơ treo vòng lặp đồng bộ.
  2. **Thu gọn nút chuyển kênh trên thanh tiêu đề và ẩn hoàn toàn ID kênh số xấu xí**:
     - **Tối ưu hiển thị**: Lọc bỏ mọi chuỗi số âm hoặc ID định dạng Telegram (`/^-?\d+$/`), tuyệt đối không bao giờ hiển thị ID số trên giao diện.
     - Tự động rút gọn tên kênh hiển thị trên thanh tiêu đề (ví dụ: `"IPA-MOD [DienNguyen]"` $\to$ `"IPA-MOD"`), với kích thước gọn gàng `h-6 px-2.5`, vừa vặn trên mọi màn hình iPhone từ nhỏ đến lớn mà không che lấp các nút bấm khác.
     - Cập nhật hiển thị tên kênh thân thiện trên toàn bộ các tab Cài đặt (Thông số API, Đăng nhập MTProto, Sao lưu iCloud).
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/types/index.ts`: Bổ sung `channelTitle?: string` trong `TelegramConfig`.
  - `ios-photo-app/src/services/telegramDriveService.ts`: Thêm `resolveChannelPeer()`, xử lý dọn cache khi chuyển kênh, cập nhật `fetchDriveFiles()`, `uploadDriveFile()`, `downloadTelegramFile()`, `deleteDriveFiles()`.
  - `ios-photo-app/src/components/DriveHeader.tsx`: Thiết kế lại nút chuyển kênh siêu gọn `cleanChannelDisplay`, loại bỏ hiển thị ID.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Tách biệt lưu `channelTitle` và `channelId`, ẩn ID số trong danh sách kênh, nâng cấp Build 28.
  - `ios-photo-app/src/App.tsx`: Làm mới UI tức thì khi chuyển kênh (`setFiles([])`) và cập nhật kênh mới.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 28.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 27)] - 2026-11-19
- **Commit SHA**: `ca105ca`
- **Mục tiêu**:
  1. **Thay đổi biểu tượng ứng dụng (App Icon) CloudDrive / TeleDrive**:
     - Thiết kế mới toàn bộ bộ icon ứng dụng đồng bộ mọi kích thước trên iOS (`AppIcon.appiconset`, `AppIcon-Dark`, `AppIcon-Tinted`, 1024x1024, iPhone/iPad retina sizes) và Web/PWA (`apple-photos-icon.svg`, `favicon.svg`).
     - Ý tưởng biểu tượng: Nền chuyển sắc Deep Midnight Blue sang Vibrant Cobalt Blue, biểu tượng tệp tin/thư mục 3D hiệu ứng kính mờ (Frosted Glass), đám mây phát sáng viền neon cùng mũi tên đồng bộ hai chiều biểu trưng cho Telegram Cloud Drive tốc độ cao.
  2. **Sửa dứt điểm lỗi không chuyển được tab "Thông số API" và "Đăng nhập MTProto"**:
     - **Nguyên nhân**: `useEffect` trong `SettingsModal.tsx` lắng nghe các phụ thuộc `[isOpen, config, photos]` và liên tục đặt lại `activeTab = "backup"` mỗi khi component re-render hoặc `config` thay đổi, khiến người dùng bị văng ra khỏi tab "Thông số API" hoặc "Đăng nhập MTProto".
     - **Giải pháp**: Tách biệt luồng khởi tạo tab bằng `wasOpenRef`, chỉ đặt tab mặc định một lần duy nhất khi vừa mở modal; người dùng tự do chuyển đổi giữa 3 tab ("Thông số API", "Đăng nhập MTProto", "Sao lưu iCloud") mà không bao giờ bị nhảy tab.
  3. **Hỗ trợ chuyển đổi linh hoạt kênh Telegram (Channel Switcher) & Tích hợp kênh "IPA-MOD [DienNguyen]"**:
     - Bổ sung tính năng quét tự động tất cả các kênh/nhóm của người dùng (`fetchUserChannels`) trực tiếp qua Telegram GramJS MTProto.
     - Thêm các nút chọn nhanh kênh thường dùng: `[ 📱 IPA-MOD [DienNguyen] ]`, `[ ☁️ Cloud Drive Telegram ]`, `[ 📷 Kho ảnh đồng bộ Telegram ]`.
     - Cho phép nhập trực tiếp tên kênh (ví dụ: `IPA-MOD [DienNguyen]`) hoặc username hoặc ID số âm (`-100...`). Thuật toán trong `telegramDriveService.ts` tự động tìm kiếm kênh theo tên và phân giải ID chính xác.
     - Hiển thị huy hiệu kênh đang kết nối ngay trên thanh tiêu đề `DriveHeader`, cho phép chạm vào để đổi kênh bất cứ lúc nào.
- **Chi tiết thay đổi**:
  - `generate_icon.py`: Tạo bộ biểu tượng CloudDrive chuẩn iOS.
  - `ios-photo-app/ios/App/App/Assets.xcassets/AppIcon.appiconset/*`: Thay thế bộ ảnh icon kích thước đầy đủ.
  - `ios-photo-app/public/apple-photos-icon.svg`, `favicon.svg`: Cập nhật favicon và icon web.
  - `ios-photo-app/src/services/telegramDriveService.ts`: Bổ sung `fetchUserChannels()`, phân giải channel entity theo tên hoặc ID.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Sửa lỗi nhảy tab, thêm bộ quét kênh và nút chọn kênh nhanh `IPA-MOD [DienNguyen]`, nâng cấp Build 27.
  - `ios-photo-app/src/components/DriveHeader.tsx`: Bổ sung nút chọn và hiển thị kênh trực tiếp trên thanh tiêu đề.
  - `ios-photo-app/src/App.tsx`: Liên kết trạng thái kênh và làm mới dữ liệu khi đổi kênh.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` thành 27.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v2.0 (Build 26)] - 2026-11-19
- **Commit SHA**: `33082e1`
- **Mục tiêu**:
  1. **Chuyển đổi toàn diện dự án sang Telegram Cloud Drive (TeleDrive) - Quản lý tệp tin đám mây**:
     - **Tái cấu trúc mô hình dữ liệu**:
       + Chuyển từ mô hình `PhotoItem` (chỉ quản lý ảnh/video) sang mô hình tệp tin tổng hợp `CloudFile`: Tên tệp, đuôi mở rộng (`extension`), dung lượng thực tế (`size`), định dạng MIME (`mimeType`), phân loại danh mục (`category`: document, image, video, audio, archive, app, code, other), thư mục (`folder`) và đánh dấu sao (`isStarred`).
     - **Giao diện chuẩn Apple Files / Google Drive**:
       + **Thanh tiêu đề (DriveHeader)**: Tích hợp thanh tìm kiếm tức thì theo tên và đuôi tệp; bộ lọc danh mục (Tất cả, Tài liệu, Hình ảnh, Video, File nén, Ứng dụng IPA/APK, Âm thanh, Đã gắn sao); chuyển đổi chế độ xem Danh sách (List View) và Lưới (Grid View); menu sắp xếp (Mới nhất, Cũ nhất, Tên A-Z, Dung lượng lớn nhất).
       + **Danh sách tệp tin (FileList & FileIcon)**: Thiết kế biểu tượng màu sắc phân biệt từng định dạng tệp chuẩn macOS/iOS (PDF đỏ, Word xanh biển, Excel xanh lá, ZIP cam, IPA/APK xanh cyan, Audio hồng, Video tím...).
       + **Quản lý Thư mục (Virtual Folders)**: Hỗ trợ tự động phân loại tệp theo thư mục và tạo thư mục mới tùy chọn màu sắc với `FolderModal`.
     - **Hệ thống Upload tệp không giới hạn dung lượng**:
       + Cho phép người dùng chọn bất kỳ tệp tin nào từ ứng dụng "Tệp" (Files) của iPhone hoặc máy tính qua nút `+` nổi bật ở thanh điều hướng đáy.
       + Hỗ trợ tải lên các tệp dung lượng lớn lên đến **2 GB / tệp** (hoặc 4 GB với tài khoản Telegram Premium) qua cơ chế chia nhỏ gói tin (Chunking) của GramJS MTProto với `maxBufferSize: 2GB` và `forceDocument: true`, bảo toàn 100% dữ liệu gốc không bị nén hay suy giảm chất lượng.
     - **Hệ thống Download & Xem trước (FileViewer)**:
       + Tích hợp trình xem và phát đa phương tiện: Xem ảnh zoom mượt mà, phát video trực tuyến, phát nhạc audio, xem thông tin tài liệu.
       + Mở trực tiếp qua menu chia sẻ iOS Share Sheet: Dễ dàng chọn "Lưu vào Tệp" (Save to Files), AirDrop hoặc mở bằng các ứng dụng chuyên dụng (VLC, Word, Excel, Acrobat...).
     - **Quản lý tiến trình truyền tệp (TransfersModal)**:
       + Theo dõi thời gian thực phần trăm tiến trình tải lên / tải xuống, tốc độ truyền (MB/s) và trạng thái tệp.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/types/index.ts`: Bổ sung `CloudFile`, `FolderItem`, `TransferTask`, `FileCategory`.
  - `ios-photo-app/src/services/fileStorage.ts`: Khởi tạo IndexedDB `TeleDriveCacheDB` lưu trữ bộ nhớ đệm tệp, thư mục và trạng thái gắn sao.
  - `ios-photo-app/src/services/telegramDriveService.ts`: Triển khai dịch vụ MTProto đọc tin nhắn document, tải lên chunked và tải về file gốc.
  - `ios-photo-app/src/components/FileIcon.tsx`: Biểu tượng tệp tin phân loại trực quan.
  - `ios-photo-app/src/components/DriveHeader.tsx`: Thanh công cụ tìm kiếm, lọc và sắp xếp.
  - `ios-photo-app/src/components/FileList.tsx`: Trình hiển thị danh sách và lưới tệp tin.
  - `ios-photo-app/src/components/FileViewer.tsx`: Trình xem trước, phát media và tải tệp tin.
  - `ios-photo-app/src/components/FolderModal.tsx`: Hộp thoại tạo thư mục.
  - `ios-photo-app/src/components/TransfersModal.tsx`: Hộp thoại theo dõi tiến trình truyền tải.
  - `ios-photo-app/src/components/DriveTabBar.tsx`: Thanh điều hướng đáy và nút chọn tệp tải lên.
  - `ios-photo-app/src/App.tsx`: Tái cấu trúc ứng dụng chính thành Telegram Cloud Drive.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Cập nhật hiển thị Build 26.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Cập nhật `CURRENT_PROJECT_VERSION` thành `26`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 25)] - 2026-11-15
- **Commit SHA**: `765f155`
- **Mục tiêu**:
  1. **Tối ưu hóa toàn diện giao diện khi xoay ngang (Landscape Mode Optimization)**:
     - **Nguyên nhân gốc rễ**:
       + Trước đây, trình xem ảnh `PhotoViewer` sử dụng cấu trúc `flex flex-col`, trong đó thanh tiêu đề trên chiếm cố định `h-20` (80px) và thanh công cụ dưới chiếm `h-20` (80px), tổng cộng ngốn đến 160px chiều cao.
       + Khi xoay ngang điện thoại iPhone, chiều cao màn hình chỉ có khoảng 390px - 430px. Việc bị chiếm mất 160px khiến khung chứa ảnh bị co ép chỉ còn chưa tới 230px, làm ảnh hiển thị rất bé, xuất hiện hai khoảng trống đen lớn hai bên. Khi chạm vào màn hình để ẩn thanh công cụ thì các thanh này chỉ đổi `opacity-0` chứ không nhả chiều cao flexbox, khiến ảnh không thể mở rộng toàn màn hình.
       + Huy hiệu "✨ HD Cực nét" đặt ở vị trí `top-24 right-4` bị va chạm và đè thẳng lên nút chuyển ảnh `>` ở cạnh phải khi ở chế độ xoay ngang.
       + Nút điều hướng hai bên (`<` và `>`) nằm sát mép (12px), bị Dynamic Island / tai thỏ của iPhone che khuất khi xoay ngang.
     - **Giải pháp xử lý triệt để**:
       + Tái cấu trúc trình xem ảnh: Khung ảnh chiếm trọn vẹn 100% diện tích màn hình `absolute inset-0 w-full h-full`, cho phép ảnh và video tự do bung rộng tối đa cả chiều ngang lẫn chiều dọc (Full-Screen Edge-to-Edge).
       + Thanh tiêu đề trên và thanh hành động dưới được chuyển thành lớp phủ kính mờ thông minh (Overlay Glassmorphism), tự động thu gọn chiều cao xuống `h-14` khi ở chế độ xoay ngang và tự trượt ẩn hoàn toàn (`-translate-y-4` / `translate-y-4`) khi người dùng chạm xem toàn màn hình.
       + Áp dụng vùng an toàn ngang động `max(var(--sal), ...)` và `max(var(--sar), ...)`, bảo vệ các nút bấm khỏi bị tai thỏ hay Dynamic Island che khuất.
       + Tích hợp huy hiệu HD trực tiếp vào cụm thông tin ngày tháng ở thanh tiêu đề, triệt tiêu 100% tình trạng che đè nút bấm điều hướng.
  2. **Bổ sung Nút Phóng to / Thu nhỏ ảnh chuyên dụng (Dedicated Zoom Button)**:
     - Bổ sung nút Phóng to (`ZoomIn` / `ZoomOut`) ngay trên thanh công cụ dưới của trình xem ảnh.
     - Chu kỳ phóng to 3 nấc mượt mà: `1x -> 2.2x -> 3.5x (cực đại) -> 1x` kèm hiệu ứng thông báo trạng thái.
     - Hiển thị nút viên thuốc nổi báo tỷ lệ zoom khi đang phóng to: `[ 🔍 2.2x • Chạm để thu nhỏ ]`, cho phép người dùng chỉ cần chạm 1 chạm để quay về 1x lập tức mà không cần chụm hai ngón tay.
     - Hỗ trợ cả thao tác đúp chạm (double-tap / double-click) để phóng to/thu nhỏ nhanh.
     - Nâng cấp thuật toán kéo rê ảnh (pan) theo tỷ lệ kích thước thực tế của màn hình xoay ngang, giúp lướt xem từng chi tiết ảnh cực kỳ mượt mà.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/PhotoViewer.tsx`: Viết lại kiến trúc layout tràn viền toàn màn hình, thanh overlay linh hoạt khi xoay ngang, thêm nút và thanh điều khiển phóng to chuyên dụng, tích hợp huy hiệu HD vào thanh tiêu đề.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị `Build 25`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Cập nhật `CURRENT_PROJECT_VERSION` thành `25`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 24)] - 2026-11-14
- **Commit SHA**: `ba8fd16`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi giao diện trình chiếu Khoảnh khắc / Kỷ niệm (Memories Story Viewer) bị cấn vào thanh trạng thái iPhone:
     - **Nguyên nhân gốc rễ**:
       + Thanh tiêu đề và các vạch tiến trình (progress bars) của trình xem câu chuyện trong `MemoriesView.tsx` trước đây chỉ dùng `pt-3` (12px), hoàn toàn thiếu khoảng đệm an toàn iOS Safe Area Inset.
       + Trên các dòng iPhone có tai thỏ (notch) hoặc Dynamic Island (chiều cao vùng an toàn từ 44px đến 59px), đồng hồ iOS, vạch sóng LTE và icon pin đè trực tiếp lên thanh tiến trình, tiêu đề "Khoảnh khắc tuần qua", nút tạm dừng và nút đóng `X`.
     - **Giải pháp xử lý triệt để**:
       + Áp dụng khoảng đệm an toàn động cho thanh trên: `paddingTop: max(calc(var(--sat, 0px) + 12px), 52px)`, tự động đẩy thanh tiến trình và tiêu đề câu chuyện xuống dưới Dynamic Island và tai thỏ, hiển thị thông thoáng 100%.
       + Áp dụng khoảng đệm an toàn cho thanh dưới: `paddingBottom: max(calc(var(--sab, 0px) + 20px), 36px)`, đảm bảo không bị cấn vào thanh gạt Home Indicator của iOS.
       + Tinh chỉnh các nút bấm điều khiển (Play/Pause, Đóng `X`, Yêu thích, Phóng to) chuẩn kích thước 36px - 44px dạng kính mờ cao cấp, dễ bấm và phản hồi xúc giác mượt mà.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/MemoriesView.tsx`: Thêm `paddingTop: max(calc(var(--sat, 0px) + 12px), 52px)` và `paddingBottom: max(calc(var(--sab, 0px) + 20px), 36px)`, nâng cấp nút bấm điều khiển.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị `Build 24`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Cập nhật `CURRENT_PROJECT_VERSION` thành `24`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 23)] - 2026-11-14
- **Commit SHA**: `a95be35`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi hiển thị chồng đè/xếp lớp như bộ bài trong modal "Thêm ảnh vào Album":
     - **Nguyên nhân gốc rễ**:
       + Trong modal cuộn dọc (`flex-1 overflow-y-auto min-h-0`), layout CSS Grid (`grid grid-cols-3`) trên WebKit của iOS Safari gặp lỗi phân giải cyclic sizing (WebKit Bug 216999). Vì các thành phần con đều là `position: absolute` (`absolute inset-0`), chiều cao nội tại (intrinsic content height) của ô ảnh bị xem là 0/không xác định.
       + WebKit tự động ép chiều cao track hàng của CSS Grid (`grid-auto-rows`) xuống chỉ còn ~35px.
       + Trong khi đó, ô ảnh vẫn dựng chiều cao 115px theo tỷ lệ vuông 1:1, khiến các hàng cách nhau chỉ 35px và đè chồng (overlap) lên nhau 80px như một bộ bài xòe xuống, che khuất gần như toàn bộ hình ảnh.
     - **Giải pháp xử lý triệt để**:
       + Thay thế hoàn toàn CSS Grid bằng cấu trúc `flex flex-wrap` 3 cột (`w-1/3 p-1 box-border`), triệt tiêu 100% nguy cơ lỗi track sizing của CSS Grid trên WebKit.
       + Kết hợp kỹ thuật padding tỷ lệ vàng `pb-[100%]` chuẩn W3C: chiều cao của mỗi ô ảnh được tính bằng đúng 100% chiều rộng của nó, đảm bảo vuông vức 1:1 tuyệt đối trên mọi phiên bản iOS.
       + Khóa chiều cao modal `h-[85vh] max-h-[85vh]` cùng `shrink-0` ở phần header giúp trải nghiệm cuộn cảm ứng mượt mà và không bao giờ bị méo hình.
       + Thêm thông báo trạng thái khi kho ảnh trống.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/App.tsx`: Tái cấu trúc lưới chọn ảnh sang `flex flex-wrap` 3 cột + `pb-[100%]`, bổ sung `h-[85vh]` và `shrink-0`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp hiển thị `Build 23`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Cập nhật `CURRENT_PROJECT_VERSION` thành `23`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 22)] - 2026-11-14
- **Commit SHA**: `f6d190a`
- **Mục tiêu**:
  1. Đồng bộ giao diện Cấu hình & Sao lưu chuyển máy giống 100% ứng dụng `insta_downloader`:
     - Thiết kế lại phần đầu modal Cài đặt thành **"Cấu hình Telegram MTProto"** với thanh 3 Tab đồng bộ: `[ Thông số API ]` `[ Đăng nhập MTProto ]` `[ ☁️ Sao lưu iCloud ]`.
     - Trong Tab **"Sao lưu iCloud"**:
       + Thẻ giới thiệu: **Sao lưu & Khôi phục qua iCloud Drive** (Lưu toàn bộ API ID, API Hash, ID Kênh và Phiên đăng nhập vào iCloud Drive cá nhân qua ứng dụng Tệp (Files) của iPhone).
       + Bảng xem trước dữ liệu hiện tại (2x2): API ID (`3713••••`), API Hash (`Đã cấu hình`), ID Kênh (`-100...`), Đăng nhập (`Đã kết nối`).
       + 3 nút bấm chuẩn mực y hệt InstaPhotos:
         * Nút 1 (Xanh dương): **"Sao lưu ra iCloud Drive (Tệp)"** - Tự động kích hoạt Web Share API / Capacitor Share xuất file `cloudphotos-backup-YYYY-MM-DD.json` để người dùng lưu trực tiếp vào ứng dụng Tệp / iCloud Drive.
         * Nút 2 (Xanh lá): **"Khôi phục từ iCloud Drive (Tệp)"** - Mở trình chọn tệp của iOS (Files picker), đọc file JSON khôi phục ngay lập tức toàn bộ API ID, Hash, SĐT và chuỗi Session String mà không cần gửi OTP xác nhận lại. Tương thích chéo với cả file sao lưu xuất từ `InstaPhotos` lẫn `CloudPhotos`.
         * Nút 3 (Xám đen): **"Sao chép văn bản cấu hình (Clipboard)"** - Sao chép chuỗi JSON vào clipboard bộ nhớ tạm.
       + Ghi chú chân trang: `💡 File sao lưu có đuôi .json. Bạn có thể lưu vào bất kỳ thư mục nào trên iCloud Drive để khôi phục nhanh khi cài lại máy.`
     - Tab **"Thông số API"**: Cho phép xem/chỉnh sửa API ID, API Hash, ID Kênh lưu trữ, có banner gợi ý khôi phục từ iCloud Drive nếu chưa cấu hình.
     - Tab **"Đăng nhập MTProto"**: Quản lý tài khoản Telegram (đăng nhập bằng SĐT, OTP, 2FA, làm mới kho ảnh và đăng xuất an toàn).
     - Giữ nguyên các tính năng cốt lõi: Bộ nhớ & Dung lượng (Giải phóng dung lượng iPhone, Bộ nhớ đệm offline cache) và Chế độ giao diện (Theme).
  2. Khắc phục triệt để lỗi không tải được video `Either one of 'buffer' or 'filePath' should be specified`:
     - **Nguyên nhân gốc rễ**: Khi gọi `client.sendFile` của GramJS với tệp `CustomFile`, nếu dung lượng file $> 20\text{MB}$ (đa số video iPhone nặng từ $25\text{MB}$ đến hàng trăm MB), hàm `uploadFile` nội bộ của GramJS mặc định `maxBufferSize = 20\text{MB} - 1$. Khi `fileSize > maxBufferSize` và file là `CustomFile`, GramJS tự động chuyển sang đọc từ đường dẫn file ổ đĩa (`options.filePath = file.path`). Vì trong WebKit/Capacitor không có đường dẫn tệp Node.js (`file.path` là rỗng), GramJS báo lỗi `Either one of 'buffer' or 'filePath' should be specified`.
     - **Giải pháp xử lý**: Chuyển sang gọi trực tiếp `client.uploadFile` với tham số `maxBufferSize: 2 * 1024 * 1024 * 1024` ($2\text{GB}$). Cơ chế này ép GramJS luôn đọc trực tiếp dữ liệu từ buffer nhị phân (`options.buffer = Buffer.from(...)`), hỗ trợ upload mượt mà mọi dung lượng video và ảnh lên tới $2\text{GB}$ mà không bao giờ gặp lỗi trên. Sau khi upload, truyền `fileHandle` (`InputFile` / `InputFileBig`) vào `client.sendFile` kèm `supportsStreaming: isVideo`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/uploadService.ts`: Sử dụng `client.uploadFile` với `maxBufferSize = 2GB`, truyền `fileHandle` vào `client.sendFile`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Tái cấu trúc giao diện theo mẫu chuẩn InstaPhotos với 3 Tab (Thông số API, Đăng nhập MTProto, Sao lưu iCloud), tích hợp đầy đủ Share / Files picker / Clipboard.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `22`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 21)] - 2026-11-14
- **Commit SHA**: `33b02f4`
- **Mục tiêu**:
  1. Hỗ trợ tải lên video và phát video trực tiếp mượt mà trên ứng dụng:
     - Hỗ trợ đầy đủ các định dạng video chuẩn (`.mp4`, `.mov`, `.m4v`, `.webm`).
     - Tự động trích xuất ảnh bìa/thumbnail sắc nét từ video tại mốc 0.5s thông qua `<video>` + `<canvas>`, có cơ chế fallback timeout 6s an toàn.
     - Hiển thị huy hiệu video bán trong suốt (icon Play kính mờ) trên cả lưới thư viện chính và trong modal chọn ảnh vào Album.
     - Trình xem ảnh/video phóng to toàn màn hình (`PhotoViewer.tsx`) hỗ trợ thẻ `<video>` tối ưu phần cứng iOS với các thuộc tính `controls`, `playsInline`, `autoPlay`, `loop`, phát mượt mà không lag giật nhờ phát trực tiếp từ local Blob URL trong IndexedDB cache.
     - Tự động nhận diện định dạng MIME và xuất file chuẩn (`.mp4`) khi người dùng chia sẻ hoặc tải video về iPhone qua Web Share API / download fallback.
  2. Tối ưu hoá bộ nhớ đệm tự động mở rộng (Scalable Offline Cache):
     - Lưu trữ toàn bộ dữ liệu ảnh và video đầy đủ vào IndexedDB (`StoredPhotoRecord`), không giới hạn cố định; tải lên bao nhiêu, bộ nhớ đệm tự động lưu trữ bấy nhiêu để xem lại tức thì offline không cần tải lại từ Telegram.
     - Cập nhật hàm phát hiện định dạng file `detectMimeType` nhận diện magic bytes chuẩn cho MP4/QuickTime (`ftyp`, `moov`, `mdat`).
     - Thống kê bộ nhớ đệm chi tiết trong Cài đặt: Hiển thị dung lượng MB và phân loại chính xác số lượng ảnh, video đang lưu trong máy (`... MB • ... tệp (... ảnh, ... video)`).
  3. Sửa triệt để lỗi ảnh bị ép dẹt / méo dải ngang trong modal "Thêm ảnh vào Album":
     - **Nguyên nhân gốc rễ**: Modal sử dụng layout flexbox cuộn dọc thiếu `min-h-0`, kết hợp với thẻ `<img>` không dùng định vị tuyệt đối `absolute inset-0` bên trong ô `aspect-square`. Trên engine WebKit của iOS Safari, chiều cao hàng lưới bị co rút về chiều cao dòng chữ (khoảng 20-30px), ép ảnh thành dải ngang dẹp.
     - **Giải pháp**: Thêm `min-h-0` vào container flex cuộn, chuẩn hóa wrapper ô ảnh thành `relative aspect-square w-full rounded-xl overflow-hidden` và định vị thẻ `<img>` bằng `absolute inset-0 w-full h-full object-cover`. Đồng thời bổ sung huy hiệu Play cho các tệp video khi chọn vào album.
  4. Tính năng Sao lưu & Khôi phục thông số Telegram API (API ID & Hash Backup / Restore):
     - Tích hợp bảng điều khiển sao lưu cấu hình API ngay trong mục Cài đặt:
       + **Sao chép mã nhanh (Quick Copy)**: Mã hóa Base64 toàn bộ API ID, API Hash, SĐT, Channel ID với tiền tố `CPCONF:...` để copy vào clipboard chỉ với 1 chạm.
       + **Dán mã nhanh (Quick Paste)**: Tự động giải mã và điền các thông số API vào form đăng nhập khi đổi thiết bị.
       + **Xuất file JSON**: Tải tệp sao lưu `CloudPhotos_API_Config.json` về máy hoặc lưu vào iCloud/Files.
       + **Nhập file JSON**: Khôi phục cấu hình từ tệp tin sao lưu trước đó.
  5. Tăng kích thước font chữ và tối ưu giao diện Cài đặt (Settings):
     - Toàn bộ cỡ chữ tiêu đề, mô tả tính năng, nút bấm và nhãn trạng thái trong Cài đặt được nâng cấp to rõ hơn (`text-2xl/3xl`, `text-base/lg`, `text-sm/base`).
     - Tối ưu độ tương phản, khoảng cách bấm chạm theo ngôn ngữ thiết kế iOS 18 Accessibility, giúp người dùng dễ đọc và thao tác chuẩn xác.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/types/index.ts`: Bổ sung `isVideo` và `videoDuration` vào interface `PhotoItem`.
  - `ios-photo-app/src/services/photoStorage.ts`: Hỗ trợ lưu trữ/đọc video trong IndexedDB, nhận diện magic bytes MP4, mở rộng `getCacheStats` trả về `photoCount` và `videoCount`.
  - `ios-photo-app/src/services/uploadService.ts`: Thêm hàm tạo thumbnail video `createVideoThumbnail`, xử lý upload video lên Telegram channel với ký hiệu `🎥`.
  - `ios-photo-app/src/services/telegramClient.ts`: Tự động nhận diện video message/document từ Telegram channel, gắn cờ `isVideo: true` khi lưu cache.
  - `ios-photo-app/src/components/PhotoGrid.tsx`: Bổ sung huy hiệu Play trên các item video.
  - `ios-photo-app/src/components/PhotoViewer.tsx`: Render thẻ `<video>` mượt mà, hỗ trợ download/chia sẻ tệp video.
  - `ios-photo-app/src/App.tsx`: Sửa lỗi hiển thị dẹt ảnh trong modal chọn album (`min-h-0`, `absolute inset-0`), thêm icon video.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Tăng kích thước font toàn bộ cài đặt, thêm mục Sao lưu/Khôi phục API (Copy token, Paste token, Export/Import JSON), hiển thị chi tiết số lượng ảnh và video trong bộ nhớ đệm, nâng version Build 21.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Cập nhật `CURRENT_PROJECT_VERSION` thành `21`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 20)] - 2026-11-14
- **Commit SHA**: `e69ea87`
- **Mục tiêu**:
  1. Loại bỏ hoàn toàn khối "Tải ảnh lên Telegram" trong mục Cài đặt (Settings):
     - Tối giản hoá giao diện Cài đặt, bắt đầu trực tiếp bằng khối "Bộ nhớ & Dung lượng" (Giải phóng dung lượng iPhone & Bộ nhớ đệm tạm thời).
     - Việc tải ảnh từ thiết bị lên Telegram được quản lý tập trung và trực quan qua nút bấm Nổi bật (+) tại giao diện chính và trong các Album.
     - Chuyển nút "Làm mới danh sách ảnh từ Telegram" vào trong mục "Tài khoản & Kênh Telegram" gọn gàng, tiện lợi.
  2. Sửa triệt để lỗi "Giải phóng dung lượng iPhone" không nhận diện được các ảnh tải lên thủ công:
     - **Nguyên nhân gốc rễ**:
       + Khác biệt đuôi định dạng và đổi tên tự động của iOS WebKit: Ảnh chụp trên iPhone mặc định lưu dưới dạng `.HEIC` (High Efficiency) trong `PHAssetResource`. Khi người dùng chọn tải ảnh thủ công qua WebKit file input, iOS tự động nén/chuyển đổi sang JPEG và đổi tên file thành `.jpeg`, `.jpg` hoặc `image.jpg`.
       + Thuật toán đối soát trước đây chỉ so khớp chuỗi tên file đầy đủ (`existingNames.has(dp.filename.toLowerCase())`), khiến `img_0631.heic` trên iPhone và `img_0631.jpeg` trên Telegram không bao giờ khớp nhau $\to$ luôn báo 0 ảnh có thể giải phóng.
       + `SettingsModal` trước đây không truyền mảng `photos` vào `getFreeableDevicePhotos()`, dẫn đến việc quét phụ thuộc vào IndexedDB có thể thiếu sót.
       + Giới hạn truy vấn thư viện bị giới hạn thấp (100 ảnh) và cơ chế đọc từ Smart Album `userLibrary` có thể trả về rỗng khi app ở quyền Limited Access.
     - **Giải pháp xử lý**:
       + Bổ sung hàm `getBasePhotoName`: Tự động trích xuất và chuẩn hóa tên gốc của ảnh, loại bỏ toàn bộ phần mở rộng định dạng (`.heic`, `.heif`, `.jpeg`, `.jpg`, `.png`, v.v.) và icon, giúp `IMG_0631.HEIC` khớp hoàn hảo với `IMG_0631.jpeg`.
       + Đối soát đa tầng (Multi-tier Reconciliation):
         1. Khớp theo `syncedIds` đã lưu.
         2. Khớp chính xác tên file (exact match).
         3. Khớp theo tên gốc (base name match).
         4. Khớp theo thời gian chụp ảnh thực tế (`timestamp` sai số $\le$ 3 giây).
       + Cơ chế ghi nhận tức thì khi người dùng chọn ảnh: Trong `App.tsx`, ngay khi người dùng chọn tải ảnh thủ công (cả ở thư viện lẫn trong Album), ứng dụng lập tức truy vấn danh sách `devicePhotos`, so khớp và lưu ngay ID thiết bị vào `syncedIds`.
       + Nâng giới hạn quét lên 1000 ảnh và hỗ trợ fallback sang `PHAsset.fetchAssets(with: .image, options: options)` khi ở chế độ Limited Access.
       + Truyền `photos={photos}` trực tiếp từ `App.tsx` vào `SettingsModal.tsx` để tính toán chính xác số ảnh an toàn có thể giải phóng.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/SettingsModal.tsx`: Gỡ bỏ thẻ Tải ảnh lên Telegram, thêm nút làm mới vào mục Tài khoản, truyền `photos` vào `checkFreeableSpace` và `handleFreeUpStorage`, nâng cấp Build 20.
  - `ios-photo-app/src/services/autoSyncService.ts`: Bổ sung `getBasePhotoName`, hoàn thiện thuật toán đối soát đa tầng trong `getFreeableDevicePhotos` và `freeUpDeviceStorage`.
  - `ios-photo-app/src/App.tsx`: Tích hợp `matchAndSaveDeviceIdsForFiles` cho các luồng tải ảnh thủ công, truyền `photos` vào `SettingsModal`.
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Tối ưu `getRecentPhotos` nâng limit lên 1000, xử lý linh hoạt cho Limited Access và smart album.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `20`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 19)] - 2026-11-14
- **Commit SHA**: `4ea5c35`
- **Mục tiêu**:
  1. Khắc phục triệt để hiện tượng giật khung hình và chớp nháy trắng màn hình:
     - **Nguyên nhân gốc rễ**:
       + Trong `PhotoGrid.tsx`, cơ chế phục hồi cũ dùng render có điều kiện hoán đổi giữa `<img>` và `<div>` khi ảnh gặp lỗi, gây ra việc unmount và remount liên tục các thẻ ảnh. Khi nhiều ảnh cùng tải hoặc lỗi, việc huỷ và tạo lại DOM element kích hoạt layout recalculation và repaint liên tục trên WebKit Safari, khiến màn hình chớp nháy trắng.
       + Vòng lặp `onError` vô tận: Không có giới hạn số lần retry cho từng ảnh, khiến ảnh lỗi liên tục kích hoạt `onError` $\to$ set state $\to$ re-render toàn app $\to$ lỗi lại.
       + Khối thông báo loading cao 80px nằm ngay trên `PhotoGrid` trong `App.tsx` xuất hiện rồi biến mất đột ngột làm toàn bộ lưới ảnh bị giật nhảy lên xuống 60-80px.
       + Việc revoke `objectUrlMap` khi dọn dẹp bộ nhớ đệm làm mất URL ảnh đang hiển thị.
     - **Giải pháp xử lý**:
       + Thiết kế lại `PhotoGrid.tsx` với kiến trúc `PhotoGridItem` (được bọc `React.memo` độc lập):
         * Cố định cấu trúc DOM: Luôn có một lớp nền placeholder tối tĩnh (`bg-neutral-900`) bên dưới, ảnh phía trên được tải và fade-in mượt mà (`opacity-0` $\to$ `opacity-100`). Tuyệt đối **không bao giờ unmount thẻ ảnh**, loại bỏ 100% hiện tượng chớp trắng.
         * Khống chế `retryAttempted`: Mỗi ảnh chỉ thử nạp lại tối đa 1 lần duy nhất, nếu không thành công sẽ giữ nguyên placeholder tĩnh và dừng hẳn, chấm dứt hoàn toàn vòng lặp vô tận.
         * Không gọi `setPhotos` toàn app khi nạp lại từng ảnh: Ô ảnh tự cập nhật URL cục bộ mà không bắt toàn bộ `App` re-render.
       + `App.tsx`: Chỉ hiển thị loading kết nối khi kho ảnh hoàn toàn rỗng lúc mới mở app, không bao giờ chèn khối loading đẩy giật layout khi đã có ảnh trong kho. Kiểm tra trùng khớp danh sách ảnh trước khi cập nhật state để tránh re-render thừa.
       + `photoStorage.ts`: Dọn dẹp bản ghi hỏng trực tiếp trong IndexedDB mà không đụng tới các `objectUrlMap` đang hiển thị trên màn hình.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/PhotoGrid.tsx`: Triển khai `PhotoGridItem` bọc memo, cố định DOM, triệt tiêu unmount và vòng lặp retry.
  - `ios-photo-app/src/App.tsx`: Ngăn layout jumping, cô lập cập nhật ảnh đơn lẻ, so sánh tham chiếu danh sách ảnh chống re-render.
  - `ios-photo-app/src/services/photoStorage.ts`: Bảo vệ Object URL phiên làm việc, dọn dẹp ngầm an toàn.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Đồng bộ nhãn hiển thị lên Build 19.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `19`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 18)] - 2026-11-14
- **Commit SHA**: `45f0147`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi ảnh không load được (biểu tượng chấm hỏi màu xanh `[?]`):
     - **Nguyên nhân gốc rễ**: Khi đọc tin nhắn tải lên dạng file qua GramJS, cờ `{ thumb: 2 }` vượt quá số lượng thumbnail thực tế của tài liệu/ảnh, khiến GramJS trả về `Buffer.alloc(0)` (buffer 0 bytes). Buffer rỗng này bị lưu vào IndexedDB và tạo ra `Blob URL` 0 bytes, khiến WebKit Safari trên iPhone không thể giải mã và hiển thị ô xám kèm icon `[?]`.
     - **Giải pháp xử lý**:
       + Triển khai cơ chế tải thumbnail 3 cấp độ thông minh trong `telegramClient.ts`: Cấp 1 (`thumb: 1`), Cấp 2 (`thumb: 0`), Cấp 3 (tải media trực tiếp). Chỉ lưu vào cache khi dung lượng `buffer >= 100 bytes`.
       + `photoStorage.ts`: Tự động nhận diện MIME type từ Magic Bytes (JPEG, PNG, WebP, GIF), từ chối lưu dữ liệu rác `< 100 bytes` và tự động quét/dọn dẹp sạch các bản ghi hỏng 0-byte cũ trong IndexedDB ngay khi mở ứng dụng.
       + `uploadService.ts`: Bổ sung `forceDocument: false` để Telegram máy chủ luôn nhận diện file là Photo và tự động sinh thumbnail chất lượng cao.
       + `PhotoGrid.tsx`: Bổ sung cơ chế tự phục hồi lỗi (`handleImageError`) tự động kết nối Telegram để nạp lại ảnh đơn lẻ (`reloadSinglePhotoFromTelegram`) thay vì để ô lỗi `[?]`.
  2. Loại bỏ hoàn toàn tính năng sao lưu tự động (Chuyển sang 100% người dùng tự chọn tải ảnh):
     - Gỡ bỏ hoàn toàn tiến trình tự động quét ngầm thư viện máy và các banner trạng thái quét trong `App.tsx`.
     - Người dùng hoàn toàn làm chủ kho ảnh: Chỉ tải lên những ảnh do người dùng chủ động chọn qua nút bấm (+) nổi bật hoặc mục Cài đặt.
     - Cập nhật Thẻ Cài đặt: Chuyển thẻ Sao lưu thành "📤 Tải ảnh lên Telegram (Chủ động)" với nút chọn nhiều ảnh trực tiếp từ iPhone và nút làm mới danh sách ảnh.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/photoStorage.ts`: Phát hiện MIME type, chống lưu và tự dọn dẹp bản ghi 0-byte.
  - `ios-photo-app/src/services/telegramClient.ts`: Fallback 3 cấp độ khi tải media, bổ sung `reloadSinglePhotoFromTelegram`.
  - `ios-photo-app/src/services/uploadService.ts`: Bổ sung `forceDocument: false`, bảo lưu thumbnail hợp lệ.
  - `ios-photo-app/src/components/PhotoGrid.tsx`: Tự động phục hồi ảnh lỗi không load được, giao diện placeholder tinh tế.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Chuyển sang giao diện Tải ảnh thủ công chủ động, nâng cấp Build 18.
  - `ios-photo-app/src/App.tsx`: Gỡ bỏ tiến trình quét ngầm, kết nối `onRetryPhoto`, tinh giản luồng tải ảnh.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `18`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 17)] - 2026-11-14
- **Commit SHA**: `80a8944`
- **Mục tiêu**:
  1. Tái thiết kế toàn diện giao diện phần "Kỷ niệm" (Dành Cho Bạn - Memories / For You):
     - Thay thế thẻ đơn điệu cũ bằng giao diện điện ảnh chuẩn Apple iOS 18 / VisionOS phong phú và cảm xúc.
     - Header nghệ thuật với lời chào theo buổi ("Chào buổi sáng/chiều/tối"), thanh thống kê mini (Số câu chuyện kỷ niệm, Số ảnh yêu thích, Tổng ảnh trong kho) và nút bấm nhanh "🎲 Ngẫu nhiên một kỷ niệm".
     - Thẻ Hero Kỷ Niệm Tâm Điểm (Cinematic Hero Card) tỷ lệ lớn với gradient mờ, nhãn chủ đề tự động ("Ngày này năm xưa", "Dấu ấn xưa", "Khoảnh khắc tuần qua"), nút ▶ Phát trình chiếu lớn ở trung tâm và thông tin chi tiết.
     - Dải cuộn ngang Các Cuộn Kỷ Niệm (Stories Carousel) viền gradient đa sắc rực rỡ (Instagram/Apple style): Kỷ niệm năm xưa, Khoảnh khắc gần đây, Bộ sưu tập yêu thích, Mùa này, Bài viết nhiều ảnh.
     - Lưới Bộ Sưu Tập Chủ Đề (Themed Memory Mosaics) dạng thẻ 4 ảnh ghép 2x2 nghệ thuật.
     - Lưới Khoảnh Khắc Ấn Tượng (Spotlight Mosaic Grid) dạng bố cục bất đối xứng lớn/nhỏ đan xen sống động.
     - Danh sách Tác Giả & Người Đồng Hành với avatar tròn gradient và số lượng ảnh lưu trữ.
  2. Tích hợp Trình Chiếu Kỷ Niệm Điện Ảnh Toàn Màn Hình (Interactive Cinematic Story Slideshow Viewer):
     - Xem câu chuyện toàn màn hình đen tuyền với thanh tiến trình phân đoạn (Segmented Progress Bars) chạy tự động 4 giây mỗi ảnh.
     - Điều hướng thông minh: Chạm bên trái để lùi ảnh, chạm bên phải để tiến ảnh, nhấn giữ màn hình để tạm dừng (pause).
     - Nút Play/Pause, nút thả tim ❤️ tức thì, nút mở ảnh toàn màn hình để phóng to / tải / chia sẻ.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/MemoriesView.tsx`: Tạo mới component Kỷ niệm toàn diện với đầy đủ các phân khu giao diện và Story Viewer.
  - `ios-photo-app/src/App.tsx`: Tích hợp `MemoriesView` vào Tab Kỷ niệm, kết nối dữ liệu ảnh, yêu thích, tác giả và bộ sưu tập bài viết.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Đồng bộ nhãn hiển thị lên Build 17.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `17`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 16)] - 2026-11-13
- **Commit SHA**: `34cc3bc` (CI Run #24)
- **Mục tiêu**:
  1. Chuyển đổi hoàn toàn sang Chế độ Sao lưu thủ công (Manual Backup Only):
     - Loại bỏ toàn bộ tiến trình quét và tải ngầm tự động (không chạy khi mở app, không chạy khi resume từ nền, không tiêu tốn pin iPhone).
     - Quản lý sao lưu bằng nút bấm thủ công chủ động: "Bắt đầu quét & sao lưu ngay" và "Làm mới lịch sử & quét lại toàn bộ ảnh".
  2. Nhận diện ngày chụp ảnh gốc & Lọc theo từng nấc thời gian:
     - Bảo lưu chính xác `creationDate` từ PhotoKit iPhone vào file khi tạo và nhúng tag ngày tháng `📅 DD/MM/YYYY [YYYY-MM-DD]` vào caption Telegram.
     - Hàm `fetchChannelPhotos` tự động trích xuất ngày chụp ảnh gốc từ caption thay vì lấy thời điểm gửi tin nhắn `msg.date`.
     - Bổ sung menu lọc thời gian đa tầng trong Header: "Hôm nay", "7 ngày gần đây", "Tháng này", "Năm nay", "Mục yêu thích", "Bài viết nhiều ảnh".
     - Gom nhóm ảnh (`groupedPhotos`) theo ngày chụp thực tế của ảnh.
  3. Khắc phục triệt để lỗi ảnh bị mất rồi hiện lại & Tối ưu Bộ nhớ đệm (Cache-First):
     - Giao diện luôn ưu tiên đọc tức thì (< 50ms) từ IndexedDB offline cache ngay khi mở ứng dụng.
     - Cơ chế Smart Merge khi kết nối Telegram: Đối soát và gộp ảnh mới theo `messageId`, tuyệt đối KHÔNG BAO GIỜ làm trắng màn hình hoặc làm mất ảnh đang hiển thị.
  4. Tái thiết kế toàn diện Giao diện Cài đặt (Settings UI Redesign):
     - Loại bỏ các khối accordion thu gọn rườm rà gây rối mắt.
     - Thiết kế lại thành 5 thẻ lớn (Large Cards) to rõ, trực quan, sang trọng chuẩn Apple iOS 18 / VisionOS:
       + Thẻ Hero Sao lưu thủ công nổi bật (Emerald theme)
       + Thẻ Quản lý dung lượng (Giải phóng máy + Bộ nhớ đệm Offline Cache)
       + Thẻ Tài khoản & Kênh Telegram
       + Thẻ Chế độ giao diện (Tối / Sáng / Hệ thống)
       + Thẻ Tác giả & Phiên bản Build 16
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/SettingsModal.tsx`: Viết lại toàn bộ giao diện Cài đặt dạng Card to rõ, trực quan, loại bỏ accordion.
  - `ios-photo-app/src/components/Header.tsx`: Bổ sung menu lọc thời gian đa tầng (Hôm nay, 7 ngày, Tháng này, Năm nay).
  - `ios-photo-app/src/App.tsx`: Chuyển sang sao lưu thủ công `executeManualSync`, tích hợp lọc thời gian, Smart Merge chống mất ảnh.
  - `ios-photo-app/src/services/uploadService.ts`: Nhúng tag ngày gốc `[YYYY-MM-DD]` vào caption.
  - `ios-photo-app/src/services/autoSyncService.ts`: Bảo lưu `creationDate` qua `base64ToFile`.
  - `ios-photo-app/src/services/telegramClient.ts`: Trích xuất ngày gốc từ caption khi đọc tin nhắn Telegram.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `16`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 15)] - 2026-11-13
- **Commit SHA**: `bc93b16`
- **Mục tiêu**:
  1. Khắc phục việc sao lưu bị dừng sau 12 ảnh:
     - Trước đây: `runAutoSync` chỉ cắt đúng 1 lô 12 ảnh (`unsynced.slice(0, 12)`), tải xong thì return và dừng hẳn tiến trình, người dùng có nhiều ảnh hơn phải tự mở đi mở lại app.
     - Nâng cấp: Triển khai vòng lặp liên tục (`Continuous Batch Queue`) xử lý toàn bộ số ảnh chưa sao lưu theo từng lô 10 ảnh (vừa tối ưu giải phóng RAM WebKit trên iPhone, vừa đảm bảo sao lưu xuyên suốt 100% đến bức ảnh cuối cùng: 1..10, 11..20, ... đến hết).
  2. Nâng giới hạn quét thư viện Camera Roll:
     - Tăng từ 60 ảnh lên 200 ảnh mới nhất trong PhotoKit để hỗ trợ người dùng có số lượng lớn ảnh mới chụp chưa sao lưu.
  3. Cải tiến bộ đếm an toàn Watchdog:
     - Thay thế timeout cố định 25s bằng Watchdog tự động reset mỗi khi có tiến trình ảnh mới được tải lên (`resetWatchdog()`), chỉ tự giải phóng nếu kết nối mạng Telegram bị đơ cứng quá 45 giây mà không có bất kỳ chuyển động nào.
  4. Nâng cấp số hiệu bản dựng lên `CloudPhotos v1.3 • Build 15`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/autoSyncService.ts`: Tăng giới hạn quét lên 200 ảnh, bổ sung vòng lặp lô `for (batchStart = 0; ... BATCH_SIZE = 10)` xử lý liên tục cho đến khi hoàn tất toàn bộ danh sách `unsynced`.
  - `ios-photo-app/src/App.tsx`: Nâng cấp cơ chế Watchdog tự động reset theo tiến độ tải ảnh (`resetWatchdog()`).
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng version text lên `v1.3 • Build 15`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `15`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 14)] - 2026-11-13
- **Commit SHA**: `0296857`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi "Vừa hoàn tất sao lưu gần đây" khi người dùng bật tắt sao lưu tự động:
     - Xóa bỏ tình trạng xung đột chạy đua (Race Condition) giữa hàm Toggle `handleAutoSyncChange` và `useEffect([autoSync])`. Dùng `initialSyncDoneRef` đảm bảo app chỉ kích hoạt quét ngầm 1 lần duy nhất khi khởi động.
     - Bổ sung cờ `{ force: true }` khi người dùng chủ động bật công tắc hoặc bấm nút "Quét & Đồng bộ ảnh ngay". Khi có cờ này, hệ thống bỏ qua hoàn toàn cơ chế debounce 3s và không bao giờ báo "Vừa hoàn tất sao lưu gần đây".
  2. Khắc phục triệt để lỗi không quét hay sao lưu lại khi đã xóa ảnh trên Telegram:
     - Tái thiết kế cơ chế Đối soát hai chiều (Two-Way Cloud Reconciliation): So sánh trực tiếp danh sách ảnh trên Camera Roll của iPhone với dữ liệu đám mây Telegram (`existingPhotos` / IndexedDB).
     - Loại bỏ việc "chết cứng" danh sách ID trong `localStorage`: Khi ảnh trên iPhone không còn tồn tại trên Telegram (do người dùng xóa ảnh để test hoặc tải lại), hệ thống tự động loại bỏ ID khỏi `syncedIds` để sẵn sàng sao lưu lại.
     - Khi xóa ảnh trong app (`onDeletePhoto` hoặc `handleExecuteDeleteBatch`), tự động dọn dẹp ID tương ứng qua `removeSyncedDeviceIdsByFilenames`.
     - Thêm nút **"Làm mới lịch sử & Quét lại từ đầu"** (`RotateCcw`) và tự động reset lịch sử khi người dùng bấm "Xóa bộ nhớ đệm".
  3. Bảo đảm an toàn tuyệt đối cho tính năng "Giải phóng dung lượng iPhone" (`freeUpDeviceStorage`): Chỉ cho phép dọn dẹp các bức ảnh đã được xác thực 100% đang có trên Telegram.
  4. Nâng cấp phiên bản lên `CloudPhotos v1.3 • Build 14`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/autoSyncService.ts`: Bổ sung đối soát hai chiều Telegram, hỗ trợ `options.force`, bỏ debounce khi người dùng thao tác chủ động, thêm các helper `resetSyncedDeviceIds`, `removeSyncedDeviceIds`, `removeSyncedDeviceIdsByFilenames`.
  - `ios-photo-app/src/App.tsx`: Ngăn chặn race condition giữa toggle và effect bằng `initialSyncDoneRef`, truyền `options.force`, dọn dẹp synced IDs khi xóa ảnh đơn lẻ hoặc hàng loạt.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Thêm nút "Làm mới lịch sử & Quét lại từ đầu", reset lịch sử khi xóa cache, nâng cấp version text lên Build 14.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Nâng `CURRENT_PROJECT_VERSION` lên `14`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 13)] - 2026-11-13
- **Commit SHA**: `a894424`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi crash app và không load được ảnh:
     - Gỡ bỏ hoàn toàn ActivityKit native / Widget Extension: Apple quy định tính năng Live Activities & App Extension bắt buộc phải có chứng chỉ Apple Developer trả phí với entitlement đặc thù (`com.apple.developer.activitykit`). Khi cài sideload qua TrollStore / Sideloadly / AltStore bằng chứng chỉ miễn phí, việc gọi ActivityKit sẽ bị iOS kernel / SpringBoard ngắt tiến trình (SIGKILL/SIGABRT) gây crash app và nghẽn luồng tải ảnh từ Telegram.
     - Thay thế bằng các native stub an toàn (`startLiveActivity`, `updateLiveActivity`, `endLiveActivity` luôn resolve success ngay lập tức), loại bỏ 100% nguyên nhân crash.
  2. Khắc phục lỗi viên thuốc nổi che khuất thanh trạng thái (đồng hồ, pin) và banner bị treo vĩnh viễn:
     - Xóa bỏ Dynamic Island pill nổi (`fixed top-2.5`) gây đè lên đồng hồ và cụm tai thỏ/đảo của iPhone.
     - Cải tiến `executeAutoSync`: Khi app mở hoặc resume từ nền mà không có ảnh mới cần tải, tiến trình đối soát chạy hoàn toàn ngầm và im lặng, KHÔNG BAO GIỜ hiện chữ "Đang kiểm tra thư viện iPhone..." làm rác màn hình.
     - Chỉ hiển thị banner tiến trình khi thực sự có ảnh đang tải lên Telegram (`current/total`), và tự động ẩn ngay khi tải xong.
     - Bổ sung bộ đếm an toàn 25 giây tự động giải phóng lock và ẩn banner nếu mạng bị treo, đảm bảo giao diện không bao giờ bị đơ.
  3. Đảm bảo Thư viện ảnh luôn hiển thị tức thì (< 50ms) từ IndexedDB và không bao giờ bị nghẽn bởi tiến trình sao lưu.
  4. Nâng cấp phiên bản lên `CloudPhotos v1.3 • Build 13`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Thay thế `LiveActivityManager` bằng stub an toàn không gọi ActivityKit.
  - `ios-photo-app/ios/App/App/Info.plist`: Xóa `NSSupportsLiveActivities` tránh vi phạm sandbox của iOS.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Loại bỏ các file ActivityKit, nâng `CURRENT_PROJECT_VERSION` lên `13`.
  - `.github/workflows/build-ipa.yml`: Loại bỏ bước cài đặt Widget Extension.
  - `ios-photo-app/src/App.tsx`: Xóa pill nổi đè thanh trạng thái, tối ưu `executeAutoSync` chạy êm khi không có ảnh mới, thêm timeout 25s an toàn.
  - `ios-photo-app/src/services/autoSyncService.ts`: Bỏ các lệnh gọi Live Activity.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp số hiệu bản dựng lên `v1.3 (Build 13)`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 12)] - 2026-11-13
- **Commit SHA**: `ea16993`
- **Mục tiêu**:
  1. Triển khai tính năng **iOS Live Activities & Dynamic Island** cho tiến trình sao lưu ảnh ngầm:
     - Hiển thị trực tiếp tiến trình sao lưu (số lượng ảnh, phần trăm hoàn thành %, tên file ảnh đang tải, thanh tiến trình gradient) trên **Màn hình khóa (Lock Screen Widget)** và **Dynamic Island** (Compact Leading/Trailing, Minimal, và Expanded) giống các app giao đồ ăn / thể thao hàng đầu.
     - Tích hợp `UIBackgroundTaskIdentifier` (`UIApplication.shared.beginBackgroundTask`) tự động duy trì quyền thực thi CPU khi người dùng khóa màn hình hoặc chuyển sang ứng dụng khác, đảm bảo các bức ảnh đang tải lên Telegram không bị iOS ngắt ngang.
     - Cấu hình `Info.plist` với `NSSupportsLiveActivities = YES`, `NSSupportsLiveActivitiesFrequentUpdates = YES`, và `UIBackgroundModes` (`fetch`, `processing`).
     - Tích hợp Widget Extension target (`BackupWidget`) với SwiftUI + WidgetKit + ActivityKit trong quy trình CI/CD.
  2. Bổ sung giao diện **In-App Dynamic Island Capsule** nổi trực tiếp ở đầu ứng dụng khi sao lưu ngầm đang diễn ra, mang lại trải nghiệm mượt mà và trực quan xuyên suốt các tab.
  3. Nâng cấp số hiệu bản dựng lên `CloudPhotos v1.3 • Build 12`.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/BackupActivityAttributes.swift`: Tạo cấu trúc `BackupActivityAttributes` và `ContentState` dùng chung cho App và Widget Extension.
  - `ios-photo-app/ios/App/App/LiveActivityManager.swift`: Quản lý vòng đời Live Activity (`startActivity`, `updateActivity`, `endActivity`) kết hợp `beginBackgroundTask`.
  - `ios-photo-app/ios/App/BackupWidget/BackupWidget.swift`: Thiết kế giao diện SwiftUI cho Lock Screen banner và Dynamic Island (Leading, Trailing, Bottom, Compact, Minimal).
  - `ios-photo-app/ios/App/BackupWidget/Info.plist`: Cấu hình WidgetKit extension.
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Bổ sung native methods `startLiveActivity`, `updateLiveActivity`, `endLiveActivity` trong `PhotoSync`.
  - `ios-photo-app/ios/App/App/Info.plist`: Cấp quyền `NSSupportsLiveActivities`, `NSSupportsLiveActivitiesFrequentUpdates` và `UIBackgroundModes`.
  - `ios-photo-app/ios/setup_widget.rb`: Tự động cấu hình Widget Extension target và Embed Foundation Extensions trong `App.xcodeproj`.
  - `.github/workflows/build-ipa.yml`: Tích hợp script cấu hình Widget Extension vào pipeline build Xcode.
  - `ios-photo-app/src/services/autoSyncService.ts`: Tích hợp gọi `PhotoSync.startLiveActivity`, `updateLiveActivity` và `endLiveActivity` trong luồng sao lưu.
  - `ios-photo-app/src/App.tsx`: Hiển thị in-app Dynamic Island capsule pill sang trọng khi đang sao lưu ngầm.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp phiên bản lên `v1.3 (Build 12)` và ghi chú hỗ trợ Live Activity.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `12`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 11)] - 2026-11-13
- **Commit SHA**: `b6fed74`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi tự động sao lưu bị lặp lại 2 lần (Duplicate Uploads):
     - Thiết lập Mutex Lock đa tầng (`isAutoSyncRunning` trong service và `isSyncingRef` trong React) ngăn chặn tuyệt đối tình trạng chạy đồng thời giữa `useEffect` khi mở app và sự kiện `appStateChange`.
     - Thêm cơ chế Debounce 2.5 giây khi app quay lại từ nền (Resume) để ổn định trạng thái.
     - Đánh dấu trước các ID ảnh (`syncedIds.add`) ngay khi chuẩn bị tải lên thay vì đợi sau khi tải xong mới lưu, loại bỏ khoảng hở thời gian gây trùng lặp.
     - Lọc trùng lặp `existingIds` trước khi cập nhật mảng `photos` trong giao diện.
  2. Khắc phục triệt để lỗi ảnh đã xóa khỏi Thư viện ảnh iPhone vẫn bị thêm lại Telegram:
     - Trong PhotoKit native (`AppDelegate.swift`): chuyển đổi truy vấn ảnh sang Album Camera Roll chính xác `smartAlbumUserLibrary` kèm bộ lọc `mediaType == image AND isHidden == NO`. Khi người dùng xóa ảnh trên iPhone, PhotoKit sẽ loại bỏ ngay khỏi album này và không bao giờ đọc lại các ảnh trong Thùng rác / "Đã xóa gần đây".
     - Trong `autoSyncService.ts`: Đối soát tự động với danh sách ảnh đang có trên Kênh Telegram (`existingPhotos`), nếu ảnh đã có trên Telegram thì tự động ghi nhớ ID để không bao giờ tải lại.
     - Sửa logic `freeUpDeviceStorage`: TUYỆT ĐỐI GIỮ NGUYÊN các ID ảnh đã dọn dẹp trong `syncedDeviceIds` để các ảnh đã xóa khỏi máy vĩnh viễn không bị quét lại.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Cập nhật `getRecentPhotos` sử dụng `smartAlbumUserLibrary` và trả kèm `filename` gốc.
  - `ios-photo-app/src/services/autoSyncService.ts`: Bổ sung Mutex Lock `isAutoSyncRunning`, debounce 3s, đối soát `existingPhotos`, pre-mark batch IDs và giữ nguyên ID khi giải phóng bộ nhớ máy.
  - `ios-photo-app/src/App.tsx`: Thêm `isSyncingRef`, truyền `photos` vào `runAutoSync` để đối soát, deduplicate trước khi update state và debounce 2.5s trong `appStateChange`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp số hiệu bản dựng lên `CloudPhotos v1.3 • Build 11`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `11`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 10)] - 2026-11-13
- **Commit SHA**: `81e32b0`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi biên dịch Xcode trong CI/CD GitHub Actions: `AppDelegate.swift:183:45: error: value of type 'PHPhotoLibrary' has no member 'presentLimitedLibraryPicker'`.
  2. Bổ sung `import PhotosUI` vào `AppDelegate.swift` (phương thức mở picker chọn ảnh giới hạn `presentLimitedLibraryPicker(from:)` của Apple PhotoKit nằm trong framework `PhotosUI` chứ không nằm trong framework cơ sở `Photos`).
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Thêm `import PhotosUI`.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Nâng cấp số hiệu bản dựng lên `CloudPhotos v1.3 • Build 10`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `10`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 9)] - 2026-11-13
- **Commit SHA**: `246e746`
- **Mục tiêu**:
  1. Fix triệt để lỗi `"PhotoSync" plugin is not implemented on ios` bằng giải pháp bảo vệ 3 tầng (Triple-layer Redundancy):
     - Tầng JS: Triển khai fallback bridge trực tiếp trong `registerPlugin("PhotoSync", { ios: ... })` gọi thẳng `window.Capacitor.nativePromise` / `window.Capacitor.Plugins.PhotoSync`, ngăn chặn hoàn toàn việc `@capacitor/core` ném lỗi Unimplemented.
     - Tầng Native Swift: Đăng ký cả 2 định danh `@objc(PhotoSync)` và `@objc(PhotoSyncPlugin)` trong cả `capacitorDidLoad()` và `viewDidLoad()`, đồng thời bổ sung các phương thức `checkPermissions` và `requestPermissions` chuẩn Capacitor.
     - Tầng CI/CD: Tự động inject `"PhotoSync"` và `"PhotoSyncPlugin"` vào `packageClassList` trong `capacitor.config.json` ngay sau bước `npx cap sync ios`.
  2. Thêm tính năng **"Giải phóng dung lượng iPhone" 🧹 (Free Up Space)** chuẩn phong cách Google Photos:
     - Tự động đối soát các ảnh trong Thư viện iPhone đã được tải lên Telegram an toàn (dựa trên danh sách `syncedDeviceIds`).
     - Hiển thị mục chuyên dụng trong Cài đặt với số lượng ảnh có thể dọn dẹp và nút bấm dọn dẹp ngay.
     - Kích hoạt hộp thoại xác nhận gốc của iOS (`PHAssetChangeRequest.deleteAssets`) để người dùng cấp phép xóa ảnh gốc khỏi iPhone an toàn (ảnh được đưa vào mục *Đã xóa gần đây* của máy trong 30 ngày, bảo toàn 100% trên Telegram).
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`:
    - Khởi tạo `@objc(PhotoSync)` và `@objc(PhotoSyncPlugin)` với đầy đủ phương thức `deletePhotos`, `checkPermission/s`, `requestPermission/s`.
    - `ViewController`: Đăng ký plugin trong cả `capacitorDidLoad()` và `viewDidLoad()`.
    - `deletePhotos`: Thực thi `PHAssetChangeRequest.deleteAssets` qua PhotoKit.
  - `ios-photo-app/src/services/autoSyncService.ts`:
    - Thêm fallback implementation cho `registerPlugin("PhotoSync", { ios: ... })`.
    - Bổ sung các hàm trợ giúp: `getFreeableDevicePhotos()` và `freeUpDeviceStorage()`.
  - `ios-photo-app/src/components/SettingsModal.tsx`:
    - Bổ sung Section **"Giải phóng dung lượng iPhone"** (hiển thị số ảnh đã sao lưu, số ảnh có thể dọn dẹp, nút quét lại và nút giải phóng).
    - Cập nhật số hiệu bản dựng lên `CloudPhotos v1.3 • Build 9`.
  - `.github/workflows/build-ipa.yml`:
    - Inject `"PhotoSync"` và `"PhotoSyncPlugin"` vào `packageClassList` của `capacitor.config.json`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`:
    - Tăng `CURRENT_PROJECT_VERSION` lên `9`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 8)] - 2026-11-13
- **Commit SHA**: `53e3745`
- **Mục tiêu**:
  1. Khắc phục triệt để lỗi `"PhotoSync" plugin is not implemented on ios` hiển thị khi thực hiện tự động sao lưu ảnh.
  2. Đăng ký plugin gốc `PhotoSyncPlugin` trực tiếp vào Capacitor Bridge thông qua lớp kế thừa `ViewController: CAPBridgeViewController` trong `capacitorDidLoad()`, đồng thời trỏ `rootViewController` của `SceneDelegate` và `Main.storyboard` sang `ViewController`.
  3. Tối ưu hóa việc đọc dữ liệu ảnh PhotoKit (`getPhotoData`): chuyển đổi ảnh sang định dạng JPEG (chất lượng 88%) để giảm tải RAM, tăng tốc độ tải lên Telegram gấp nhiều lần và tránh lỗi định dạng ảnh HEIC gốc trên thiết bị iOS; lọc bỏ các phản hồi degraded tạm thời từ iCloud PhotoKit.
  4. Nâng cao tính ổn định cho tiến trình sao lưu nền: xử lý ngoại lệ từng ảnh riêng biệt trong batch, hiển thị số lượng ảnh còn lại cần đồng bộ và tiếp tục đồng bộ ngầm mượt mà.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`:
    - Tạo lớp `ViewController: CAPBridgeViewController` ghi đè `capacitorDidLoad()` gọi `bridge?.registerPluginInstance(PhotoSyncPlugin())` đảm bảo plugin luôn được đăng ký trước khi web view khởi tạo.
    - Cải tiến `PhotoSyncPlugin.getPhotoData` hỗ trợ chuyển đổi HEIC sang JPEG tự động, trích xuất tên file gốc bằng `PHAssetResource` và kiểm tra `PHImageResultIsDegradedKey` tránh callback lặp.
    - Bọc `call.resolve` trong `DispatchQueue.main.async` đảm bảo an toàn luồng với các callback của PhotoKit.
  - `ios-photo-app/ios/App/App/SceneDelegate.swift`: Cập nhật `window?.rootViewController = ViewController()`.
  - `ios-photo-app/ios/App/App/Base.lproj/Main.storyboard`: Cập nhật `customClass="ViewController" customModule="App"`.
  - `ios-photo-app/src/services/autoSyncService.ts`: Bổ sung try-catch cho từng ảnh khi đọc dữ liệu và hiển thị số ảnh còn lại sau mỗi lô đồng bộ.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Cập nhật số hiệu bản dựng lên `CloudPhotos v1.3 • Build 8`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `8`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 7)] - 2026-11-13
- **Commit SHA**: `b34e76d`
- **Mục tiêu**:
  1. Nâng cấp PhotoKit Native Plugin yêu cầu quyền truy cập đầy đủ (`PHAccessLevel.readWrite`) cho Thư viện ảnh iPhone để tự động sao lưu toàn bộ máy giống Google Photos; bổ sung nút Mở trực tiếp Cài đặt iPhone và nút Chọn thêm ảnh trong phần Cài đặt của ứng dụng.
  2. Khắc phục triệt để lỗi thẻ Album bị mất ảnh nền / hiện icon chấm hỏi [ ? ] (tự động lấy ảnh đầu tiên trong album có URL hợp lệ của phiên làm việc hiện tại làm ảnh nền bìa, tự động dọn dẹp các link blob: cũ bị hết hạn giữa các session).
  3. Khóa cứng kích thước đồng bộ 56px (`w-[56px] h-[56px]` và `h-[56px]` kèm `shrink-0`) giữa nút Tìm kiếm, nút Thêm và viên nang TabBar, đảm bảo không bị co bóp hay lệch kích cỡ trên mọi kích cỡ màn hình iPhone.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Nâng cấp `PhotoSyncPlugin` sử dụng `PHPhotoLibrary.requestAuthorization(for: .readWrite)` chuẩn iOS 14+, bổ sung phương thức `openSettings` mở trực tiếp trang cấp quyền của CloudPhotos trên iPhone và `presentLimitedPicker` cho phép chọn thêm ảnh khi ở chế độ Limited.
  - `ios-photo-app/ios/App/App/Info.plist`: Cập nhật mô tả `NSPhotoLibraryUsageDescription` xin quyền truy cập toàn bộ thư viện ảnh để tự động sao lưu nền giống Google Photos.
  - `ios-photo-app/src/services/autoSyncService.ts`: Mở rộng interface quyền (`status`, `isFullAccess`, `openNativeSettings`, `presentLimitedLibraryPicker`), kiểm tra chi tiết trạng thái Limited và hướng dẫn người dùng chuyển sang "Tất cả ảnh".
  - `ios-photo-app/src/services/albumStorage.ts`: Bổ sung hàm `getAlbumCoverUrl` tự động lấy ảnh đầu tiên trong album làm ảnh nền bìa, tự động lọc và xóa các chuỗi blob URL cũ đã hết hạn.
  - `ios-photo-app/src/types/index.ts`: Thêm `coverPhotoId?: string | number` vào `UserAlbum`.
  - `ios-photo-app/src/App.tsx`: Cập nhật hiển thị thẻ Album sử dụng `getAlbumCoverUrl` và bổ sung `onError` fallback an toàn.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Thêm bảng hướng dẫn cấp quyền và 2 nút thao tác nhanh: **[Mở Cài đặt iPhone]** (chọn Tất cả ảnh) và **[Chọn thêm ảnh]**.
  - `ios-photo-app/src/components/TabBar.tsx`: Thêm `shrink-0` cố định cho cả viên nang TabBar và cụm nút Thêm/Tìm kiếm 56px.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `7`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 6)] - 2026-11-13
- **Commit SHA**: `a277739`
- **Mục tiêu**:
  1. Đồng bộ kích thước nút Thêm (+) và Tìm kiếm bằng tuyệt đối 56px với chiều cao của viên nang TabBar, đảm bảo độ cong tròn bán kính 28px và đường thẳng đáy cân đối 100%.
  2. Triển khai hoàn chỉnh tính năng Tự động quét và sao lưu ảnh từ Thư viện iPhone (Camera Roll) lên Telegram qua PhotoKit Native Plugin (`PhotoSyncPlugin`) khi mở app hoặc resume từ nền, không cần phải chọn ảnh thủ công.
  3. Khắc phục triệt để lỗi mất ảnh / hiển thị "Chưa có ảnh nào trong kho" khi chuyển tab hoặc vuốt qua lại (tự động reset bộ lọc khi chạm vào tab Thư viện, tách biệt từ khóa tìm kiếm chỉ áp dụng cho tab Search, bổ sung chip thông báo bộ lọc đang bật kèm nút xóa lọc nhanh, ngăn chặn việc ghi đè rỗng mảng ảnh khi load nền).
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/TabBar.tsx`: Cố định chiều cao `h-[56px]` cho thanh điều hướng TabBar và đặt kích thước nút Thêm `+` và Tìm kiếm chuẩn xác `w-[56px] h-[56px]`, tạo độ cân bằng thị giác tuyệt đối.
  - `ios-photo-app/ios/App/App/AppDelegate.swift`: Tích hợp `PhotoSyncPlugin` (`CAPPlugin`, `CAPBridgedPlugin`) sử dụng Apple PhotoKit (`PHPhotoLibrary`, `PHAsset`) cho phép quét tự động các ảnh mới nhất từ Camera Roll của iPhone mà không cần hộp thoại chọn ảnh.
  - `ios-photo-app/src/services/autoSyncService.ts`: Xây dựng dịch vụ quản lý đồng bộ ảnh nền: kiểm tra quyền, phát hiện ảnh mới chưa sao lưu, chuyển đổi dữ liệu và tự động upload lên Telegram Kênh "Kho ảnh đồng bộ Telegram".
  - `ios-photo-app/src/App.tsx`:
    - Tích hợp `handleTabChange`: khi chạm vào tab Thư viện, tự động xóa bộ lọc đang áp dụng và khôi phục hiển thị toàn bộ kho ảnh.
    - Sửa logic `filteredPhotos`: chỉ lọc theo `searchQuery` khi đang ở tab Search, không làm ẩn ảnh vô lý trong Thư viện.
    - Sửa hàm `loadPhotos`: không ghi đè mảng rỗng nếu trong cache IndexedDB đang có ảnh.
    - Tích hợp `executeAutoSync` khi khởi động ứng dụng và khi app quay lại từ background (`App.addListener('appStateChange')`).
    - Nút "Đồng bộ ngay bây giờ" trong Cài đặt kích hoạt tiến trình sao lưu nền thực sự thay vì mở file picker thủ công.
    - Bổ sung chip thông báo bộ lọc `Đang lọc: {activeFilter} ✕` và banner tiến trình đồng bộ ngầm trên màn hình Thư viện.
  - `ios-photo-app/src/components/PhotoGrid.tsx`: Bổ sung thông điệp rõ ràng khi danh sách ảnh rỗng do bộ lọc kèm nút "Xem tất cả ảnh Thư viện" để người dùng không bị kẹt.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Đồng bộ số hiệu bản dựng `CloudPhotos v1.3 • Build 6`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `6`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 5)] - 2026-11-13
- **Commit SHA**: `3e567cb`
- **Mục tiêu**: Tinh chỉnh và sửa triệt để lỗi vỡ layout TabBar (loại bỏ chữ text bên dưới icon để chuyển sang thiết kế Icon-Only Floating Dock hiện đại, loại bỏ hoàn toàn tình trạng rớt dòng chữ và tràn viên nang active), đồng thời cân bằng kích thước các nút nổi Thêm (+) và Tìm kiếm để tạo sự đồng bộ cân đối trên màn hình iPhone.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/TabBar.tsx`:
    - Chuyển 4 tab chính (Thư viện, Kỷ niệm, Album, Cài đặt) sang dạng **Icon-Only**: mỗi tab là một nút tròn tỉ lệ 1:1 (`w-12 h-12`), loại bỏ chữ nhãn text phía dưới giúp loại trừ 100% hiện tượng chữ bị bẻ xuống 2 dòng (*"Thư \n viện"*, *"Kỷ \n niệm"*, *"Cài \n đặt"*).
    - Tab active hiển thị dạng viên nang tròn hoàn hảo (`rounded-full`), không còn bị phình hay lồi ra ngoài viền thanh dock.
    - Cân chỉnh kích thước 2 nút tròn nổi bên phải (Thêm `+` và Tìm kiếm) về `52px × 52px` để thẳng hàng đáy hoàn hảo với viên nang điều hướng chính.
    - Giữ nguyên đầy đủ `title` và `aria-label` cho trợ năng và nhận diện.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Đồng bộ số hiệu bản dựng `CloudPhotos v1.3 • Build 5`.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `5`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.3 (Build 4)] - 2026-11-13
- **Commit SHA**: `86d02d8`
- **Mục tiêu**: Tái thiết kế toàn diện khu vực Header theo phong cách Apple Photos iOS 18 (loại bỏ thanh phân đoạn cũ, đổi tên thành "Thư viện" kèm hiển thị khoảng thời gian lớn), tích hợp Menu popover kính mờ chuẩn iOS (Sắp xếp theo Đã thêm gần đây / Ngày chụp có dấu tích, Lọc nội dung, Tùy chọn xem), bổ sung chế độ Chọn ("Chọn" / "Xong") và Xóa hàng loạt nhiều ảnh cùng một lần trên cả Telegram Channel và IndexedDB, đồng thời phóng to typography và toàn bộ nút bấm cảm ứng (TabBar, Floating Button, Header) giúp thao tác ngón tay cực kỳ dễ dàng.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/components/Header.tsx`: Tái thiết kế theo iOS 18 Photos:
    - Loại bỏ triệt để thanh phân đoạn (Tất cả / Hôm nay / Tuần này / Yêu thích / Album) phía trên ảnh.
    - Tiêu đề chữ lớn **"Thư viện"** (`text-3xl sm:text-4xl font-extrabold`) kèm dòng phụ đề ngày tháng (e.g. `19 thg 8 – 10 thg 9, 2026`).
    - Nút tròn kính mờ Frosted Glass 3 gạch ngang (`w-11 h-11`) mở Menu Popover chuẩn iOS 18: Sắp xếp theo Đã thêm gần đây / Sắp xếp theo Ngày chụp có dấu tích bên trái, mục Lọc nội dung và Tùy chọn xem mở rộng.
    - Nút viên nang kính mờ lớn **"Chọn" / "Xong"** (`px-5 py-2.5 text-base font-bold`) chuyển đổi chế độ chọn ảnh.
  - `ios-photo-app/src/components/PhotoGrid.tsx`: Bổ sung chế độ chọn ảnh (`isSelectMode`), vòng tròn checkmark xanh dương viền kép trên từng ảnh được chọn, phóng to tiêu đề ngày nhóm ảnh (`text-lg sm:text-xl font-black`).
  - `ios-photo-app/src/components/TabBar.tsx`: Phóng to thanh điều hướng đáy (chiều cao 64px, nhãn `text-xs font-bold`, icon 24px) cùng 2 nút nổi hành động Thêm (+) và Tìm kiếm (62px x 62px, icon 28px).
  - `ios-photo-app/src/services/photoStorage.ts`: Bổ sung hàm `removeMultiplePhotosFromCache(messageIds)` thu hồi Blob URL và xóa sạch các bản ghi ảnh khỏi IndexedDB trong 1 giao dịch duy nhất.
  - `ios-photo-app/src/services/telegramClient.ts`: Bổ sung hàm `deleteMultipleTelegramPhotos(config, messageIds)` thực hiện xóa đồng loạt tin nhắn trên Telegram qua GramJS MTProto `client.deleteMessages(peer, ids, { revoke: true })`.
  - `ios-photo-app/src/App.tsx`: Tích hợp toàn diện logic Chế độ chọn (`isSelectMode`, `selectedPhotoIds`), tính toán dải ngày tự động, Action Bar đáy nổi hiển thị số ảnh đã chọn, nút Chọn tất cả / Bỏ chọn, nút Yêu thích hàng loạt và Xóa hàng loạt kèm Action Sheet xác nhận.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Đồng bộ số hiệu phiên bản `CloudPhotos v1.3 • Build 4` và tên tác giả Diễn Nguyễn.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `4`, `MARKETING_VERSION` lên `1.3`.
  - `ios-photo-app/package.json`: Tăng version lên `1.3.0`.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.2 (Build 3)] - 2026-11-13
- **Commit SHA**: `a3c71aa`
- **Mục tiêu**: Nâng cấp toàn diện logic Album chuẩn Apple Photos (tạo album tùy chỉnh, thêm/chọn ảnh từ kho hoặc import máy), thiết kế bộ App Icon mới phong cách Đám mây kính mờ Frosted Glass + Cánh hoa sắc màu trên nền Midnight Navy, cập nhật thông tin tác giả Diễn Nguyễn, bổ sung chức năng Tự động sao lưu nền (Auto-Sync) và tối ưu giao diện Cài đặt thu gọn dạng Accordion/Drilldown.
- **Chi tiết thay đổi**:
  - `ios-photo-app/src/services/albumStorage.ts`: Khởi tạo dịch vụ quản lý User Custom Albums (tạo mới, thêm ảnh từ kho, gỡ ảnh, xóa album, đọc từ persistent storage).
  - `ios-photo-app/src/types/index.ts`: Bổ sung kiểu `UserAlbum`.
  - `ios-photo-app/src/App.tsx`: Tái cấu trúc Tab Album theo trải nghiệm Apple Photos mặc định, thêm Modal tạo Album, Modal chọn nhiều ảnh có Checkmark, hỗ trợ tải ảnh trực tiếp vào từng Album riêng biệt; tích hợp tính năng Auto-Sync nền.
  - `ios-photo-app/ios/App/App/Assets.xcassets/AppIcon.appiconset/`: Thiết kế và xuất mới toàn bộ kích cỡ icon iOS chất lượng cao mang biểu tượng Đám mây kính mờ Frosted Glass kết hợp cánh hoa quang phổ Apple/Google Photos trên nền Midnight Navy.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Tối ưu hóa giao diện Cài đặt cực kỳ gọn gàng với kiến trúc Accordion (chỉ bung ra chi tiết khi người dùng chạm vào), thêm mục "Sao lưu & Đồng bộ tự động", cập nhật thông tin tác giả Diễn Nguyễn (`CloudPhotos v1.2 • Build 3 • Made with ❤️ by Diễn Nguyễn`).
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `3`, `MARKETING_VERSION` lên `1.2`.
  - `ios-photo-app/package.json`: Tăng version lên `1.2.0`.
  - `README.md`: Cập nhật thông tin tác giả Diễn Nguyễn.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.1 (Build 2)] - 2026-11-13
- **Commit SHA**: `44aedae`
- **Mục tiêu**: Khắc phục lỗi upload ảnh & crash camera chụp ảnh trên iOS, tái thiết kế Cài đặt dạng Grouped thu gọn mục Telegram, thêm Dark/Light Mode thủ công, bổ sung thông tin tác giả Nguyễn Điền và bảo mật Bot Token.
- **Chi tiết thay đổi**:
  - `ios-photo-app/ios/App/App/Info.plist`: Bổ sung `NSCameraUsageDescription` và `NSMicrophoneUsageDescription` ngăn chặn crash ứng dụng (SIGABRT) khi người dùng chụp ảnh/quay video từ thiết bị iOS. Dọn dẹp key trùng lặp.
  - `ios-photo-app/src/services/uploadService.ts`: Bọc buffer vào GramJS `CustomFile` chuẩn xác, tự động resolve channel qua `getDialogs` / `autoDetectChannel`, giới hạn `workers: 1` cho độ ổn định tối đa trên mobile, bắt lỗi và hiển thị toast chi tiết.
  - `ios-photo-app/src/components/SettingsModal.tsx`: Tái thiết kế giao diện theo phong cách Apple Settings:
    - Thu nhỏ mục cấu hình Telegram thành Accordion/Item gọn gàng kèm badge trạng thái ("Đã kết nối" / "Chưa đăng nhập").
    - Thêm bộ chọn giao diện Dark Mode / Light Mode / Auto System dạng Segmented Control.
    - Thêm mục Giới thiệu, phiên bản `v1.1 (Build 2)` và thông tin nhà phát triển Nguyễn Điền.
    - Hiển thị footer phiên bản `CloudPhotos v1.1 • Build 2`.
  - `ios-photo-app/src/App.tsx`: Tích hợp quản lý Theme (Dark/Light/Auto), bổ sung iOS Action Sheet khi bấm dấu (+) để chọn giữa "Chọn từ Thư viện ảnh" và "Chụp ảnh mới (Camera)" an toàn, đồng bộ màu sắc theme trên toàn bộ ứng dụng.
  - `ios-photo-app/src/components/Header.tsx`, `TabBar.tsx`, `PhotoGrid.tsx`: Đồng bộ giao diện Dark Mode / Light Mode thích ứng.
  - `ios-photo-app/src/services/telegramClient.ts`: Loại bỏ Bot Token nhạy cảm hardcode, chuyển sang lưu trữ an toàn trong localStorage.
  - `ios-photo-app/src/App.css`: Dọn dẹp toàn bộ mã CSS dư thừa của Vite template.
  - `ios-photo-app/ios/App/App.xcodeproj/project.pbxproj`: Tăng `CURRENT_PROJECT_VERSION` lên `2`, `MARKETING_VERSION` lên `1.1`.
  - `ios-photo-app/package.json`: Tăng version lên `1.1.0`.
  - `.github/workflows/build-ipa.yml`: Tích hợp tự động phát hành Release `latest` kèm link tải trực tiếp 1-chạm file `CloudPhotos.ipa` không cần tìm trên GitHub.
  - `PROJECT_RULES.md`: Bổ sung Điều 5 quy định bắt buộc cung cấp link tải trực tiếp file IPA sau mỗi lần build.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```

---

## [v1.0 (Build 1)] - 2026-11-13
- **Commit SHA**: `432af06`
- **Mục tiêu**: Khởi tạo dự án Cloud-Photos độc lập (Google Photos trên nền Telegram), tích hợp bộ quy chuẩn `PROJECT_RULES.md`, hệ thống chọn và tải ảnh Camera Roll lên Kênh Telegram "Kho ảnh đồng bộ Telegram", lưu trữ IndexedDB tức thì và giao diện chuẩn Apple Photos.
- **Chi tiết thay đổi**:
  - `PROJECT_RULES.md`: Thiết lập 5 điều khoản kỷ luật bất di bất dịch cho Cloud-Photos.
  - `ios-photo-app/`: Toàn bộ hạ tầng React 19 + TypeScript + Vite + Tailwind CSS v4 + Capacitor 8 iOS.
  - `ios-photo-app/src/services/uploadService.ts`: Module chọn ảnh và upload ảnh/video từ máy lên Telegram MTProto kèm tiến trình.
  - `ios-photo-app/src/services/telegramClient.ts`: Tự động tìm kiếm và kết nối Kênh "Kho ảnh đồng bộ Telegram", tải ảnh và đồng bộ đám mây.
  - `ios-photo-app/src/services/photoStorage.ts`: Bộ nhớ đệm IndexedDB cục bộ giúp mở app xem ảnh tức thì.
  - `.github/workflows/build-ipa.yml`: Tự động đóng gói file `.ipa` trên macOS runner.
- **Lệnh hoàn tác mẫu (Rollback)**:
  ```bash
  git revert HEAD --no-edit
  ```
