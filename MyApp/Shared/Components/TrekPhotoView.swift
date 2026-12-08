import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

// Shows a photo from the asset catalog, or a grey mountain placeholder if it's missing.
struct TrekPhotoView: View {
    let imageName: String

    var body: some View {
        if trekImageExists(imageName) {
            // Fill the proposed frame without letting the photo's aspect ratio widen the parent.
            Color.clear
                .overlay {
                    Image(imageName)
                        .resizable()
                        .scaledToFill()
                }
                .clipped()
        } else {
            ZStack {
                Color.wyld.photoPlaceholder
                Image(systemName: "mountain.2.fill")
                    .font(NewspaperFont.system(size: 36))
                    .foregroundStyle(.white.opacity(0.25))
            }
        }
    }
}
