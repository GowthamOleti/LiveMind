import SwiftUI
import UIKit

// Projects as folders on a desk. Each project is a folder with its name on the
// label; tap it and the front tips forward and its memories rise and fan out;
// tap a memory to look at it.
//
// The folder is the keepsake runtime (keepsake.js), exactly as written: its
// look and its motion are not touched. This file only says what is written on
// each folder and what is inside it, lays the folders out in a column, and
// tells the app which one is open.

// MARK: - The page

/// What is written on one folder, and the papers inside it.
struct FolderSheet: Codable {
    /// On the label. The runtime keeps 24 characters; about 14 fit.
    var label: String
    /// How many memories the project has.
    var count: Int
    /// On the tab at the top.
    var tab: String
    /// On the sticky note. The runtime keeps 28 characters.
    var note: String
    var papers: [Paper]

    struct Paper: Codable {
        /// The picture's file name.
        var src: String
        /// "Title / when". Shown under the paper once it is picked up.
        var caption: String
    }
}

enum FolderPage {
    /// - clearance: room kept under the last folder, above the bottom safe area.
    static func page(_ folders: [FolderSheet], files: [String: WebFile], clearance: Double) -> WebPage {
        let data = (try? JSONEncoder().encode(folders)).flatMap { String(data: $0, encoding: .utf8) } ?? "[]"
        return WebPage.document(
            name: "folders",
            runtime: "keepsake.js",
            // The runtime looks for the first before it reaches for a web font:
            // with it here, it never does. The second stops it adding a sample
            // of its own to the page.
            head: #"<meta id="mfk-fonts" name="lm-fonts" content="bundled"><script>window.MF_KEEPSAKE_NO_AUTO = true;</script>"#,
            style: style.replacingOccurrences(of: "/*CLEAR*/0", with: String(Int(clearance.rounded()))),
            body: #"<main id="shelf"></main>"#,
            script: script.replacingOccurrences(of: "/*FOLDERS*/[]", with: data),
            files: files)
    }

