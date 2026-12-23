import SwiftUI
import UIKit

#Preview("ImagePicker-Empty") {
    ImagePickerView(imageURLs: [], onImageSelected: { _ in })
        .padding(24)
}

#Preview("ImagePicker-Filled") {
    ImagePickerView(
        imageURLs: [ImagePickerPreviewImage.url],
        onImageSelected: { _ in },
        onRemoveImage: { _ in }
    )
    .padding(24)
}

#Preview("ImagePicker-Multiple") {
    ImagePickerView(
        imageURLs: [ImagePickerPreviewImage.url, ImagePickerPreviewImage.url],
        onImageSelected: { _ in },
        onRemoveImage: { _ in },
        allowMultiple: true
    )
    .padding(24)
}

/// A photo rendered to a temp file so the preview works offline (AsyncImage loads file URLs).
private enum ImagePickerPreviewImage {
    static let url: URL = {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("encore-image-picker-preview.png")
        let size = CGSize(width: 160, height: 160)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.systemTeal.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            UIColor.systemYellow.setFill()
            ctx.cgContext.fillEllipse(in: CGRect(x: 48, y: 32, width: 64, height: 64))
        }
        try? image.pngData()?.write(to: url)
        return url
    }()
}
