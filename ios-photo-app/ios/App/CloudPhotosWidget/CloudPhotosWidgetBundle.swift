import WidgetKit
import SwiftUI

/**
 * Điểm khởi chạy chính của gói Widget Extension (CloudPhotosWidget)
 */
@main
struct CloudPhotosWidgetBundle: WidgetBundle {
    var body: some Widget {
        CloudPhotosDownloadWidget()
    }
}
