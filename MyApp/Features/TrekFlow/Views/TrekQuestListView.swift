import SwiftUI
import CoreLocation

// "All 5 quests" (sample list) — pushed from the quest panel.
struct TrekQuestListView: View {
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 12) {
                    JourneyCircleButton(systemImage: "chevron.left", size: 40, fill: .black.opacity(0.06),
                                        tint: JourneyStyle.mapText, label: "Back") { dismiss() }
                    Text("All 5 quests").font(WyldType.display(26, relativeTo: .title2)).foregroundStyle(JourneyStyle.mapText)
                }
                .padding(.bottom, 16)
                ForEach(TrekQuestItem.all, id: \.title) { quest in
                    VStack(alignment: .leading, spacing: 4) {
                        Text(quest.title).font(NewspaperFont.system(size: 15, weight: .semibold)).foregroundStyle(JourneyStyle.mapText)
                        Text(quest.state).font(.martian(11)).foregroundStyle(JourneyStyle.mapBody)
                    }
                    .padding(.vertical, 14)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .overlay(alignment: .bottom) { Rectangle().fill(TrekColor.line).frame(height: 0.5) }
                }
                Text("Sample quests").font(NewspaperFont.system(size: 12)).foregroundStyle(JourneyStyle.mapBody).padding(.top, 12)
            }
            .padding(20)
        }
        .background(JourneyStyle.sheet.ignoresSafeArea())
        .toolbar(.hidden, for: .navigationBar)
    }
}
