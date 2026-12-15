import SwiftUI

// MARK: - What a page knows beyond its card

/// What an Important page shows beyond the card it opened from: the
/// conversations it came out of, the project it belongs to, who to get in
/// touch with, and the part that is its own. A trip gets when to leave and the
/// weather where it lands; an evening out gets the table and what to wear.
struct ActionExtras {
    /// The memories it came out of, by title, newest first.
    var talks: [String] = []
    var project: String? = nil
    /// People to get in touch with who are not on the card itself.
    var contacts: [Person] = []
    /// What the steps are called on this page.
    var stepsTitle = "Steps"
    var module: Module = .none

    enum Module {
        case none
        case trip(Trip)
        case evening(Evening)
        case stays([Stay])
        case outline(String, [OutlineRow])
    }
}

/// A flight: when to leave for it, and what it is like where it lands.
struct Trip {
    let leaveBy: String
    let drive: String
    /// When the drive gets you there, when boarding is, and the time between.
    let arrive: String
    let boarding: String
    let spare: String
    let alarm: String
    let city: String
    let lands: String
    let degrees: Int
    let sky: String
    let symbol: String
    let high: Int
    let low: Int
    /// The hours from landing on, the way the Weather widget sets them out.
    let hours: [Hour]

    struct Hour: Hashable {
        let name: String
        let symbol: String
        let degrees: Int
    }
}

/// An evening out: where to book, and what to wear to it.
struct Evening {
    let place: String
    let area: String
    /// Why this place, from what was said.
    let why: String
    let slots: [String]
    let pick: Int
    let table: String
    let wear: [Piece]
    let wearWhy: String

    struct Piece: Hashable {
        let symbol: String
        let label: String
    }
}

/// One of the places to stay, set beside the other.
struct Stay: Identifiable {
    let id = UUID()
    let name: String
    let price: String
    let rating: String
    let walk: String
    var pick = false
}

/// One part of something being written, and where it stands.
struct OutlineRow: Identifiable {
    let id = UUID()
    let title: String
    let note: String
    var done = false
}

extension Actionable {
    var extras: ActionExtras {
        switch title {
        case "Flight to Kochi":
            ActionExtras(
                talks: ["Call with Rahul", "Booked the Kochi flight"],
                project: "Kochi trip",
                contacts: [People.rahul, People.meera],
                stepsTitle: "Travel checklist",
                module: .trip(Trip(
                    leaveBy: "11:45 AM", drive: "58 min drive",
                    arrive: "12:43 PM", boarding: "1:35 PM", spare: "52 min to spare",
                    alarm: "11:15 AM",
                    city: "Kochi", lands: "3:25 PM", degrees: 31,
                    sky: "Humid, rain by evening", symbol: "cloud.sun.fill", high: 32, low: 25,
                    hours: [.init(name: "Landing", symbol: "cloud.sun.fill", degrees: 31),
                            .init(name: "4 PM", symbol: "cloud.sun.fill", degrees: 31),
                            .init(name: "5 PM", symbol: "cloud.fill", degrees: 30),
                            .init(name: "6 PM", symbol: "cloud.rain.fill", degrees: 29),
                            .init(name: "7 PM", symbol: "cloud.heavyrain.fill", degrees: 28),
                            .init(name: "8 PM", symbol: "cloud.moon.rain.fill", degrees: 27)])))
        case Mock.boardTitle:
            ActionExtras(stepsTitle: "Ready to go")
        case "Take Meera out on a date":
            ActionExtras(
                talks: ["Call with Meera", "Dinner with Meera"],
                module: .evening(Evening(
                    place: "Toit rooftop", area: "Indiranagar · 4.5 ★ · 2.1 km from home",
                    why: "It came up twice this week. She loved the table by the railing.",
                    slots: ["7:30 PM", "8:00 PM", "8:30 PM"], pick: 1,
                    table: "Table for 2, by the railing. Open now.",
                    wear: [.init(symbol: "tshirt", label: "Navy linen shirt"),
                           .init(symbol: "jacket", label: "Light jacket for later"),
                           .init(symbol: "shoe", label: "Brown loafers")],
                    wearWhy: "It will be 21° and breezy on the rooftop at 8. Meera said the navy one suits you.")))
        case "Write the home PRD":
            ActionExtras(
                talks: ["Design sync", "Q1 roadmap review", "Design critique"],
                project: "Home PRD",
                module: .outline("The one-pager so far", [
                    OutlineRow(title: "The problem", note: "From today's sync", done: true),
                    OutlineRow(title: "Two pillars", note: "From today's sync", done: true),
                    OutlineRow(title: "Q1 bets", note: "From Tuesday's review"),
                    OutlineRow(title: "Open questions", note: "3 to settle")]))
        case "Send Kunal your copy notes":
            ActionExtras(
                talks: ["Onboarding review", "Standup and coffee"],
                project: "Onboarding copy",
                module: .outline("Your notes so far", [
                    OutlineRow(title: "Screen 1", note: "Runs long", done: true),
                    OutlineRow(title: "Screen 2", note: "Lead with the benefit", done: true),
                    OutlineRow(title: "Screens 3 to 6", note: "Not read yet")]))
        case "Book a stay in Fort Kochi":
            ActionExtras(
                talks: ["Call with Rahul"],
                project: "Kochi trip",
                module: .stays([
                    Stay(name: "Princess Street", price: "₹3,800", rating: "4.8", walk: "4 min to the nets", pick: true),
                    Stay(name: "Rose Street", price: "₹4,400", rating: "4.6", walk: "11 min to the nets")]))
        default:
            ActionExtras()
        }
    }
}

