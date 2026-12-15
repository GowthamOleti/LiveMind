import SwiftUI
import WebKit

// Some of LiveMind is drawn with web code: the folders on Projects and the
// prompt card in Ask. This is what shows such a page. A page is put together in
// the app and never leaves it. There is no network behind it: its scripts, its
// font and its pictures come out of the bundle or are handed over with it, and
// anything else it asks for is refused.

// MARK: - The page

/// A file a page may ask for by name.
struct WebFile {
    var data: Data
    var mime: String
}

/// One page, and the files that go with it.
struct WebPage {
    /// For the log, when the page has something to complain about.
    var name: String
    var html: String
    /// Looked in before the bundle.
    var files: [String: WebFile] = [:]

    /// Changes when the page does, so it is only loaded again when it has to be.
    var stamp: Int {
        var h = Hasher()
        h.combine(name)
        h.combine(html)
        for key in files.keys.sorted() {
            h.combine(key)
            h.combine(files[key]?.data.count ?? 0)
        }
        return h.finalize()
    }

    /// A whole document round a page's own parts.
    ///
    /// - runtime: a script in the bundle, loaded before the page's own script.
    /// - selectable: text can be selected. Off unless the page has a field to type in.
    static func document(name: String, runtime: String, head: String = "", style: String, body: String,
                         script: String, selectable: Bool = false, files: [String: WebFile] = [:]) -> WebPage {
        let html = shell
            .replacingOccurrences(of: "<!--HEAD-->", with: head)
            .replacingOccurrences(of: "/*SELECT*/", with: selectable ? "" : still)
            .replacingOccurrences(of: "/*STYLE*/", with: style)
            .replacingOccurrences(of: "<!--BODY-->", with: body)
            .replacingOccurrences(of: "RUNTIME.js", with: runtime)
            .replacingOccurrences(of: "/*SCRIPT*/", with: script)
        return WebPage(name: name, html: html, files: files)
    }

    private static let still = "html{-webkit-user-select:none;user-select:none}"

