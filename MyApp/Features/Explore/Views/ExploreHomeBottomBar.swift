import SwiftUI
import UIKit

// Bottom bar on Explore home: Discover circle and the "Search trails" pill with filters.
struct ExploreHomeBottomBar: View {
    let activeFilters: Int
    let onDiscover: () -> Void
    let onSearch: () -> Void
    let onFilters: () -> Void

    var body: some View {
        HStack(spacing: 12) {
            Button(action: onDiscover) {
                Image(systemName: "safari")
                    .font(NewspaperFont.system(size: 21))
                    .foregroundStyle(ExploreColor.safariIcon)
                    .frame(width: 62, height: 62)
                    .background(pillBackground(Circle()))
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Discover")

            HStack(spacing: 10) {
                Button(action: onSearch) {
                    HStack(spacing: 10) {
                        Image(systemName: "magnifyingglass")
                            .font(NewspaperFont.system(size: 17, weight: .medium))
                            .frame(width: 20, height: 20)
                        Text("Search trails").font(ExploreFont.inter(17))
                    }
                    .foregroundStyle(ExploreColor.searchPlaceholder)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                Rectangle().fill(Color.black.opacity(0.12)).frame(width: 1, height: 22)

                // Filter button at the right end of the pill (smaller than Figma's 52 pt, per review).
                Button(action: onFilters) {
                    Image(systemName: "line.3.horizontal.decrease")
                        .font(NewspaperFont.system(size: 15, weight: .medium))
                        .foregroundStyle(ExploreColor.filterIcon)
                        .frame(width: 40, height: 40)
                        .overlay(alignment: .topTrailing) {
                            if activeFilters > 0 {
                                Text("\(activeFilters)")
                                    .font(NewspaperFont.system(size: 10, weight: .semibold))
                                    .foregroundStyle(.white)
                                    .frame(width: 16, height: 16)
                                    .background(Circle().fill(ExploreColor.primaryButton))
                                    .offset(x: -2, y: 2)
                                    .transition(.scale.combined(with: .opacity))
                            }
                        }
                        .contentShape(Circle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(activeFilters > 0 ? "Filters, \(activeFilters) active" : "Filters")
            }
            .padding(.leading, 20)
            .padding(.trailing, 11)
            .frame(height: 62)
            .frame(maxWidth: .infinity)
            .background(pillBackground(Capsule()))
            .contentShape(Capsule())
            .onTapGesture(perform: onSearch)   // the rest of the pill opens search too
        }
        .padding(.horizontal, 20)
    }

    // White pill background with a thin border.
    private func pillBackground<S: Shape>(_ shape: S) -> some View {
        shape.fill(Color.white.opacity(0.94))
            .overlay(shape.stroke(Color.black.opacity(0.06), lineWidth: 1))
            .exploreShadow(opacity: 0.12, radius: 10, y: 6)
    }
}