// MARK: - A trip

/// When to leave, worked back from boarding and the traffic: the drive in
/// green, the time to spare in amber, and an alarm that goes with it.
struct LeaveByCard: View {
    let trip: Trip
    @AppStorage("trip.alarm") private var alarm = false
    /// The road has drawn in.
    @State private var drawn = false

    private static let alarmTint = Color(tideHex: 0xF0602F)

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .bottom) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Leave home by")
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                    Text(trip.leaveBy)
                        .font(.display(32))
                        .tracking(-1)
                        .foregroundStyle(LM.ink)
                }
                Spacer(minLength: 8)
                HStack(spacing: 5) {
                    Image(systemName: "car.fill")
                        .font(.system(size: 11, weight: .semibold))
                    Text(trip.drive)
                        .font(.lm(.footnote, .semibold))
                }
                .foregroundStyle(Hue.green.deep)
                .padding(.horizontal, 12)
                .frame(height: 28)
                .background(Capsule().fill(Hue.green.wash))
                .padding(.bottom, 6)
            }
            .padding(.horizontal, LM.page)
            .padding(.top, 20)

            journey
                .padding(.horizontal, LM.page)
                .padding(.top, 16)
                .padding(.bottom, 20)

            Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.horizontal, LM.page)

            Toggle(isOn: $alarm) {
                HStack(spacing: 12) {
                    Image(systemName: alarm ? "alarm.waves.left.and.right.fill" : "alarm.fill")
                        .font(.system(size: 15, weight: .semibold))
                        .foregroundStyle(alarm ? .white : Self.alarmTint)
                        .frame(width: 36, height: 36)
                        .background(Circle().fill(alarm ? AnyShapeStyle(Self.alarmTint) : AnyShapeStyle(Hue.warm.wash)))
                        .contentTransition(.symbolEffect(.replace))
                    VStack(alignment: .leading, spacing: 1) {
                        Text(alarm ? "Alarm set for \(trip.alarm)" : "Alarm at \(trip.alarm)")
                            .font(.lm(.callout, .medium))
                            .foregroundStyle(LM.ink)
                            .contentTransition(.opacity)
                        Text("It moves if the traffic does.")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                    }
                }
            }
            .tint(Self.alarmTint)
            .padding(.horizontal, LM.page)
            .padding(.vertical, 16)
            .sensoryFeedback(.selection, trigger: alarm)
            .animation(.snappy, value: alarm)
        }
        .softCard(radius: 28)
        .onAppear {
            withAnimation(.spring(response: 0.9, dampingFraction: 0.86).delay(0.5)) { drawn = true }
        }
    }

    /// Home, the airport and the gate, with the drive and the wait between them.
    private var journey: some View {
        VStack(spacing: 8) {
            HStack(spacing: 6) {
                stop("house.fill", Hue.green)
                // The drive.
                Capsule().fill(Hue.green.deep.opacity(0.14))
                    .frame(height: 5)
                    .overlay(alignment: .leading) {
                        GeometryReader { g in
                            Capsule()
                                .fill(LinearGradient(colors: [Hue.green.light, Hue.green.deep],
                                                     startPoint: .leading, endPoint: .trailing))
                                .frame(width: drawn ? g.size.width : 5)
                        }
                    }
                stop("airplane.departure", Hue.blue)
                // The time to spare.
                Line()
                    .stroke(Hue.warm.light, style: StrokeStyle(lineWidth: 5, lineCap: .round, dash: [1, 9]))
                    .frame(height: 5)
                    .opacity(drawn ? 1 : 0)
                stop("figure.walk", Hue.warm)
            }
            HStack(alignment: .top, spacing: 0) {
                place("Home", trip.leaveBy, .leading)
                Spacer(minLength: 4)
                place("Airport", trip.arrive, .center)
                Spacer(minLength: 4)
                place("Boarding", trip.boarding, .trailing)
            }
            Text("\(trip.spare) once you are at the airport.")
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink2)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.top, 8)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Leave at \(trip.leaveBy), at the airport by \(trip.arrive), boarding at \(trip.boarding). \(trip.spare).")
    }

    private func stop(_ symbol: String, _ hue: Hue) -> some View {
        Image(systemName: symbol)
            .font(.system(size: 13, weight: .semibold))
            .foregroundStyle(hue.deep)
            .frame(width: 32, height: 32)
            .background(Circle().fill(hue.wash))
    }

    private func place(_ name: String, _ time: String, _ alignment: HorizontalAlignment) -> some View {
        VStack(alignment: alignment, spacing: 1) {
            Text(name)
                .font(.lm(.caption, .medium))
                .foregroundStyle(LM.ink2)
            Text(time)
                .font(.lm(.footnote, .semibold))
                .foregroundStyle(LM.ink)
        }
        .fixedSize()
    }
}

