import SwiftUI

/// How the flight's ticket is drawn. The black pass is the design in use; the
/// other two are there to compare against, from the prototype menu behind the
/// greeting.
enum TicketStyle: String, CaseIterable {
    /// A white ticket with the route on a blue panel set into it.
    case panel = "Blue panel"
    /// The route on blue that runs to the ticket's own edge, over a white stub.
    case sky = "Blue pass"
    /// The same pass in black, with the route drawn in the Tide's colours.
    case ink = "Black pass"

    /// `-ticket sky` or `-ticket panel` at launch opens the app on that ticket.
    static var atLaunch: TicketStyle {
        switch UserDefaults.standard.string(forKey: "ticket") {
        case "sky": .sky
        case "panel": .panel
        default: .ink
        }
    }
}

/// The flight's ticket, drawn the way the prototype menu says.
struct FlightTicket: View {
    let route: Route
    let facts: [Fact]
    @Environment(LiveLog.self) private var log: LiveLog?

    var body: some View {
        switch log?.ticket ?? .atLaunch {
        case .panel: BoardingPass(route: route, facts: facts)
        case .sky: FlightPass(route: route, facts: facts, skin: .sky)
        case .ink: FlightPass(route: route, facts: facts, skin: .ink)
        }
    }
}

/// The flight as a boarding pass in two parts. The top is one field of colour
/// out to the ticket's edge: who flies it, the two airports with their times
/// under them, and the way between, where the plane flies out to the middle as
/// the page opens. Under the tear, on white, is what you need at the airport.
///
/// Three columns run the whole pass: leaving on the left, the way in the
/// middle, landing on the right. The stub sits on the same three.
struct FlightPass: View {
    enum Skin { case sky, ink }

    let route: Route
    let facts: [Fact]
    var skin: Skin = .sky

    /// How far along the route the plane is, 0 to 1. It comes to rest half way.
    @State private var flown: CGFloat = 0
    /// How far down the colour ends, which is where the ticket tears.
    @State private var tear: CGFloat = 158
    @Environment(\.accessibilityReduceMotion) private var still

    private static let radius: CGFloat = 28
    /// From the codes down to the times under them.
    private static let drop: CGFloat = 2
    /// The holes along the tear.
    private static let hole: CGFloat = 4

    private var shape: TicketShape { TicketShape(notchY: tear, radius: Self.radius) }

    /// What is printed under the tear. The flight's number and its two times
    /// are printed above with the route, so they are not said twice.
    private var strip: [Fact] {
        let said = [route.flight, route.departs, route.arrives].filter { !$0.isEmpty }
        let all = route.stub.isEmpty ? facts : route.stub
        return Array(all.filter { !said.contains($0.value) }.prefix(4))
    }

    var body: some View {
        VStack(spacing: 0) {
            top
                .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { tear = $0 }
            stub
        }
        .background { card }
        .onAppear {
            if still {
                flown = 0.5
            } else {
                withAnimation(.easeInOut(duration: 1.5).delay(0.4)) { flown = 0.5 }
            }
        }
        .accessibilityElement(children: .combine)
    }

    // MARK: The two parts

    private var top: some View {
        VStack(spacing: 0) {
            HStack(alignment: .firstTextBaseline, spacing: 6) {
                Text(route.airline)
                    .font(.lm(.footnote, .semibold))
                    .foregroundStyle(.white)
                Text(route.flight)
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(.white.opacity(0.66))
                Spacer(minLength: 8)
                HStack(spacing: 6) {
                    Circle().fill(Color(tideHex: 0x5BE3A0)).frame(width: 6, height: 6)
                    Text("On time")
                        .font(.lm(.footnote, .semibold))
                        .foregroundStyle(.white)
                }
            }
            .lineLimit(1)

            // The codes at their own width, so the way between them starts and
            // ends the same distance from each. The flight time hangs under it.
            HStack(spacing: 14) {
                code(route.from)
                way.overlay(alignment: .bottom) { span }
                code(route.to)
            }
            .padding(.top, 14)

            HStack(alignment: .top, spacing: 12) {
                end(time: route.departs, city: route.fromCity, edge: .leading)
                Spacer(minLength: 0)
                end(time: route.arrives, city: route.toCity, edge: .trailing)
            }
            .padding(.top, Self.drop)
        }
        .padding(LM.page)
    }

    private var stub: some View {
        HStack(alignment: .top, spacing: 8) {
            ForEach(strip.indices, id: \.self) { i in
                let edge: HorizontalAlignment = i == 0 ? .leading : i == strip.count - 1 ? .trailing : .center
                VStack(alignment: edge, spacing: 4) {
                    Text(strip[i].label)
                        .font(.lm(.footnote, .medium))
                        .foregroundStyle(LM.ink2)
                    Text(strip[i].value)
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                }
                .lineLimit(1)
                .frame(maxWidth: .infinity, alignment: Alignment(horizontal: edge, vertical: .top))
            }
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 18)
        .padding(.bottom, 20)
    }