    /// What every page starts from. The policy line lets a page load only from
    /// the app itself. The first script gives it a way to speak to the app and
    /// passes on anything that goes wrong.
    private static let shell = #"""
    <!doctype html>
    <html lang="en">
    <head>
    <meta charset="utf-8">
    <meta name="viewport" content="width=device-width,initial-scale=1,maximum-scale=1,user-scalable=no,viewport-fit=cover">
    <meta http-equiv="Content-Security-Policy" content="default-src 'none'; script-src lm: 'unsafe-inline'; style-src lm: 'unsafe-inline'; img-src lm: data: blob:; font-src lm: data:">
    <meta name="color-scheme" content="light">
    <!--HEAD-->
    <style>
    @font-face{font-family:"Google Sans Flex";src:url("GoogleSansFlex.ttf") format("truetype");font-weight:1 1000;font-display:block}
    html{color-scheme:light;-webkit-text-size-adjust:100%;text-size-adjust:100%}
    html,body{margin:0;padding:0;background:transparent}
    body{font-family:"Google Sans Flex",-apple-system,system-ui,sans-serif;color:#121212;-webkit-touch-callout:none;-webkit-tap-highlight-color:transparent;touch-action:manipulation}
    /*SELECT*/
    /*STYLE*/
    </style>
    <script>
    window.lm = {
      post(type, body) {
        try { window.webkit.messageHandlers.lm.postMessage(Object.assign({ type: type }, body || {})); } catch (e) {}
      }
    };
    window.addEventListener('error', function (e) {
      if (e.target && e.target !== window && (e.target.src || e.target.href)) {
        lm.post('error', { message: 'could not load ' + (e.target.src || e.target.href) });
      } else {
        lm.post('error', { message: String(e.message || e), source: String(e.filename || ''), line: e.lineno || 0 });
      }
    }, true);
    window.addEventListener('unhandledrejection', function (e) {
      lm.post('error', { message: 'unhandled: ' + String((e.reason && e.reason.message) || e.reason) });
    });
    (function () {
      var say = console.error;
      console.error = function () {
        try { lm.post('error', { message: Array.prototype.map.call(arguments, String).join(' ') }); } catch (e) {}
        say.apply(console, arguments);
      };
    })();
    </script>
    </head>
    <body>
    <!--BODY-->
    <script src="RUNTIME.js"></script>
    <script>
    /*SCRIPT*/
    </script>
    </body>
    </html>
    """#
}

/// Answers a page's requests out of the app. Nothing it serves comes from anywhere else.
final class WebLocal: NSObject, WKURLSchemeHandler {
    static let scheme = "lm"
    static let home = URL(string: "lm://local/index.html")!

    var page: WebPage

    init(page: WebPage) {
        self.page = page
    }

    func webView(_ webView: WKWebView, start task: any WKURLSchemeTask) {
        guard let url = task.request.url, let file = file(named: url.lastPathComponent),
              let response = HTTPURLResponse(url: url, statusCode: 200, httpVersion: "HTTP/1.1", headerFields: [
                "Content-Type": file.mime,
                "Content-Length": String(file.data.count),
                "Cache-Control": "no-store",
                "Access-Control-Allow-Origin": "*"
              ]) else {
            task.didFailWithError(URLError(.fileDoesNotExist))
            return
        }
        task.didReceive(response)
        task.didReceive(file.data)
        task.didFinish()
    }

    func webView(_ webView: WKWebView, stop task: any WKURLSchemeTask) {}

    /// The page itself, then what came with it, then the bundle.
    func file(named name: String) -> WebFile? {
        if name == "index.html" {
            return WebFile(data: Data(page.html.utf8), mime: "text/html; charset=utf-8")
        }
        if let file = page.files[name] { return file }
        if let file = Self.bundled[name] { return file }
        let path = name as NSString
        guard let mime = Self.kinds[path.pathExtension.lowercased()],
              let url = Bundle.main.url(forResource: path.deletingPathExtension, withExtension: path.pathExtension),
              let data = try? Data(contentsOf: url) else { return nil }
        let file = WebFile(data: data, mime: mime)
        Self.bundled[name] = file
        return file
    }

    /// The only kinds of file the bundle gives out.
    private static let kinds = [
        "js": "text/javascript; charset=utf-8",
        "ttf": "font/ttf",
        "jpg": "image/jpeg",
        "png": "image/png"
    ]
    /// Read once: the font alone is close to four megabytes.
    private static var bundled: [String: WebFile] = [:]
}

// MARK: - The view

/// Something a page told the app.
struct WebMessage {
    let type: String
    let body: [String: Any]

    func int(_ key: String) -> Int? { (body[key] as? NSNumber)?.intValue }
    func double(_ key: String) -> Double? { (body[key] as? NSNumber)?.doubleValue }
    func string(_ key: String) -> String? { body[key] as? String }
}

/// Lets the app speak to a page it is showing.
final class WebLink {
    fileprivate(set) weak var view: WKWebView?

    func run(_ script: String) {
        view?.evaluateJavaScript(script) { _, error in
            if let error { NSLog("[web] could not run script: %@", error.localizedDescription) }
        }
    }
}

/// Shows a page: see-through, with no zoom, no link previews and nothing kept
/// once it has gone.
struct WebHost: UIViewRepresentable {
    var page: WebPage
    /// The page scrolls inside the view. Off for a page that is sized to what it holds.
    var scrolls = false
    var link: WebLink?
    var onMessage: (WebMessage) -> Void = { _ in }

    func makeCoordinator() -> Coordinator {
        Coordinator(page: page)
    }

    func makeUIView(context: Context) -> WKWebView {
        let c = context.coordinator
        c.onMessage = onMessage

        let config = WKWebViewConfiguration()
        config.websiteDataStore = .nonPersistent()
        config.setURLSchemeHandler(c.local, forURLScheme: WebLocal.scheme)
        config.userContentController.add(WebEar(c), name: "lm")
        config.dataDetectorTypes = []
        config.suppressesIncrementalRendering = true

        let view = WKWebView(frame: .zero, configuration: config)
        view.navigationDelegate = c
        view.isOpaque = false
        view.backgroundColor = .clear
        view.underPageBackgroundColor = .clear
        // The app is always light, whatever the window has been told.
        view.overrideUserInterfaceStyle = .light
        view.allowsLinkPreview = false
        view.allowsBackForwardNavigationGestures = false

        let scroll = view.scrollView
        scroll.backgroundColor = .clear
        scroll.contentInsetAdjustmentBehavior = .never
        scroll.isScrollEnabled = scrolls
        scroll.bounces = scrolls
        scroll.alwaysBounceHorizontal = false
        scroll.showsVerticalScrollIndicator = false
        scroll.showsHorizontalScrollIndicator = false
        scroll.pinchGestureRecognizer?.isEnabled = false
        // A page that does not scroll is held still, even when the keyboard
        // comes up for a field in it.
        if !scrolls { scroll.delegate = c }
        #if DEBUG
        view.isInspectable = true
        #endif

        link?.view = view
        view.load(URLRequest(url: WebLocal.home))
        return view
    }

    func updateUIView(_ view: WKWebView, context: Context) {
        let c = context.coordinator
        c.onMessage = onMessage
        link?.view = view
        let stamp = page.stamp
        if stamp != c.stamp {
            c.stamp = stamp
            c.local.page = page
            view.load(URLRequest(url: WebLocal.home))
        }
    }

    static func dismantleUIView(_ view: WKWebView, coordinator: Coordinator) {
        view.configuration.userContentController.removeScriptMessageHandler(forName: "lm")
        view.navigationDelegate = nil
        view.scrollView.delegate = nil
    }

    final class Coordinator: NSObject, WKNavigationDelegate, UIScrollViewDelegate {
        let local: WebLocal
        var stamp: Int
        var onMessage: (WebMessage) -> Void = { _ in }

        init(page: WebPage) {
            local = WebLocal(page: page)
            stamp = page.stamp
        }

        /// The page may load itself and nothing else. A link, a redirect, a new
        /// window: all refused.
        func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction) async -> WKNavigationActionPolicy {
            guard let url = action.request.url, url.scheme == WebLocal.scheme, url.host == "local" else { return .cancel }
            return .allow
        }

        func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
            NSLog("[web] %@: %@", local.page.name, error.localizedDescription)
        }

        func webView(_ webView: WKWebView, didFailProvisionalNavigation navigation: WKNavigation!, withError error: Error) {
            NSLog("[web] %@: %@", local.page.name, error.localizedDescription)
        }

        /// The system took the page's process away: bring the page back.
        func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
            NSLog("[web] %@: the page was stopped, loading it again", local.page.name)
            webView.load(URLRequest(url: WebLocal.home))
        }

        func hear(_ body: Any) {
            guard let body = body as? [String: Any], let type = body["type"] as? String else { return }
            if type == "error" {
                let line = (body["line"] as? NSNumber).map { " (line \($0))" } ?? ""
                NSLog("[web] %@: %@%@", local.page.name, body["message"] as? String ?? "unknown error", line)
            }
            onMessage(WebMessage(type: type, body: body))
        }

        func scrollViewDidScroll(_ scrollView: UIScrollView) {
            if !scrollView.isScrollEnabled, scrollView.contentOffset != .zero {
                scrollView.contentOffset = .zero
            }
        }
    }
}

/// What the page's messages arrive at. It holds the coordinator weakly, so the
/// page going away is enough to let everything go.
private final class WebEar: NSObject, WKScriptMessageHandler {
    weak var coordinator: WebHost.Coordinator?

    init(_ coordinator: WebHost.Coordinator) {
        self.coordinator = coordinator
    }

    func userContentController(_ controller: WKUserContentController, didReceive message: WKScriptMessage) {
        coordinator?.hear(message.body)
    }
}