/// The weather where the flight lands, set out the way the Weather widget is:
/// the place and the figure on the left, the sky and the day's high and low on
/// the right, and the hours from landing on in one row underneath, on a sky of
/// its own blue.
///
/// Everything hangs off the two 20pt margins: the first hour starts on the left
/// one, the last ends on the right one, and the gaps between them are equal.
struct LandingWeather: View {
    let trip: Trip

    private var shape: RoundedRectangle { RoundedRectangle(cornerRadius: 28, style: .continuous) }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 12) {
                VStack(alignment: .leading, spacing: 0) {
                    HStack(spacing: 5) {
                        Text(trip.city)
                            .font(.lm(.headline, .semibold))
                        Image(systemName: "airplane.arrival")
                            .font(.system(size: 11, weight: .semibold))
                    }
                    .frame(height: 22)
                    // The figure is set in a box its own height, so the gaps above
                    // and below are the ones written here and not the font's.
                    Text("\(trip.degrees)°")
                        .font(.display(54, .light))
                        .tracking(-2)
                        .fixedSize()
                        .frame(height: 46)
                        .padding(.top, 6)
                }
                Spacer(minLength: 8)
                VStack(alignment: .trailing, spacing: 2) {
                    // The symbol's rays reach a little past its own box, so it is
                    // held 1pt in to keep them on the margin.
                    Image(systemName: trip.symbol)
                        .font(.system(size: 19))
                        .symbolRenderingMode(.multicolor)
                        .frame(height: 22)
                        .padding(.trailing, 1)
                        .padding(.bottom, 4)
                    Text(trip.sky)
                    Text("H:\(trip.high)° L:\(trip.low)°")
                }
                .font(.lm(.footnote, .semibold))
            }

            // The hours, each as wide as its own words, with equal gaps between.
            HStack(alignment: .top, spacing: 0) {
                ForEach(trip.hours.indices, id: \.self) { i in
                    if i > 0 { Spacer(minLength: 4) }
                    let h = trip.hours[i]
                    VStack(spacing: 7) {
                        Text(h.name)
                            .font(.lm(.caption, .semibold))
                            .opacity(i == 0 ? 1 : 0.74)
                        Image(systemName: h.symbol)
                            .font(.system(size: 17))
                            .symbolRenderingMode(.multicolor)
                            .frame(height: 22)
                        Text("\(h.degrees)°")
                            .font(.lm(.subheadline, .semibold))
                    }
                    .fixedSize()
                }
            }
            .padding(.top, 18)
        }
        .foregroundStyle(.white)
        .padding([.horizontal, .top], LM.page)
        // The last line sits in a taller box than its letters, so less is added under it.
        .padding(.bottom, 18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            shape
                .fill(Self.sky)
                // The card's edge, as on the white cards: light along the top.
                .overlay(shape.strokeBorder(LinearGradient(colors: [.white.opacity(0.30), .white.opacity(0.04)],
                                                           startPoint: .top, endPoint: .bottom), lineWidth: 1))
                // The same quiet shadow the white cards have. Nothing glows at rest.
                .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
                .shadow(color: .black.opacity(0.045), radius: 1.5, y: 1)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("\(trip.city) when you land at \(trip.lands): \(trip.degrees) degrees. \(trip.sky). High \(trip.high), low \(trip.low).")
    }

    /// A day sky, as the Weather widget paints one: deep blue overhead, paler
    /// towards the ground.
    private static let sky = LinearGradient(
        colors: [Color(tideHex: 0x2B6FC8), Color(tideHex: 0x4A8FDF), Color(tideHex: 0x79B4EC)],
        startPoint: .top, endPoint: .bottom)
}