    // MARK: The card

    /// The same edge and shadow the white cards have, cut as a ticket, with the
    /// colour laid over the top part out to that cut.
    private var card: some View {
        shape.fill(.white)
            .overlay(shape.stroke(LinearGradient(colors: [.white, .black.opacity(0.055)],
                                                 startPoint: .top, endPoint: .bottom), lineWidth: 2)
                .clipShape(shape))
            .overlay {
                VStack(spacing: 0) {
                    field.frame(height: tear)
                    Spacer(minLength: 0)
                }
                // The holes of the tear, half on the colour and half on the white.
                .overlay(alignment: .top) {
                    Perforation(dot: Self.hole, pitch: 9)
                        .fill(.white)
                        .frame(height: Self.hole)
                        .padding(.horizontal, LM.page)
                        .offset(y: tear - Self.hole / 2)
                }
                .clipShape(shape)
            }
            // One shadow for the whole ticket: the colour casts none on the stub.
            .compositingGroup()
            .shadow(color: .black.opacity(0.07), radius: 22, y: 10)
            .shadow(color: .black.opacity(0.045), radius: 1.5, y: 1)
    }

    /// What the route is printed on, with light along its top edge.
    private var field: some View {
        let colors: [Color] = switch skin {
        case .sky: [Color(tideHex: 0x4046C2), Color(tideHex: 0x3466C8), Color(tideHex: 0x1A8CEB)]
        case .ink: [Color(white: 0.13), Color(white: 0.055)]
        }
        return LinearGradient(colors: colors, startPoint: .top, endPoint: .bottom)
            .overlay(RoundedRectangle(cornerRadius: Self.radius, style: .continuous)
                .stroke(LinearGradient(colors: [.white.opacity(skin == .ink ? 0.22 : 0.34), .white.opacity(0)],
                                       startPoint: .top, endPoint: .center), lineWidth: 2))
    }

    // MARK: The route

    /// The way between the airports: one fine arc from one to the other, which
    /// parts around the plane.
    private var way: some View {
        GeometryReader { g in
            let arc = FlightArc()
            let ends = arc.ends(in: g.size)
            // How much of the arc the plane covers, either side of its middle.
            let gap = min(0.2, 14 / max(g.size.width, 1))
            let line = StrokeStyle(lineWidth: 1.5, lineCap: .round)
            ZStack {
                arc.stroke(trail, style: line)
                    .mask {
                        ZStack {
                            arc.trim(from: 0, to: max(0, flown - gap)).stroke(.black, style: line)
                            arc.trim(from: min(1, flown + gap), to: 1).stroke(.black, style: line)
                        }
                    }
                Circle().fill(.white).frame(width: 5, height: 5).position(ends.from)
                Circle().fill(.white).frame(width: 5, height: 5).position(ends.to)
                Image(systemName: "airplane")
                    .font(.system(size: 17, weight: .semibold))
                    .foregroundStyle(.white)
                    .modifier(OnFlightArc(t: flown, arc: arc, size: g.size))
            }
        }
        .accessibilityHidden(true)
    }

    /// What the arc is drawn in: white on the blue, the Tide's blue into its
    /// violet on the black.
    private var trail: LinearGradient {
        switch skin {
        case .sky:
            LinearGradient(colors: [.white.opacity(0.5), .white.opacity(0.5)], startPoint: .leading, endPoint: .trailing)
        case .ink:
            LinearGradient(colors: [Color(tideHex: 0x12AAEB), Color(tideHex: 0xA896F4)], startPoint: .leading, endPoint: .trailing)
        }
    }

    /// The flight time, hung under the arc on the same line as the two times.
    private var span: some View {
        HStack(alignment: .firstTextBaseline, spacing: 0) {
            strut
            Text(route.duration)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(.white.opacity(0.66))
            strut
        }
        .lineLimit(1)
        .fixedSize()
        .alignmentGuide(.bottom) { _ in -Self.drop }
    }

    /// As tall as a time, so what sits beside it shares the time's baseline.
    @ViewBuilder private var strut: some View {
        if !route.departs.isEmpty {
            Text(" ").font(.lm(.headline)).hidden()
        }
    }

    private func code(_ text: String) -> some View {
        Text(text)
            .font(.display(36, .medium))
            .tracking(-1.4)
            .foregroundStyle(.white)
            .lineLimit(1)
            .fixedSize()
    }

    /// One end of the route: when, and where.
    private func end(time: String, city: String, edge: HorizontalAlignment) -> some View {
        VStack(alignment: edge, spacing: 1) {
            if !time.isEmpty {
                Text(time)
                    .font(.lm(.headline))
                    .foregroundStyle(.white)
            }
            Text(city)
                .font(.lm(.footnote, .medium))
                .foregroundStyle(.white.opacity(0.66))
        }
        .lineLimit(1)
    }
}
