import SwiftUI
#if canImport(UIKit)
import UIKit
#elseif canImport(AppKit)
import AppKit
#endif

/// True when the asset catalog has an image with this name (photos are added after export from Figma).
func trekImageExists(_ name: String) -> Bool {
    #if canImport(UIKit)
    return UIImage(named: name) != nil
    #elseif canImport(AppKit)
    return NSImage(named: name) != nil
    #else
    return false
    #endif
}

/// Renders a named photo asset, falling back to a placeholder tile when the
/// JPG hasn't been dropped into the asset catalog yet (see WYLDDiscover.xcassets/README.md).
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
                    .font(.system(size: 36))
                    .foregroundStyle(.white.opacity(0.25))
            }
        }
    }
}

/// Swipeable carousel through a trek's photo set with page dots.
struct TrekPhotoCarousel: View {
    let photo: DiscoverPhoto
    @State private var page = 0

    var body: some View {
        ZStack(alignment: .bottom) {
            TabView(selection: $page) {
                ForEach(Array(photo.imageNames.enumerated()), id: \.offset) { index, name in
                    TrekPhotoView(imageName: name)
                        .tag(index)
                }
            }
            #if os(iOS)
            .tabViewStyle(.page(indexDisplayMode: .never))
            #endif

            HStack(spacing: 5) {
                ForEach(photo.imageNames.indices, id: \.self) { index in
                    Capsule()
                        .fill(Color.white.opacity(index == page ? 0.9 : 0.4))
                        .frame(width: index == page ? 14 : 5, height: 5)
                }
            }
            .padding(.bottom, 10)
            .animation(.easeOut(duration: 0.2), value: page)
        }
    }
}
