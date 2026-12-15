import SwiftUI

/// The feed uses Brink's selected ink capsule and interactive glass shortcuts.
struct MemoryFolders: View {
    let onSearch: () -> Void
    @Binding var selection: Folder?
    let hasTasks: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    enum Folder: String, CaseIterable, Identifiable {
        case tasks = "Tasks", people = "People", projects = "Projects", digests = "Digests"
        var id: String { rawValue }
        static var customizable: [Folder] { allCases.filter { $0 != .tasks } }
    }

    @AppStorage("memoryFolderOrder") private var order = "People,Projects,Digests"
    @AppStorage("hiddenMemoryFolders") private var hidden = ""
    @State private var editing = false

    private var folders: [Folder] {
        let saved = order.split(separator: ",").compactMap { Folder(rawValue: String($0)) }.filter { $0 != .tasks }
        return saved + Folder.customizable.filter { !saved.contains($0) }
    }

    private var excluded: Set<String> { Set(hidden.split(separator: ",").map(String.init)) }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 4) {
                    HStack(spacing: 10) {
                        icon("magnifyingglass", label: "Search", action: onSearch)
                        pills
                        icon("slider.horizontal.3", label: "Customize folders") { editing = true }
                    }
                    .padding(.horizontal, LM.page)
                }
            }
            .scrollClipDisabled()
            .onChange(of: selection) { _, folder in
                withAnimation(.snappy) { proxy.scrollTo(folder?.rawValue ?? "All", anchor: .center) }
            }
        }
        .onChange(of: hidden) { _, _ in
            if let selection, excluded.contains(selection.rawValue) { self.selection = nil }
        }
        .padding(.horizontal, -LM.page)
        .sheet(isPresented: $editing) { editor }
    }

    private var pills: some View {
        HStack(spacing: 10) {
            if hasTasks {
                pill(.tasks)
                    .transition(reduceMotion ? .opacity : .scale(scale: 0.7, anchor: .leading).combined(with: .opacity))
            }
            pill(nil)
            ForEach(folders.filter { !excluded.contains($0.rawValue) }) { folder in
                pill(folder)
            }
        }
        .animation(reduceMotion ? nil : .spring(response: 0.4, dampingFraction: 0.85), value: hasTasks)
        .foregroundStyle(LM.ink)
        .buttonStyle(BrinkPressStyle())
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func pill(_ folder: Folder?) -> some View {
        let selected = selection == folder
        let name = folder?.rawValue ?? "All"
        return Button {
            guard !selected else { return }
            Haptics.selection()
            selection = folder
        } label: {
            Text(name)
                .font(.lm(.callout, .medium))
                .fixedSize()
                .foregroundStyle(selected ? Color.white : LM.ink)
                .padding(.horizontal, 17)
                .frame(minWidth: 62, minHeight: 52)
                .background(selected ? LM.ink : Color.clear, in: .capsule)
                .glassEffect(selected ? .identity : .regular.interactive(), in: .capsule)
                .contentShape(.capsule)
        }
        .accessibilityAddTraits(selected ? .isSelected : [])
        .id(name)
    }

    private func icon(_ name: String, label: String, action: @escaping () -> Void) -> some View {
        Button {
            Haptics.light()
            action()
        } label: {
            Image(systemName: name)
                .font(.system(size: 19, weight: .medium))
                .foregroundStyle(LM.ink)
                .frame(width: 52, height: 52)
                .glassEffect(.regular.interactive(), in: .circle)
                .contentShape(.circle)
        }
        .buttonStyle(BrinkPressStyle())
        .accessibilityLabel(label)
    }

    private var editor: some View {
        NavigationStack {
            List {
                Section {
                    ForEach(folders) { folder in
                        Button {
                            var next = excluded
                            if !next.insert(folder.rawValue).inserted { next.remove(folder.rawValue) }
                            hidden = next.sorted().joined(separator: ",")
                        } label: {
                            HStack(spacing: 12) {
                                Image(systemName: excluded.contains(folder.rawValue) ? "circle" : "checkmark.circle.fill")
                                Text(folder.rawValue)
                                Spacer()
                            }
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityValue(excluded.contains(folder.rawValue) ? "Hidden" : "Visible")
                    }
                    .onMove { source, target in
                        var next = folders
                        next.move(fromOffsets: source, toOffset: target)
                        order = next.map(\.rawValue).joined(separator: ",")
                    }
                } footer: {
                    Text("Tap to show or hide a folder. Drag to reorder.")
                }
                Button("Reset to default") {
                    order = Folder.customizable.map(\.rawValue).joined(separator: ",")
                    hidden = ""
                }
            }
            .scrollContentBackground(.hidden)
            .background(Color.white)
            .environment(\.editMode, .constant(.active))
            .navigationTitle("Customize folders")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { editing = false }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .presentationBackground(Color.white)
        .presentationDragIndicator(.visible)
    }
}
