import SwiftUI

/// What LiveMind has flagged for you, newest first. Opened from the bell on Home.
///
/// Two plain groups, each one card of rows: a picture, a title, one line, and when.
struct NotificationsSheet: View {
    let items: [Actionable]
    var log: LiveLog
    var onOpen: (Actionable) -> Void
    @Environment(\.dismiss) private var dismiss

    /// Things found in the capture that is running, still open.
    private var live: [LiveItem] { log.current.filter { !$0.done } }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: LM.section) {
                    if items.isEmpty && live.isEmpty {
                        VStack(spacing: 6) {
                            Image(systemName: "bell")
                                .font(.system(size: 28, weight: .regular))
                                .foregroundStyle(LM.ink)
                                .padding(.bottom, 6)
                            Text("Nothing new")
                                .font(.lm(.headline))
                                .foregroundStyle(LM.ink)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 90)
                    }
                    if !live.isEmpty {
                        group("Now") {
                            ForEach(Array(live.enumerated()), id: \.element.id) { index, item in
                                if index > 0 { divider }
                                row(item.title, log.session?.title ?? "This capture") {
                                    ItemTile(item: item, size: 44)
                                }
                            }
                        }
                    }
                    if !items.isEmpty {
                        group("Earlier") {
                            ForEach(Array(items.enumerated()), id: \.element.id) { index, item in
                                if index > 0 { divider }
                                Button { onOpen(item) } label: {
                                    row(item.title, item.when) {
                                        SceneImage(illo: item.art)
                                            .frame(width: 44, height: 44)
                                            .tile(radius: 13)
                                    }
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.top, 8)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(Color.white)
            .navigationTitle("Notifications")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.lm(.subheadline, .semibold))
                }
            }
        }
        .tint(LM.ink)
        .presentationDetents([.medium, .large])
        .presentationBackground(Color.white)
        .presentationDragIndicator(.visible)
    }

    private var divider: some View {
        Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, 70)
    }

    private func group<Rows: View>(_ title: String, @ViewBuilder rows: () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .padding(.leading, 4)
            VStack(spacing: 0) { rows() }
                .softCard(radius: 24)
        }
    }

    private func row<Lead: View>(_ title: String, _ note: String, @ViewBuilder lead: () -> Lead) -> some View {
        HStack(spacing: 12) {
            lead()
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                Text(note)
                    .font(.lm(.footnote))
                    .foregroundStyle(LM.ink2)
                    .lineLimit(1)
            }
            Spacer(minLength: 8)
            Image(systemName: "chevron.right")
                .font(.system(size: 11, weight: .bold))
                .foregroundStyle(LM.ink3)
        }
        .padding(.horizontal, 14)
        .padding(.vertical, 12)
        .contentShape(Rectangle())
    }
}

/// The day as LiveMind sees it, and what is coming after. Opened from the calendar on Home.
struct CalendarSheet: View {
    let moment: Moment
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 0) {
                    Text(moment.date)
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                        .padding(.top, 10)
                        .padding(.bottom, 10)
                    DayRail(moment: moment)

                    if !moment.ahead.isEmpty {
                        Text("Coming up")
                            .font(.lm(.title3, .semibold))
                            .foregroundStyle(LM.ink)
                            .padding(.top, 28)
                            .padding(.bottom, 6)
                        ForEach(moment.ahead) { a in
                            HStack(spacing: 14) {
                                SceneImage(illo: a.art)
                                    .frame(width: 48, height: 48)
                                    .tile(radius: 13)
                                VStack(alignment: .leading, spacing: 2) {
                                    Text(a.title)
                                        .font(.lm(.callout, .medium))
                                        .foregroundStyle(LM.ink)
                                        .lineLimit(1)
                                    Text(a.note)
                                        .font(.lm(.footnote))
                                        .foregroundStyle(LM.ink2)
                                        .lineLimit(1)
                                }
                                Spacer(minLength: 8)
                                Text(a.when)
                                    .font(.lm(.footnote, .medium))
                                    .foregroundStyle(LM.ink2)
                            }
                            .padding(.vertical, 9)
                        }
                    }
                }
                .padding(.horizontal, LM.page)
                .padding(.bottom, 32)
            }
            .scrollIndicators(.hidden)
            .background(.white)
            .navigationTitle("Calendar")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .topBarTrailing) {
                    Button("Done") { dismiss() }.font(.lm(.subheadline, .semibold))
                }
            }
        }
        .tint(LM.ink)
    }
}
