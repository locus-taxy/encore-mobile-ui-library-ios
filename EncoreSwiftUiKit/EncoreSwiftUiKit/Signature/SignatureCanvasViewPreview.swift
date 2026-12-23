import SwiftUI
import UIKit

#Preview("Signature-Empty") {
    SignatureCanvasView(signatureURL: nil, onSignatureSelected: { _ in })
        .padding(24)
}

#Preview("Signature-Filled") {
    SignatureCanvasView(
        signatureURL: SignaturePreviewImage.url,
        onSignatureSelected: { _ in },
        onRemoveSignature: {}
    )
    .padding(24)
}

/// A signature rendered to a temp file so the preview works offline.
private enum SignaturePreviewImage {
    static let url: URL = {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("encore-signature-preview.png")
        let size = CGSize(width: 320, height: 120)
        let image = UIGraphicsImageRenderer(size: size).image { ctx in
            UIColor.white.setFill()
            ctx.fill(CGRect(origin: .zero, size: size))
            let stroke = UIBezierPath()
            stroke.lineWidth = 2
            stroke.move(to: CGPoint(x: 40, y: 80))
            stroke.addCurve(
                to: CGPoint(x: 160, y: 60),
                controlPoint1: CGPoint(x: 70, y: 10),
                controlPoint2: CGPoint(x: 110, y: 110)
            )
            stroke.addCurve(
                to: CGPoint(x: 280, y: 50),
                controlPoint1: CGPoint(x: 200, y: 20),
                controlPoint2: CGPoint(x: 240, y: 100)
            )
            UIColor.black.setStroke()
            stroke.stroke()
        }
        try? image.pngData()?.write(to: url)
        return url
    }()
}
