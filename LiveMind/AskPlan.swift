import SwiftUI

// How Ask answers a question that wants a list back: "Plan my week".
//
// The answer is the Prompt Ripple card from the interactions runtime
// (interactions.js), exactly as written: the question sits in its prompt, the
// rows grow out of it while it thinks, then a light washes across them and each
// row comes out of the blur as the light reaches it. The card stays live: the
// prompt can be edited, the row count changed, and it can be asked again.
//
// This file only gives the card its rows, which come from what LiveMind has
// heard, and sizes the view to the card.

// MARK: - The page

/// One line of a plan: when, what, who it is with and where it stands.
struct PlanRow: Codable {
    var day: String
    var task: String
    /// Initials. The card shows two letters.
    var owner: String
    /// One of the card's own: Done, In review, Draft, Waiting.
    var status: String
    /// 1 matters most. A short plan keeps the rows that matter most.
    var rank: Int
    /// Words in a question that bring this row in first.
    var tags: [String]
}

enum PlanPage {
    /// Room kept above and below the card: the light washes out past its edge.
    static let halo: Double = 56

    static func page(question: String, rows: [PlanRow]) -> WebPage {
        struct Plan: Codable {
            var question: String
            var rows: [PlanRow]
            /// How long it thinks, in milliseconds.
            var think: Int
        }
        let plan = Plan(question: question, rows: rows, think: 1100)
        let data = (try? JSONEncoder().encode(plan)).flatMap { String(data: $0, encoding: .utf8) } ?? "{}"
        return WebPage.document(
            name: "plan",
            runtime: "interactions.js",
            style: style.replacingOccurrences(of: "/*HALO*/0", with: String(Int(halo))),
            body: #"<main id="stage"></main>"#,
            script: script.replacingOccurrences(of: "/*PLAN*/{}", with: data),
            // The prompt is a field: it has to take a caret and a selection.
            selectable: true)
    }

