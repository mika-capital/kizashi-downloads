import AppKit
import WebKit

final class AppDelegate: NSObject, NSApplicationDelegate, WKNavigationDelegate {
  private var window: NSWindow?
  func applicationDidFinishLaunching(_ notification: Notification) {
    let view = WKWebView(frame: .zero)
    view.navigationDelegate = self
    let window = NSWindow(contentRect:NSRect(x:0,y:0,width:1280,height:850),styleMask:[.titled,.closable,.miniaturizable,.resizable],backing:.buffered,defer:false)
    window.title = "キザシ｜支店"
    window.contentView = view
    window.center()
    self.window = window
    window.makeKeyAndOrderFront(nil)
    NSApp.activate(ignoringOtherApps:true)
    view.load(URLRequest(url:URL(string:"https://kizashi-mika.mklmnv.chatgpt.site/app?demo=1&view=today")!))
  }
  func applicationShouldTerminateAfterLastWindowClosed(_ sender:NSApplication)->Bool { true }
  func webView(_ webView:WKWebView,decidePolicyFor action:WKNavigationAction,decisionHandler:@escaping (WKNavigationActionPolicy)->Void) {
    guard let url=action.request.url else { decisionHandler(.cancel);return }
    if url.host == "kizashi-mika.mklmnv.chatgpt.site" { decisionHandler(.allow) }
    else { if ["http","https"].contains(url.scheme ?? "") { NSWorkspace.shared.open(url) }; decisionHandler(.cancel) }
  }
}
@main struct Main {
  static func main() {
    let app=NSApplication.shared
    let delegate=AppDelegate()
    app.delegate=delegate
    app.setActivationPolicy(.regular)
    app.run()
    withExtendedLifetime(delegate) {}
  }
}
