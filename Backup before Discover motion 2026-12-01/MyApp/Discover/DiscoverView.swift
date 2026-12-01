import SwiftUI

struct DiscoverView: View {
    @State private var path = NavigationPath()

    var body: some View {
        NavigationStack(path: $path) {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    header

                    ForEach(Trek.all) { trek in
                        DiscoverCardView(trek: trek) {
                            path.append(trek)
                        }
                        .onTapGesture {
                            path.append(trek)
                        }
                    }
                }
                .padding(.horizontal, 16)
                .padding(.top, 8)
                .padding(.bottom, 24)
            }
            .background(Color.wyld.background)
            .navigationDestination(for: Trek.self) { trek in
                TrekDetailView(trek: trek)
            }
            .navigationBarHidden(true)
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Discover")
                        .font(.system(size: 34, weight: .bold))
                        .foregroundStyle(Color.wyld.textPrimary)
                    Text("Treks, forts and waterfalls near Pune")
                        .font(.system(size: 14))
                        .foregroundStyle(Color.wyld.textSecondary)
                }
                Spacer()
            }
            Text("For you · Hiking, Waterfalls, Viewpoints")
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Color.wyld.forestMid)
        }
    }
}

#Preview {
    DiscoverView()
}
