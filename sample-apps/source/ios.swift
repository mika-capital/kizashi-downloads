import UIKit
import WebKit

final class Controller: UIViewController, WKNavigationDelegate {
    override func viewDidLoad() {
        super.viewDidLoad()
        let browser = WKWebView(frame: .zero)
        browser.navigationDelegate = self
        browser.translatesAutoresizingMaskIntoConstraints = false
        view.backgroundColor = UIColor(red: 0.965, green: 0.953, blue: 0.929, alpha: 1)
        view.addSubview(browser)
        NSLayoutConstraint.activate([browser.leadingAnchor.constraint(equalTo:view.leadingAnchor), browser.trailingAnchor.constraint(equalTo:view.trailingAnchor), browser.topAnchor.constraint(equalTo:view.safeAreaLayoutGuide.topAnchor), browser.bottomAnchor.constraint(equalTo:view.bottomAnchor)])
        browser.load(URLRequest(url: URL(string: START_URL)!))
    }
    func webView(_ webView: WKWebView, decidePolicyFor action: WKNavigationAction, decisionHandler: @escaping (WKNavigationActionPolicy) -> Void) {
        guard let url = action.request.url else { decisionHandler(.cancel); return }
        if url.host == "kizashi-mika.mklmnv.chatgpt.site" { decisionHandler(.allow) }
        else { if ["https", "http"].contains(url.scheme ?? "") { UIApplication.shared.open(url) }; decisionHandler(.cancel) }
    }
}
@main final class Application: UIResponder, UIApplicationDelegate {
    var window: UIWindow?
    func application(_ application: UIApplication, didFinishLaunchingWithOptions options: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds); window.rootViewController = Controller(); window.makeKeyAndVisible(); self.window = window; return true
    }
}