// MARK: - An evening out

/// Where to book, picked from what was said, with the times it has.
struct TableCard: View {
    let evening: Evening
    @State private var pick: Int

    init(evening: Evening) {
        self.evening = evening
        _pick = State(initialValue: evening.pick)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("Where to book")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
            Text(evening.place)
                .font(.display(24))
                .tracking(-0.6)
                .foregroundStyle(LM.ink)
                .padding(.top, 4)
            Text(evening.area)
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink2)
                .padding(.top, 2)
            Text(evening.why)
                .font(.lm(.callout))
                .lineSpacing(2)
                .foregroundStyle(LM.ink)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)

            HStack(spacing: 8) {
                ForEach(evening.slots.indices, id: \.self) { i in
                    let on = i == pick
                    Button {
                        Haptics.selection()
                        withAnimation(.snappy(duration: 0.2)) { pick = i }
                    } label: {
                        Text(evening.slots[i])
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(on ? .white : LM.ink)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .background(PickSurface(on: on))
                    }
                    .buttonStyle(BrinkPressStyle())
                    .accessibilityAddTraits(on ? .isSelected : [])
                }
            }
            .padding(.top, 16)

            Text(evening.table)
                .font(.lm(.footnote))
                .foregroundStyle(LM.ink2)
                .padding(.top, 12)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
    }
}

/// What to wear, piece by piece, and why.
struct OutfitCard: View {
    let evening: Evening

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text("What to wear")
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)

            HStack(spacing: 8) {
                ForEach(evening.wear, id: \.self) { piece in
                    VStack(alignment: .leading, spacing: 10) {
                        Image(systemName: piece.symbol)
                            .font(.system(size: 20, weight: .medium))
                            .foregroundStyle(LM.ink)
                            .frame(height: 26)
                        Text(piece.label)
                            .font(.lm(.footnote, .medium))
                            .foregroundStyle(LM.ink)
                            .lineLimit(2)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, minHeight: 96, alignment: .topLeading)
                    .background(RoundedRectangle(cornerRadius: 16, style: .continuous).fill(.white))
                }
            }
            .padding(.top, 12)

            Text(evening.wearWhy)
                .font(.lm(.footnote))
                .lineSpacing(2)
                .foregroundStyle(LM.ink2)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.top, 12)
        }
        .padding(20)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
        .accessibilityElement(children: .combine)
    }
}

// MARK: - Two places to stay

/// The places that were suggested, side by side, with the one LiveMind would take.
struct StayCompare: View {
    let stays: [Stay]

    var body: some View {
        HStack(spacing: 12) {
            ForEach(stays) { s in
                VStack(alignment: .leading, spacing: 0) {
                    Text(s.pick ? "LiveMind's pick" : "Also good")
                        .font(.lm(.caption, .medium))
                        .foregroundStyle(s.pick ? LM.ink : LM.ink2)
                    Text(s.name)
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .padding(.top, 10)
                    HStack(alignment: .firstTextBaseline, spacing: 4) {
                        Text(s.price)
                            .font(.display(24))
                            .tracking(-0.6)
                            .foregroundStyle(LM.ink)
                        Text("a night")
                            .font(.lm(.footnote))
                            .foregroundStyle(LM.ink2)
                    }
                    .padding(.top, 2)
                    VStack(alignment: .leading, spacing: 6) {
                        Label(s.rating, systemImage: "star.fill")
                        Label(s.walk, systemImage: "figure.walk")
                    }
                    .labelStyle(SmallLabel())
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
                    .padding(.top, 12)
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
                .overlay(RoundedRectangle(cornerRadius: 24, style: .continuous)
                    .strokeBorder(LM.ink, lineWidth: s.pick ? 1.5 : 0))
                .accessibilityElement(children: .combine)
            }
        }
    }
}

private struct SmallLabel: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        HStack(spacing: 5) {
            configuration.icon.imageScale(.small).frame(width: 14)
            configuration.title.lineLimit(1).minimumScaleFactor(0.85)
        }
    }
}

