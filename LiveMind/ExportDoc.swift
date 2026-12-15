import SwiftUI
import QuickLook

// MARK: - The document

/// What a meeting or a project comes to on paper: a title, a line about it,
/// who was in it, and its parts. The sheet shows it as a page, and DocFile
/// writes the same thing as a Word document.
struct DocDraft: Identifiable {
    let id = UUID()
    var title: String
    var about: String
    var people: [String]
    var parts: [Part]

    struct Part: Identifiable {
        var id: String { name }
        /// What it is called on the page and on its switch.
        let name: String
        var blocks: [Block]
        /// Left out to begin with: long, and not what most exports are for.
        var optional = false
    }

    enum Block: Hashable {
        /// A paragraph.
        case text(String)
        /// A small heading inside a part.
        case sub(String)
        case bullet(String)
        /// Something still to do, with a line about it.
        case todo(String, note: String)
        /// A name with a short lead beside it and, sometimes, a few lines under
        /// it: a moment and its time, a conversation and its day.
        case entry(title: String, lead: String, text: String)
        /// A line that was said: who, when or where, and the words.
        case said(who: String, when: String, text: String)
    }

    /// "With Daniel and Anmol".
    var with: String {
        guard !people.isEmpty else { return "" }
        return "With " + people.formatted(.list(type: .and))
    }
}

extension DocDraft {
    /// A meeting: its summary and key moments, what came out of it, and what was said.
    static func meeting(_ memory: Memory, day: String, people: [Person], found: [LiveItem]) -> DocDraft {
        var parts: [Part] = []

        var summary: [Block] = [.text(memory.summary)]
        if !memory.moments.isEmpty {
            summary.append(.sub("Key moments"))
            summary += memory.moments.map { .entry(title: $0.title, lead: clock($0.at), text: "") }
        }
        parts.append(Part(name: "Summary", blocks: summary))

        let actions: [Block] = found.filter { $0.kind != .insight }.map { .todo($0.title, note: $0.note) }
            + memory.flags.filter { !$0.done }.map { .todo($0.title, note: $0.detail) }
        if !actions.isEmpty { parts.append(Part(name: "Actions", blocks: actions)) }

        let lines = memory.lines
        if !lines.isEmpty {
            parts.append(Part(name: "Transcript",
                              blocks: lines.map { .said(who: $0.speaker?.name ?? "You", when: clock($0.at), text: $0.text) },
                              optional: true))
        }

        let hours = memory.start == memory.end ? memory.start : "\(memory.start) – \(memory.end)"
        return DocDraft(title: memory.title,
                        about: [day, hours, memory.lengthLabel].filter { !$0.isEmpty }.joined(separator: " · "),
                        people: people.map(\.name), parts: parts)
    }

    /// A project: what is still to do, the notes kept on it, and every
    /// conversation it came up in with what was said there.
    static func project(_ project: Project, people: [Person], todos: [Todo]) -> DocDraft {
        var parts: [Part] = []
        if !todos.isEmpty {
            parts.append(Part(name: "To do", blocks: todos.map { .todo($0.docTitle, note: $0.docNote) }))
        }
        if !project.notes.isEmpty {
            parts.append(Part(name: "Notes", blocks: project.notes.map { .bullet($0) }))
        }
        let talks = project.talks
        if !talks.isEmpty {
            var blocks: [Block] = talks.map { .entry(title: $0.memory.title, lead: $0.when, text: $0.memory.summary) }
            let said = project.said
            if !said.isEmpty {
                blocks.append(.sub("What was said"))
                blocks += said.prefix(12).map {
                    .said(who: $0.line.speaker?.name ?? "You", when: $0.talk.memory.title, text: $0.line.text)
                }
            }
            parts.append(Part(name: "Conversations", blocks: blocks))
        }
        return DocDraft(title: project.title, about: project.note, people: people.map(\.name), parts: parts)
    }

    private static func clock(_ seconds: Int) -> String {
        seconds >= 3600
            ? String(format: "%d:%02d:%02d", seconds / 3600, (seconds % 3600) / 60, seconds % 60)
            : String(format: "%d:%02d", seconds / 60, seconds % 60)
    }
}