    /// The runtime's labels ask for Noto Sans JP first. Under that name they get
    /// the app's own face. The rest is the column the folders sit in.
    private static let style = #"""
    @font-face{font-family:"Noto Sans JP";src:url("GoogleSansFlex.ttf") format("truetype");font-weight:1 1000;font-display:block}
    #shelf{position:relative;overflow-x:clip;padding:12px 0 calc(env(safe-area-inset-bottom, 0px) + /*CLEAR*/0px)}
    .folder{position:relative;height:var(--tall);margin-top:calc(var(--lap) * -1);pointer-events:none;
      animation:lm-rise .55s cubic-bezier(.2,.8,.2,1) backwards;animation-delay:calc(var(--n) * 70ms)}
    .folder:first-child{margin-top:0}
    .folder.open{z-index:2}
    .folder .host{position:absolute;inset:0}
    /* Only the folder itself takes a touch, not the room kept round it. */
    .folder .mfk-root,.folder .mfk-stage{pointer-events:none}
    .folder .mfk-obj{pointer-events:auto}
    /* A paper's corner may turn past the room the runtime keeps for it. */
    .folder .mfk-root{overflow:visible}
    /* The app's face hangs lower than the one the label was cut for. */
    .folder .mfk-fholder b{line-height:1.3;top:10px}
    @keyframes lm-rise{from{opacity:0;transform:translateY(16px)}}
    @media (prefers-reduced-motion: reduce){.folder{animation:none}}
    """#

    private static let script = #"""
    (function () {
      var folders = /*FOLDERS*/[];
      var shelf = document.getElementById('shelf');
      var apis = [];
      var open = -1;        // the folder that is open
      var busy = false;     // a paper is out of its folder
      var swapping = false; // one folder is closing because another was tapped

      // The runtime frames a folder with room for its papers once they are out:
      // 352 by 300 round a folder of 300 by 236, never drawn larger than life.
      // Folders sit 44 apart, so the room one keeps above itself for its papers
      // overlaps the folder before it.
      function measure() {
        var w = document.documentElement.clientWidth;
        var pad = Math.min(24, w * 0.04);
        var k = Math.min(1, (w - 2 * pad) / 352);
        shelf.style.setProperty('--tall', Math.ceil(300 * k + 2 * pad) + 'px');
        shelf.style.setProperty('--lap', Math.max(0, Math.round(2 * pad + 64 * k - 44)) + 'px');
      }
      measure();
      window.addEventListener('resize', measure);

      // Bring an opened folder, and the room its papers need, into view.
      function reveal(cell) {
        var box = cell.getBoundingClientRect();
        var floor = window.innerHeight - (parseFloat(getComputedStyle(shelf).paddingBottom) || 0);
        var by = 0;
        if (box.top < 0) by = box.top;
        else if (box.bottom > floor) by = Math.min(box.bottom - floor, box.top);
        if (Math.abs(by) > 1) window.scrollBy({ top: by, behavior: 'smooth' });
      }

      function changed(i, state) {
        var cell = shelf.children[i];
        if (state === 'open') {
          open = i;
          cell.classList.add('open');
          reveal(cell);
          lm.post('open', { index: i });
        } else if (state === 'closed') {
          if (open === i) {
            open = -1;
            if (!swapping) lm.post('close', { index: i });
          }
          // Its papers stay on top until they are back inside.
          setTimeout(function () { if (apis[i].state === 'closed') cell.classList.remove('open'); }, 700);
        }
      }

      folders.forEach(function (f, i) {
        var cell = document.createElement('section');
        cell.className = 'folder';
        cell.dataset.i = i;
        cell.style.setProperty('--n', i);
        var host = document.createElement('div');
        host.className = 'host';
        cell.appendChild(host);
        shelf.appendChild(cell);
        // Only the words and the papers are set. The kind (folder), its colours
        // and its motion are the runtime's own.
        apis[i] = MFKeepsake.createKeepsake(host, {
          heading: f.label,
          subtitle: f.count + (f.count === 1 ? ' MEMORY' : ' MEMORIES'),
          tabText: f.tab,
          noteText: f.note,
          hint: 'Tap anywhere to put it back',
          fit: 'cover',
          background: 'none'
        }, {
          items: f.papers,
          // The page scrolls, and the runtime opens a folder the moment it is
          // touched. So the taps are read here, and the runtime is told what to do.
          interactive: false,
          dark: false,
          onState: function (state) { changed(i, state); },
          onPick: function (n) { if (n < 0) { busy = false; lm.post('drop', { index: i }); } }
        });
      });

      function tap(at) {
        if (busy || !at || !at.closest || at.closest('.mfk-focus')) return;
        var folder = at.closest('.mfk-obj');
        if (!folder) {
          if (open >= 0) apis[open].close();
          return;
        }
        var i = +folder.closest('.folder').dataset.i;
        if (apis[i].state !== 'open') {
          if (open >= 0 && open !== i) {
            swapping = true;
            apis[open].close();
            swapping = false;
          }
          apis[i].open();
          return;
        }
        var paper = at.closest('.mfk-pickable');
        var n = paper ? Array.prototype.indexOf.call(folder.querySelectorAll('.mfk-pickable'), paper) : -1;
        if (n < 0) {
          apis[i].close();
          return;
        }
        busy = true;
        apis[i].lift(n);
        if (apis[i].debug && apis[i].debug.state().lifted < 0) busy = false;
        if (busy) lm.post('lift', { index: i, paper: n });
      }

      // A tap is a touch that comes up where it went down, soon after, with the
      // page not having moved under it. A scroll is not a tap.
      var down = null;
      window.addEventListener('pointerdown', function (e) {
        down = e.isPrimary === false ? null : { x: e.clientX, y: e.clientY, t: e.timeStamp, at: e.target, top: window.scrollY };
      }, true);
      window.addEventListener('pointercancel', function () { down = null; }, true);
      window.addEventListener('pointerup', function (e) {
        var d = down;
        down = null;
        if (!d) return;
        if (Math.hypot(e.clientX - d.x, e.clientY - d.y) > 10 || e.timeStamp - d.t > 600) return;
        if (Math.abs(window.scrollY - d.top) > 2) return;
        tap(d.at);
      }, true);

      // For the app.
      window.folders = {
        close: function () { if (!busy && open >= 0) apis[open].close(); }
      };
      lm.post('ready', { count: folders.length });
    })();
    """#
}

// MARK: - The view

extension Project {
    /// What goes on this project's folder and in it: a short name for the label,
    /// a line for the sticky note, and the memories it is made of.
    var sheet: FolderSheet {
        let known = Self.desk[title]
        let first = people.first?.name.split(separator: " ").first.map(String.init)
        let papers = known?.papers ?? [(art, "\(title) / This week")]
        return FolderSheet(label: known?.label ?? title,
                           count: memories,
                           tab: (first ?? "This week").uppercased(),
                           note: known?.note ?? note,
                           papers: papers.map { .init(src: "scene-\($0.0.rawValue).jpg", caption: $0.1) })
    }

    private static let desk: [String: (label: String, note: String, papers: [(Illo, String)])] = [
        "Home PRD": ("Home PRD", "Review on Monday", [
            (.meeting, "Design sync / Today · 11:00 AM"),
            (.focus, "Weekly planning with Daniel / Monday · 10:00 AM"),
            (.call, "Partner call with Apple / Wednesday · 5:00 PM")
        ]),
        "Memory Lane launch": ("Memory Lane", "Ships in January", [
            (.meeting, "Q1 roadmap review / Tuesday · 4:00 PM"),
            (.focus, "Design critique / Tuesday · 11:00 AM"),
            (.coffee, "Standup and coffee / Today · 9:10 AM")
        ]),
        "Onboarding copy": ("Onboarding", "Kunal is waiting", [
            (.meeting, "Onboarding review / Yesterday · 2:00 PM"),
            (.mail, "Kunal's latest draft / Mail · Thursday"),
            (.coffee, "Standup / Yesterday · 9:30 AM")
        ]),
        "Kochi trip": ("Kochi trip", "Fly out Sunday", [
            (.flight, "Booked the Kochi flight / Monday · 9:20 PM"),
            (.kochi, "Call with Rahul / Yesterday · 10:40 PM"),
            (.date, "Call with Meera / Today · 1:15 PM")
        ])
    ]
}

/// The pictures on the papers, as files the page can ask for.
private enum FolderArt {
    private static var made: [String: WebFile] = [:]

    /// Reads the pictures out of the asset catalog, off the main thread, once.
    static func files(named names: Set<String>) async -> [String: WebFile] {
        let missing = names.subtracting(made.keys).sorted()
        if !missing.isEmpty {
            let read = await Task.detached(priority: .userInitiated) { () -> [String: Data] in
                var out: [String: Data] = [:]
                for file in missing {
                    let asset = (file as NSString).deletingPathExtension
                    if let data = UIImage(named: asset)?.jpegData(compressionQuality: 0.85) { out[file] = data }
                }
                return out
            }.value
            for (file, data) in read { made[file] = WebFile(data: data, mime: "image/jpeg") }
        }
        return made.filter { names.contains($0.key) }
    }
}

/// The column of folders.
struct ProjectFolders: View {
    let projects: [Project]
    /// The project whose folder is open, if one is. Nil while one of its papers
    /// is picked up.
    @Binding var open: Project?
    var link: WebLink
    /// Room kept under the last folder, above the bottom safe area.
    var clearance: CGFloat

    @State private var page: WebPage?

    var body: some View {
        ZStack {
            if let page {
                WebHost(page: page, scrolls: true, link: link, onMessage: hear)
                    .transition(.opacity)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .task {
            guard page == nil else { return }
            let sheets = projects.map(\.sheet)
            let files = await FolderArt.files(named: Set(sheets.flatMap { $0.papers.map(\.src) }))
            withAnimation(.easeOut(duration: 0.2)) {
                page = FolderPage.page(sheets, files: files, clearance: clearance)
            }
        }
    }

    private func hear(_ message: WebMessage) {
        switch message.type {
        case "open":
            guard let i = message.int("index"), projects.indices.contains(i) else { return }
            Haptics.light()
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) { open = projects[i] }
        case "close":
            withAnimation(.spring(response: 0.34, dampingFraction: 0.9)) { open = nil }
        case "lift":
            Haptics.soft()
            // The paper has the page to itself until it is put back.
            withAnimation(.spring(response: 0.34, dampingFraction: 0.9)) { open = nil }
        case "drop":
            guard let i = message.int("index"), projects.indices.contains(i) else { return }
            withAnimation(.spring(response: 0.4, dampingFraction: 0.82)) { open = projects[i] }
        default:
            break
        }
    }
}
