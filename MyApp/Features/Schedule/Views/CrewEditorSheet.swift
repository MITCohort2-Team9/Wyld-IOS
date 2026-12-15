import SwiftUI
import UIKit

// "Your crew": the invite link to share (like a chat-app invite), and who's on the trek.
// People can only join through the link: there's no way to add or rename anyone here.
// You can remove someone. Done is the only way out, so changes aren't lost by swiping away.
struct CrewEditorSheet: View {
    let invite: TrekInvite
    let onDone: ([String]) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var people: [Person]
    @State private var copied = false

    // One crew row. The id keeps deletion stable when two people share a name.
    private struct Person: Identifiable, Equatable {
        let id = UUID()
        let name: String
    }

    init(names: [String], invite: TrekInvite, onDone: @escaping ([String]) -> Void) {
        self.invite = invite
        self.onDone = onDone
        _people = State(initialValue: names.map { Person(name: $0) })
    }

    private var cleaned: [String] { TrekPlan.cleanCrew(people.map(\.name)) }

    var body: some View {
        NavigationStack {
            List {
                inviteSection
                crewSection
            }
            .navigationTitle("Your crew")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") {
                        onDone(cleaned)
                        dismiss()
                    }
                    .fontWeight(.semibold)
                }
            }
        }
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .interactiveDismissDisabled()
        .sensoryFeedback(.success, trigger: copied) { _, now in now }
    }

    // The link, with Copy and Share.
    private var inviteSection: some View {
        Section {
            VStack(alignment: .leading, spacing: 14) {
                HStack(spacing: 12) {
                    Image(systemName: "link")
                        .font(AppFont.system(size: 15, weight: .semibold))
                        .foregroundStyle(.white)
                        .frame(width: 36, height: 36)
                        .background(Color.wyld.forest, in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                        .accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Invite link · \(invite.code)")
                            .font(AppFont.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.wyld.textPrimary)
                        Text(invite.url.absoluteString)
                            .font(AppFont.system(size: 12, design: .monospaced))
                            .foregroundStyle(Color.wyld.textSecondary)
                            .lineLimit(1)
                            .truncationMode(.middle)
                            .textSelection(.enabled)
                    }
                }
                .accessibilityElement(children: .combine)
                .accessibilityLabel("Invite link, code \(invite.code)")

                HStack(spacing: 10) {
                    Button(action: copy) {
                        Label(copied ? "Copied" : "Copy link", systemImage: copied ? "checkmark" : "doc.on.doc")
                            .font(AppFont.system(size: 15, weight: .semibold))
                            .foregroundStyle(Color.wyld.forest)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.wyld.surfaceMuted, in: Capsule())
                            .contentTransition(.symbolEffect(.replace))
                    }
                    .buttonStyle(.plain)

                    ShareLink(item: invite.url, subject: Text("Join my trek: \(invite.trek.name)"),
                              message: Text(invite.shareMessage)) {
                        Label("Share invite", systemImage: "square.and.arrow.up")
                            .font(AppFont.system(size: 15, weight: .semibold))
                            .foregroundStyle(.white)
                            .frame(maxWidth: .infinity, minHeight: 44)
                            .background(Color.wyld.forest, in: Capsule())
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.vertical, 6)
        } header: {
            Text("Invite friends")
        } footer: {
            Text("Send this link to invite people. Anyone with WYLD who opens it can join, and \(invite.trek.name) is added to their Scheduled treks.")
                .font(AppFont.system(size: 13))
        }
    }

    // You, then everyone who joined (swipe to remove).
    private var crewSection: some View {
        Section {
            HStack(spacing: 12) {
                initialsDisc("You", color: Color.wyld.forest)
                Text("You").font(AppFont.system(size: 16, weight: .semibold)).foregroundStyle(Color.wyld.textPrimary)
                Spacer()
                Text("Organiser").font(AppFont.system(size: 13)).foregroundStyle(Color.wyld.textSecondary)
            }
            .accessibilityElement(children: .combine)

            ForEach(people) { person in
                HStack(spacing: 12) {
                    initialsDisc(person.name, color: Color.wyld.forestMid)
                    Text(person.name).font(AppFont.system(size: 16)).foregroundStyle(Color.wyld.textPrimary)
                    Spacer()
                    Text("Joined").font(AppFont.system(size: 13)).foregroundStyle(Color.wyld.textSecondary)
                }
                .accessibilityElement(children: .combine)
            }
            .onDelete { people.remove(atOffsets: $0) }

            if people.isEmpty {
                HStack(spacing: 12) {
                    Image(systemName: "hourglass")
                        .font(AppFont.system(size: 14, weight: .semibold))
                        .foregroundStyle(Color.wyld.textSecondary)
                        .frame(width: 32, height: 32)
                        .background(Color.wyld.surfaceMuted, in: Circle())
                        .accessibilityHidden(true)
                    Text("No one has joined yet")
                        .font(AppFont.system(size: 15))
                        .foregroundStyle(Color.wyld.textSecondary)
                }
            }
        } header: {
            Text("On this trek · \(cleaned.count + 1)")
        } footer: {
            if !people.isEmpty {
                Text("Swipe left on a name to remove them from the trek.")
                    .font(AppFont.system(size: 13))
            }
        }
    }

    private func copy() {
        UIPasteboard.general.string = invite.url.absoluteString
        withAnimation(.snappy) { copied = true }
        Task {
            try? await Task.sleep(for: .seconds(2))
            withAnimation(.snappy) { copied = false }
        }
    }

    // Initials in a coloured circle, like the crew pins on the trek map.
    private func initialsDisc(_ name: String, color: Color) -> some View {
        let letters = name.split(separator: " ").prefix(2).compactMap(\.first)
        return Text(letters.isEmpty ? "?" : String(letters).uppercased())
            .font(AppFont.system(size: 12, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 32, height: 32)
            .background(color, in: Circle())
            .accessibilityHidden(true)
    }
}