// MARK: - Something being written

/// The parts of it, and which are already there.
struct OutlineCard: View {
    let title: String
    let rows: [OutlineRow]

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(title)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(LM.ink2)
                .padding(.horizontal, LM.page)
                .padding(.top, 20)
                .padding(.bottom, 8)
            ForEach(rows) { r in
                HStack(spacing: 12) {
                    Circle()
                        .fill(r.done ? LM.ink : .clear)
                        .overlay(Circle().strokeBorder(LM.ink3, lineWidth: r.done ? 0 : 1.5))
                        .frame(width: 8, height: 8)
                    Text(r.title)
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                    Spacer(minLength: 8)
                    Text(r.note)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
                .padding(.horizontal, 20)
                .frame(height: 46)
                .accessibilityElement(children: .combine)
                .accessibilityLabel("\(r.title). \(r.note)\(r.done ? ". Written" : "")")
                if r.id != rows.last?.id {
                    Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, 40).padding(.trailing, 20)
                }
            }
        }
        .padding(.bottom, 8)
        .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
    }
}

// MARK: - Where it came from, and what it is part of

/// The conversations a page came out of. Each opens its recording, with the
/// transcript.
struct TalkRows: View {
    let talks: [Talk]
    /// On a page of white cards the rows sit in one of those cards.
    var raised = false
    var onOpen: (Talk) -> Void

    var body: some View {
        VStack(spacing: 0) {
            ForEach(talks) { t in
                Button {
                    Haptics.soft()
                    onOpen(t)
                } label: {
                    HStack(spacing: 12) {
                        SceneImage(illo: t.memory.art)
                            .frame(width: 44, height: 44)
                            .tile(radius: 13)
                        VStack(alignment: .leading, spacing: 2) {
                            Text(t.memory.title)
                                .font(.lm(.callout, .medium))
                                .foregroundStyle(LM.ink)
                                .lineLimit(1)
                            Text("\(t.day.title) · \(t.memory.start) · \(t.memory.lengthLabel)")
                                .font(.lm(.footnote))
                                .foregroundStyle(raised ? LM.ink3 : LM.ink2)
                                .lineLimit(1)
                        }
                        Spacer(minLength: 8)
                        Image(systemName: "chevron.right")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(LM.ink3)
                    }
                    .padding(.horizontal, LM.page)
                    .padding(.vertical, 12)
                    .frame(minHeight: 68)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityHint("Opens the recording and its transcript")
                if t.id != talks.last?.id {
                    Rectangle().fill(LM.hairline).frame(height: 0.5).padding(.leading, LM.page + 44 + 12).padding(.trailing, LM.page)
                }
            }
        }
        .background {
            if raised {
                Color.clear.softCard(radius: 24)
            } else {
                RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface)
            }
        }
    }
}

/// The project a page is part of. Opens the project's own page.
struct ProjectLink: View {
    let project: Project
    var onOpen: () -> Void

    var body: some View {
        Button {
            Haptics.light()
            onOpen()
        } label: {
            HStack(spacing: 12) {
                SceneImage(illo: project.art)
                    .frame(width: 44, height: 44)
                    .tile(radius: 13)
                VStack(alignment: .leading, spacing: 2) {
                    Text(project.title)
                        .font(.lm(.callout, .medium))
                        .foregroundStyle(LM.ink)
                        .lineLimit(1)
                    Text(project.note)
                        .font(.lm(.footnote))
                        .foregroundStyle(LM.ink2)
                        .lineLimit(1)
                }
                Spacer(minLength: 8)
                AvatarStack(people: project.people, size: 24)
                Image(systemName: "chevron.right")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(LM.ink3)
            }
            .padding(.horizontal, LM.page)
            .padding(.vertical, 12)
            .background(RoundedRectangle(cornerRadius: 24, style: .continuous).fill(LM.surface))
            .contentShape(Rectangle())
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityHint("Opens the project")
    }
}