    /// The card is centred with its own side margin. Its face is set from out
    /// here, on the element itself; its colours are left alone.
    private static let style = #"""
    #stage{display:flex;justify-content:center;padding:/*HALO*/0px 0}
    prompt-ripple{font-family:"Google Sans Flex",-apple-system,system-ui,sans-serif;animation:lm-in .4s cubic-bezier(.2,.8,.2,1) backwards}
    @keyframes lm-in{from{opacity:0;transform:translateY(10px)}}
    @media (prefers-reduced-motion: reduce){prompt-ripple{animation:none}}
    """#

    private static let script = #"""
    (function () {
      var plan = /*PLAN*/{};
      var stage = document.getElementById('stage');
      var card = null;

      // The rows for a question. A name or a project in it brings those rows in
      // first; a short plan keeps what matters most; the days stay in order.
      function pick(prompt, count) {
        var words = String(prompt || '').toLowerCase().match(/[a-z0-9]+/g) || [];
        var rows = plan.rows.map(function (row, at) {
          var named = row.tags.some(function (tag) { return words.indexOf(tag) >= 0; });
          return { row: row, at: at, named: named };
        });
        rows.sort(function (a, b) { return (b.named - a.named) || (a.row.rank - b.row.rank); });
        return rows.slice(0, count)
          .sort(function (a, b) { return a.at - b.at; })
          .map(function (r) { return { day: r.row.day, task: r.row.task, owner: r.row.owner, status: r.row.status }; });
      }

      function wait(ms, signal) {
        return new Promise(function (done, stop) {
          var timer = setTimeout(done, ms);
          if (signal) signal.addEventListener('abort', function () {
            clearTimeout(timer);
            stop(new DOMException('aborted', 'AbortError'));
          }, { once: true });
        });
      }

      function report() {
        if (card) lm.post('height', { value: Math.ceil(card.getBoundingClientRect().height) });
      }

      function mount() {
        if (card) return;
        card = document.createElement('prompt-ripple');
        card.generate = function (prompt, options) {
          return wait(plan.think, options.signal).then(function () { return pick(prompt, options.rows); });
        };
        card.set({ prompt: plan.question });
        ['generate', 'done', 'undo', 'stop', 'error', 'rows'].forEach(function (name) {
          card.addEventListener(name, function () { lm.post(name, {}); });
        });
        stage.appendChild(card);
        new ResizeObserver(report).observe(card);
        report();
        lm.post('ready', {});
        // Asked from the composer, so it answers without being pressed.
        setTimeout(function () { card.run(); }, 450);
      }

      // The card measures its keys when it is made, so the face has to be in first.
      var face = document.fonts && document.fonts.load
        ? Promise.race([document.fonts.load('500 14px "Google Sans Flex"'), new Promise(function (go) { setTimeout(go, 800); })])
        : Promise.resolve();
      face.then(mount, mount);
    })();
    """#
}

// MARK: - The view

enum AskPlan {
    /// The suggestion that shows it off.
    static let starter = "Plan my week"

    /// A question that wants a list back, not a paragraph.
    static func wants(_ text: String) -> Bool {
        let text = text.lowercased()
        if text.contains("my week") { return true }
        let words = Set(text.split { !$0.isLetter && $0 != "-" }.map(String.init))
        return !words.isDisjoint(with: ["plan", "list", "to-do", "todo", "checklist", "agenda"])
    }

    /// The week ahead, from what LiveMind has heard: what you owe, what you are
    /// owed, and what is in the calendar. In the order it happens.
    static var week: [PlanRow] {
        [
            PlanRow(day: "Fri", task: "Copy notes for Kunal", owner: People.kunal.initials, status: "Waiting",
                    rank: 1, tags: ["kunal", "onboarding", "copy", "notes"]),
            PlanRow(day: "Fri", task: "Chase Apple's guidelines", owner: People.aradhana.initials, status: "Waiting",
                    rank: 6, tags: ["aradhana", "apple", "guidelines"]),
            PlanRow(day: "Sat", task: "Date night at Toit, 8 PM", owner: People.meera.initials, status: "Draft",
                    rank: 3, tags: ["meera", "date", "toit", "dinner"]),
            PlanRow(day: "Sun", task: "Flight to Kochi, 2:15 PM", owner: People.rahul.initials, status: "Done",
                    rank: 4, tags: ["kochi", "flight", "rahul", "trip", "airport"]),
            PlanRow(day: "Sun", task: "Visuals from Anmol", owner: People.anmol.initials, status: "Waiting",
                    rank: 5, tags: ["anmol", "visuals", "pager"]),
            PlanRow(day: "Mon", task: "Home PRD for Daniel", owner: People.daniel.initials, status: "Draft",
                    rank: 2, tags: ["daniel", "prd", "home", "leadership"]),
            PlanRow(day: "Mon", task: "Cousin's dinner in Kochi", owner: People.meera.initials, status: "Draft",
                    rank: 7, tags: ["meera", "kochi", "cousin", "dinner", "trip"])
        ]
    }
}

/// The card, in the thread. It runs across the page's margins, because the
/// card keeps a margin of its own and its light spills past its edge.
struct AskPlanCard: View {
    let question: String
    /// The card got taller or shorter.
    var onGrow: () -> Void

    @State private var page: WebPage
    /// The card's own height, as the page reports it. This is the card at rest.
    @State private var height: CGFloat = 92

    init(question: String, onGrow: @escaping () -> Void = {}) {
        self.question = question
        self.onGrow = onGrow
        _page = State(initialValue: PlanPage.page(question: question, rows: AskPlan.week))
    }

    var body: some View {
        WebHost(page: page, onMessage: hear)
            .frame(height: height + 2 * PlanPage.halo)
            // The room for the light lies over what is above and below.
            .padding(.vertical, -PlanPage.halo)
            .padding(.horizontal, -LM.page)
    }

    private func hear(_ message: WebMessage) {
        switch message.type {
        case "height":
            guard let value = message.double("value"), value > 1, abs(value - height) > 0.5 else { return }
            height = value
            onGrow()
        case "generate", "undo", "stop":
            Haptics.light()
        case "done":
            Haptics.success()
        case "rows":
            Haptics.selection()
        default:
            break
        }
    }
}