extension Todo {
    var docTitle: String {
        switch self {
        case .action(let a): a.title
        case .flag(let f, _): f.title
        case .owed(let w): w.title
        }
    }

    var docNote: String {
        switch self {
        case .action(let a): a.when
        case .flag(let f, let t): "\(f.action) · \(t.memory.title)"
        case .owed(let w): "\(w.name) owes you · \(w.due)"
        }
    }
}

// MARK: - The file

/// Writes a draft as a Word document (.docx): five small XML files in a zip.
/// It is made on the phone, with nothing from the network, and opens in Word,
/// Pages and Google Docs.
enum DocFile {
    /// The parts named in `parts`, in the draft's own order, as a file in the
    /// app's temporary folder.
    static func write(_ draft: DocDraft, parts: Set<String>) throws -> URL {
        let files: [(name: String, data: Data)] = [
            ("[Content_Types].xml", Data(types.utf8)),
            ("_rels/.rels", Data(rels.utf8)),
            ("word/_rels/document.xml.rels", Data(listRels.utf8)),
            ("word/numbering.xml", Data(lists.utf8)),
            ("word/document.xml", Data(document(draft, parts: parts).utf8))
        ]
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("Exports", isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        let url = folder.appendingPathComponent(fileName(draft.title))
        try zip(files).write(to: url, options: .atomic)
        return url
    }

    /// The title as a file name, without what a file name cannot hold.
    static func fileName(_ title: String) -> String {
        let clean = title.components(separatedBy: CharacterSet(charactersIn: "/\\:*?\"<>|")).joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return (clean.isEmpty ? "LiveMind" : clean) + ".docx"
    }

    // MARK: The page, in Word's own XML

    private static let font = "Helvetica Neue"
    private static let ink = "111111"
    private static let grey = "6E6E6E"

    private static let types = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Types xmlns="http://schemas.openxmlformats.org/package/2006/content-types">\
    <Default Extension="rels" ContentType="application/vnd.openxmlformats-package.relationships+xml"/>\
    <Default Extension="xml" ContentType="application/xml"/>\
    <Override PartName="/word/document.xml" \
    ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.document.main+xml"/>\
    <Override PartName="/word/numbering.xml" \
    ContentType="application/vnd.openxmlformats-officedocument.wordprocessingml.numbering+xml"/>\
    </Types>
    """

    private static let rels = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
    <Relationship Id="rId1" \
    Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/officeDocument" \
    Target="word/document.xml"/>\
    </Relationships>
    """

    private static let listRels = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <Relationships xmlns="http://schemas.openxmlformats.org/package/2006/relationships">\
    <Relationship Id="rId1" \
    Type="http://schemas.openxmlformats.org/officeDocument/2006/relationships/numbering" \
    Target="numbering.xml"/>\
    </Relationships>
    """

    /// The two lists a page uses, as real Word lists so every reader hangs
    /// the mark the same way: 1 is a bullet, 2 is a box to tick.
    private static let lists = """
    <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
    <w:numbering xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main">\
    \(list(0, mark: "\u{2022}", hang: 200))\(list(1, mark: "\u{2610}", hang: 280))\
    <w:num w:numId="1"><w:abstractNumId w:val="0"/></w:num>\
    <w:num w:numId="2"><w:abstractNumId w:val="1"/></w:num>\
    </w:numbering>
    """

    private static func list(_ id: Int, mark: String, hang: Int) -> String {
        "<w:abstractNum w:abstractNumId=\"\(id)\"><w:multiLevelType w:val=\"hybridMultilevel\"/>"
            + "<w:lvl w:ilvl=\"0\"><w:start w:val=\"1\"/><w:numFmt w:val=\"bullet\"/>"
            + "<w:lvlText w:val=\"\(mark)\"/><w:lvlJc w:val=\"left\"/>"
            + "<w:pPr><w:ind w:left=\"\(hang)\" w:hanging=\"\(hang)\"/></w:pPr>"
            + "<w:rPr><w:color w:val=\"\(ink)\"/><w:sz w:val=\"22\"/><w:szCs w:val=\"22\"/></w:rPr>"
            + "</w:lvl></w:abstractNum>"
    }

    private static func document(_ draft: DocDraft, parts: Set<String>) -> String {
        var body = para(run(draft.title, size: 26, bold: true), after: 4)
        if !draft.about.isEmpty { body += para(run(draft.about, size: 11, color: grey), after: 2) }
        if !draft.people.isEmpty { body += para(run(draft.with, size: 11, color: grey), after: 0) }

        for part in draft.parts where parts.contains(part.name) {
            body += para(run(part.name, size: 15, bold: true), before: 24, after: 8, keep: true)
            for block in part.blocks { body += xml(block) }
        }

        return """
        <?xml version="1.0" encoding="UTF-8" standalone="yes"?>
        <w:document xmlns:w="http://schemas.openxmlformats.org/wordprocessingml/2006/main"><w:body>\
        \(body)\
        <w:sectPr><w:pgSz w:w="11906" w:h="16838"/>\
        <w:pgMar w:top="1440" w:right="1440" w:bottom="1440" w:left="1440" w:header="708" w:footer="708" w:gutter="0"/>\
        </w:sectPr></w:body></w:document>
        """
    }

    private static func xml(_ block: DocDraft.Block) -> String {
        switch block {
        case .text(let text):
            para(run(text), after: 8)
        case .sub(let text):
            para(run(text, size: 10, bold: true, color: grey), before: 14, after: 6, keep: true)
        case .bullet(let text):
            para(run(text), after: 5, list: 1)
        case .todo(let title, let note):
            para(run(title, bold: true)
                 + (note.isEmpty ? "" : br + run(note, size: 10, color: grey)), after: 7, list: 2)
        case .entry(let title, let lead, let text):
            para(run(title, bold: true) + (lead.isEmpty ? "" : run("   " + lead, size: 10, color: grey))
                 + (text.isEmpty ? "" : br + run(text)), after: text.isEmpty ? 4 : 9)
        case .said(let who, let when, let text):
            para(run(who, size: 10, bold: true) + (when.isEmpty ? "" : run("   " + when, size: 10, color: grey))
                 + br + run(text), after: 8)
        }
    }

    private static let br = "<w:r><w:br/></w:r>"

    /// A paragraph. Spacing is given in points; `list` puts it in one of
    /// the two lists (1 a bullet, 2 a box to tick).
    private static func para(_ runs: String, before: Double = 0, after: Double = 0,
                             keep: Bool = false, list: Int = 0) -> String {
        var props = keep ? "<w:keepNext/>" : ""
        if list > 0 { props += "<w:numPr><w:ilvl w:val=\"0\"/><w:numId w:val=\"\(list)\"/></w:numPr>" }
        props += "<w:spacing w:before=\"\(Int(before * 20))\" w:after=\"\(Int(after * 20))\" w:line=\"312\" w:lineRule=\"auto\"/>"
        return "<w:p><w:pPr>\(props)</w:pPr>\(runs)</w:p>"
    }

    private static func run(_ text: String, size: Double = 11, bold: Bool = false, color: String = ink) -> String {
        let half = Int(size * 2)
        return "<w:r><w:rPr><w:rFonts w:ascii=\"\(font)\" w:hAnsi=\"\(font)\" w:cs=\"\(font)\"/>"
            + (bold ? "<w:b/>" : "")
            + "<w:color w:val=\"\(color)\"/><w:sz w:val=\"\(half)\"/><w:szCs w:val=\"\(half)\"/></w:rPr>"
            + "<w:t xml:space=\"preserve\">\(escape(text))</w:t></w:r>"
    }

    private static func escape(_ text: String) -> String {
        var out = ""
        for scalar in text.unicodeScalars {
            switch scalar {
            case "&": out += "&amp;"
            case "<": out += "&lt;"
            case ">": out += "&gt;"
            // XML has no way to say most control characters: a line break or a
            // tab becomes a space, the rest are dropped.
            case "\n", "\r", "\t": out += " "
            default: if scalar.value >= 0x20 { out.unicodeScalars.append(scalar) }
            }
        }
        return out
    }

    // MARK: The zip

    /// A zip with its files stored as they are, which is all Word asks for.
    private static func zip(_ files: [(name: String, data: Data)]) -> Data {
        var out = Data(), index = Data()
        let (time, date) = stamp()
        for file in files {
            let name = Data(file.name.utf8)
            let sum = crc32(file.data)
            let size = UInt32(file.data.count)
            let offset = UInt32(out.count)

            out.put(UInt32(0x04034b50)); out.put(UInt16(20)); out.put(UInt16(0)); out.put(UInt16(0))
            out.put(time); out.put(date); out.put(sum); out.put(size); out.put(size)
            out.put(UInt16(name.count)); out.put(UInt16(0))
            out.append(name); out.append(file.data)

            index.put(UInt32(0x02014b50)); index.put(UInt16(20)); index.put(UInt16(20))
            index.put(UInt16(0)); index.put(UInt16(0))
            index.put(time); index.put(date); index.put(sum); index.put(size); index.put(size)
            index.put(UInt16(name.count)); index.put(UInt16(0)); index.put(UInt16(0))
            index.put(UInt16(0)); index.put(UInt16(0)); index.put(UInt32(0))
            index.put(offset)
            index.append(name)
        }
        let start = UInt32(out.count)
        out.append(index)
        out.put(UInt32(0x06054b50)); out.put(UInt16(0)); out.put(UInt16(0))
        out.put(UInt16(files.count)); out.put(UInt16(files.count))
        out.put(UInt32(index.count)); out.put(start); out.put(UInt16(0))
        return out
    }

    /// Now, the way a zip writes a time and a date.
    private static func stamp() -> (UInt16, UInt16) {
        let c = Calendar(identifier: .gregorian).dateComponents([.year, .month, .day, .hour, .minute, .second], from: .now)
        let hour: Int = c.hour ?? 0, minute: Int = c.minute ?? 0, second: Int = c.second ?? 0
        let year: Int = max(0, (c.year ?? 1980) - 1980), month: Int = c.month ?? 1, day: Int = c.day ?? 1
        let time: Int = (hour << 11) | (minute << 5) | (second / 2)
        let date: Int = (year << 9) | (month << 5) | day
        return (UInt16(truncatingIfNeeded: time), UInt16(truncatingIfNeeded: date))
    }

    private static let table: [UInt32] = (0..<256).map { i in
        var c = UInt32(i)
        for _ in 0..<8 { c = c & 1 == 1 ? 0xEDB88320 ^ (c >> 1) : c >> 1 }
        return c
    }

    private static func crc32(_ data: Data) -> UInt32 {
        var c: UInt32 = 0xFFFFFFFF
        for byte in data { c = table[Int((c ^ UInt32(byte)) & 0xFF)] ^ (c >> 8) }
        return c ^ 0xFFFFFFFF
    }
}

private extension Data {
    /// Adds a number the way a zip stores it: lowest byte first.
    mutating func put<T: FixedWidthInteger>(_ value: T) {
        Swift.withUnsafeBytes(of: value.littleEndian) { append(contentsOf: $0) }
    }
}

// MARK: - The page, on screen

/// The draft as a page: what the export will hold, as it will read.
struct DocPaper: View {
    let draft: DocDraft
    /// The parts that are in.
    var parts: Set<String>

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(draft.title)
                .font(.display(22, .semibold))
                .tracking(-0.5)
                .foregroundStyle(LM.ink)
            if !draft.about.isEmpty {
                small(draft.about).padding(.top, 5)
            }
            if !draft.people.isEmpty {
                small(draft.with).padding(.top, 2)
            }

            ForEach(draft.parts) { part in
                if parts.contains(part.name) {
                    VStack(alignment: .leading, spacing: 0) {
                        Text(part.name)
                            .font(.lm(.subheadline, .semibold))
                            .foregroundStyle(LM.ink)
                            .padding(.top, 20)
                            .padding(.bottom, 7)
                        ForEach(part.blocks.indices, id: \.self) { i in
                            row(part.blocks[i])
                        }
                    }
                    .id(part.name)
                    .transition(.opacity)
                }
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    @ViewBuilder private func row(_ block: DocDraft.Block) -> some View {
        switch block {
        case .text(let text):
            words(text).padding(.bottom, 7)
        case .sub(let text):
            Text(text)
                .font(.lm(.caption2, .semibold))
                .foregroundStyle(LM.ink2)
                .padding(.top, 9)
                .padding(.bottom, 5)
        case .bullet(let text):
            hung("•") { words(text) }.padding(.bottom, 5)
        case .todo(let title, let note):
            hung("☐") {
                VStack(alignment: .leading, spacing: 1) {
                    words(title, weight: .semibold)
                    if !note.isEmpty { small(note) }
                }
            }
            .padding(.bottom, 7)
        case .entry(let title, let lead, let text):
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    words(title, weight: .semibold)
                    small(lead)
                }
                if !text.isEmpty { words(text) }
            }
            .padding(.bottom, text.isEmpty ? 4 : 9)
        case .said(let who, let when, let text):
            VStack(alignment: .leading, spacing: 2) {
                HStack(alignment: .firstTextBaseline, spacing: 8) {
                    Text(who).font(.lm(.caption2, .semibold)).foregroundStyle(LM.ink)
                    small(when)
                }
                .lineLimit(1)
                words(text)
            }
            .padding(.bottom, 8)
        }
    }

    /// A mark that hangs to the left of what it marks.
    private func hung(_ mark: String, @ViewBuilder _ content: () -> some View) -> some View {
        HStack(alignment: .firstTextBaseline, spacing: 7) {
            Text(mark)
                .font(.lm(.caption))
                .foregroundStyle(LM.ink)
                .frame(width: 10, alignment: .leading)
            content()
        }
    }

    private func words(_ text: String, weight: Font.Weight = .regular) -> some View {
        Text(text)
            .font(.lm(.caption, weight))
            .lineSpacing(2.5)
            .foregroundStyle(LM.ink)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func small(_ text: String) -> some View {
        Text(text)
            .font(.lm(.caption2, .medium))
            .foregroundStyle(LM.ink2)
    }
}

// MARK: - The sheet

/// Export as a doc, in three short steps: choose what goes in while the page
/// shows it, write the file, then open it or send it on.
struct ExportDocSheet: View {
    let draft: DocDraft

    @Environment(\.dismiss) private var dismiss
    /// The parts that go in.
    @State private var on: Set<String>
    @State private var stage: Stage = .choose
    /// The document, once it is written.
    @State private var file: URL?
    /// The document being looked at.
    @State private var looking: URL?

    enum Stage { case choose, writing, ready }

    init(draft: DocDraft) {
        self.draft = draft
        _on = State(initialValue: Set(draft.parts.filter { !$0.optional }.map(\.name)))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 0) {
            HStack {
                Button { dismiss() } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(LM.ink)
                        .frame(width: 36, height: 36)
                        .well(in: Circle(), tone: LM.surface)
                }
                .buttonStyle(BrinkPressStyle())
                .accessibilityLabel("Close")
                Spacer()
                Text("Export as doc")
                    .font(.lm(.callout, .medium))
                    .foregroundStyle(LM.ink2)
                Spacer()
                Color.clear.frame(width: 36, height: 36)
            }

            desk
                .padding(.top, 16)

            Group {
                if stage == .ready, let file {
                    written(file)
                        .transition(.opacity.combined(with: .offset(y: 8)))
                } else {
                    switches
                        .transition(.opacity)
                }
            }
            .padding(.top, 16)

            buttons
                .padding(.top, 16)
        }
        .padding(.horizontal, LM.page)
        .padding(.top, 20)
        .padding(.bottom, 6)
        .background(.white)
        .presentationDetents([.height(640)])
        .presentationBackground(Color.white)
        .presentationCornerRadius(40)
        .quickLookPreview($looking)
    }

    // MARK: The page

    /// The page on a desk. It scrolls, and brings a part into view when that
    /// part is switched on.
    private var desk: some View {
        let shape = RoundedRectangle(cornerRadius: 28, style: .continuous)
        return ScrollViewReader { proxy in
            ScrollView {
                DocPaper(draft: draft, parts: on)
                    .padding(22)
                    .background(.white, in: RoundedRectangle(cornerRadius: 12, style: .continuous))
                    .shadow(color: .black.opacity(0.08), radius: 14, y: 6)
                    .shadow(color: .black.opacity(0.05), radius: 1, y: 1)
                    .padding(.horizontal, 22)
                    .padding(.top, 22)
                    .padding(.bottom, 26)
            }
            .scrollIndicators(.hidden)
            .onChange(of: on) { old, new in
                guard let added = new.subtracting(old).first else { return }
                withAnimation(.smooth(duration: 0.5)) { proxy.scrollTo(added, anchor: .top) }
            }
        }
        .frame(maxHeight: .infinity)
        .background(LM.surface)
        .clipShape(shape)
        .overlay(shape.strokeBorder(.black.opacity(0.04), lineWidth: 1))
    }

    // MARK: What goes in

    private var switches: some View {
        HStack(spacing: 8) {
            ForEach(draft.parts) { part in
                let isOn = on.contains(part.name)
                Button {
                    Haptics.selection()
                    withAnimation(.snappy) {
                        if isOn { on.remove(part.name) } else { on.insert(part.name) }
                    }
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: isOn ? "checkmark.circle.fill" : "circle")
                            .font(.system(size: 15, weight: .medium))
                            .foregroundStyle(isOn ? LM.ink : LM.ink3)
                        Text(part.name)
                            .font(.lm(.subheadline, .medium))
                            .foregroundStyle(isOn ? LM.ink : LM.ink2)
                            .lineLimit(1)
                    }
                    .padding(.leading, 11)
                    .padding(.trailing, 14)
                    .frame(height: 42)
                    .background(PickSurface(on: false, off: isOn ? .paper : .well))
                    .contentShape(Capsule())
                }
                .buttonStyle(BrinkPressStyle())
                .disabled(stage != .choose)
                .accessibilityAddTraits(isOn ? .isSelected : [])
            }
        }
        .frame(height: 48)
    }

    /// The document that was written: its name, and what it is.
    private func written(_ file: URL) -> some View {
        HStack(spacing: 12) {
            Image(systemName: "doc.text.fill")
                .font(.system(size: 18, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 48, height: 48)
                .well(in: Circle(), tone: LM.surface)
            VStack(alignment: .leading, spacing: 2) {
                Text(file.lastPathComponent)
                    .font(.lm(.headline))
                    .foregroundStyle(LM.ink)
                    .lineLimit(1)
                    .truncationMode(.middle)
                Text("Word document · \(size(of: file))")
                    .font(.lm(.footnote, .medium))
                    .foregroundStyle(LM.ink2)
            }
            Spacer(minLength: 8)
        }
        .frame(height: 48)
        .accessibilityElement(children: .combine)
    }

    // MARK: The steps

    @ViewBuilder private var buttons: some View {
        if stage == .ready, let file {
            HStack(spacing: 10) {
                Button {
                    Haptics.light()
                    looking = file
                } label: {
                    Label("Open", systemImage: "eye")
                        .font(.lm(.headline))
                        .foregroundStyle(LM.ink)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .lit(lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())

                ShareLink(item: file) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .font(.lm(.headline))
                        .foregroundStyle(.white)
                        .frame(maxWidth: .infinity)
                        .frame(height: 56)
                        .lit(.ink, lift: 0.6)
                }
                .buttonStyle(DetailPressStyle())
            }
            .transition(.opacity)
        } else {
            Button(action: export) {
                HStack(spacing: 10) {
                    if stage == .writing {
                        ProgressView().tint(.white)
                        Text("Writing the doc")
                    } else {
                        Image(systemName: "arrow.down.doc")
                            .font(.system(size: 15, weight: .semibold))
                        Text("Export")
                    }
                }
                .font(.lm(.headline))
                .foregroundStyle(.white)
                .frame(maxWidth: .infinity)
                .frame(height: 56)
                .lit(.ink, lift: 0.6)
                .opacity(on.isEmpty ? 0.35 : 1)
            }
            .buttonStyle(DetailPressStyle())
            .disabled(on.isEmpty || stage == .writing)
            .transition(.opacity)
        }
    }

    private func export() {
        guard stage == .choose else { return }
        Haptics.medium()
        withAnimation(.snappy) { stage = .writing }
        Task { @MainActor in
            let url = try? DocFile.write(draft, parts: on)
            // Long enough to see that something was made.
            try? await Task.sleep(for: .milliseconds(900))
            guard let url else {
                withAnimation(.snappy) { stage = .choose }
                return
            }
            file = url
            Haptics.success()
            withAnimation(.spring(response: 0.45, dampingFraction: 0.86)) { stage = .ready }
        }
    }

    private func size(of file: URL) -> String {
        let bytes = (try? file.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}
