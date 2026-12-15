import SwiftUI

/// A cue is a proposal. The excerpt explains why it appeared before the user acts.
struct CueReview: View {
    let item: LiveItem
    let chooseApp: Bool
    let close: () -> Void
    let accept: () -> Void
    let complete: () -> Void

    @State private var height: CGFloat = 356
    @Environment(\.dynamicTypeSize) private var typeSize

    private var person: Person? { item.newVoice }
    private var reminder: Bool { item.trigger != nil }
    private var primary: String {
        if person != nil { return "Add to People" }
        if chooseApp { return "Choose app" }
        if reminder { return "Set reminder" }
        return item.app == "Mail" ? "Draft email" : item.button
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 0) {
                source
                HStack(spacing: 15) {
                    mark.accessibilityHidden(true)
                    VStack(alignment: .leading, spacing: 4) {
                        Text(person?.name ?? item.title)
                            .font(.display(person == nil ? 22 : 26, .semibold))
                            .tracking(-0.6)
                            .accessibilityAddTraits(.isHeader)
                        if let person {
                            Text(person.relation.components(separatedBy: ". ").first ?? person.relation)
                                .font(.lm(.subheadline, .medium))
                                .foregroundStyle(LM.ink2)
                        }
                    }
                }
                .padding(.top, 14)

                VStack(alignment: .leading, spacing: 7) {
                    Text(person != nil ? "New voice" : item.speaker?.name ?? "You")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                    Text("“\(item.said)”")
                        .font(.lm(.body))
                        .lineSpacing(2)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(LM.paper, in: .rect(cornerRadius: 18))
                .padding(.top, 22)

                Text(explanation)
                    .font(.lm(.subheadline))
                    .foregroundStyle(LM.ink2)
                    .lineSpacing(2)
                    .padding(.top, 16)

                let layout = typeSize >= .xxLarge ? AnyLayout(VStackLayout(spacing: 10)) : AnyLayout(HStackLayout(spacing: 10))
                layout {
                    Button {
                        Haptics.light()
                        complete()
                    } label: {
                        Text(person == nil ? "Mark done" : "Skip")
                            .font(.lm(.callout, .medium))
                            .padding(.horizontal, 10)
                            .frame(minWidth: person == nil ? 0 : 104, maxWidth: person == nil || typeSize >= .xxLarge ? .infinity : 104, minHeight: 54)
                            .background(LM.surface, in: Capsule())
                    }
                    Button(action: accept) {
                        HStack(spacing: 8) {
                            if person != nil {
                                Image(systemName: "person.badge.plus")
                                    .font(.system(size: 17, weight: .medium))
                            }
                            Text(primary).font(.lm(.callout, .semibold))
                        }
                        .foregroundStyle(.white)
                        .padding(.horizontal, 12)
                        .frame(minWidth: 0, maxWidth: .infinity, minHeight: 54)
                        .background(LM.ink, in: Capsule())
                    }
                }
                .buttonStyle(BrinkPressStyle())
                .padding(.top, 24)
            }
            .fixedSize(horizontal: false, vertical: true)
            .foregroundStyle(LM.ink)
            .padding(.horizontal, 22)
            .padding(.top, 15)
            .padding(.bottom, 14)
            .onGeometryChange(for: CGFloat.self) { $0.size.height.rounded(.up) } action: { height = $0 }
        }
        .scrollBounceBehavior(.basedOnSize)
        .presentationDetents([.height(height)])
        .presentationBackground(Color.white)
        .presentationDragIndicator(.visible)
    }

    private var source: some View {
        HStack(spacing: 8) {
            Image(systemName: "waveform").font(.system(size: 14, weight: .medium))
            Text(item.session).lineLimit(1)
            Text("·")
            Text(LiveLog.time(item.at)).monospacedDigit()
            Spacer(minLength: 4)
            Button(action: close) {
                Image(systemName: "xmark")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(LM.ink)
                    .frame(width: 34, height: 34)
                    .background(LM.surface, in: Circle())
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("Close")
        }
        .font(.lm(.subheadline, .medium))
        .foregroundStyle(LM.ink2)
        .padding(.trailing, -5)
    }

    @ViewBuilder private var mark: some View {
        if let person {
            if person.hasFace {
                Avatar(person: person, size: 58)
            } else {
                Text(person.initials)
                    .font(.display(22, .medium))
                    .foregroundStyle(Color(red: 0.26, green: 0.23, blue: 0.46))
                    .frame(width: 58, height: 58)
                    .background(LinearGradient(colors: [Color(red: 0.94, green: 0.91, blue: 1),
                                                        Color(red: 0.79, green: 0.84, blue: 1)],
                                               startPoint: .topLeading, endPoint: .bottomTrailing), in: Circle())
            }
        } else if reminder {
            Image(systemName: "bell.fill")
                .font(.system(size: 21, weight: .medium))
                .foregroundStyle(Color(red: 0.60, green: 0.35, blue: 0.04))
                .frame(width: 50, height: 50)
                .background(Color.orange.opacity(0.13), in: .rect(cornerRadius: 16))
        } else {
            ItemTile(item: item, size: 50, dot: false)
        }
    }

    private var explanation: String {
        if let person {
            let name = person.name.split(separator: " ").first.map(String.init) ?? person.name
            return "You’ll be able to tag \(name) in recordings."
        }
        if item.id == "remind" { return "Suggested reminder for today at 5 PM." }
        return item.note
    }
}
