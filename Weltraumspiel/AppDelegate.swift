import UIKit
import WebKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {
    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        true
    }

    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        let config = UISceneConfiguration(name: "Default", sessionRole: connectingSceneSession.role)
        config.delegateClass = SceneDelegate.self
        return config
    }
}

/// Ab iOS 27 muss jede App mit "Scenes" starten (geht auch auf dem iPod mit iOS 15).
class SceneDelegate: UIResponder, UIWindowSceneDelegate {
    var window: UIWindow?

    func scene(_ scene: UIScene, willConnectTo session: UISceneSession,
               options connectionOptions: UIScene.ConnectionOptions) {
        guard let windowScene = scene as? UIWindowScene else { return }
        let w = UIWindow(windowScene: windowScene)
        w.rootViewController = GameViewController()
        w.makeKeyAndVisible()
        window = w
    }
}

/// Zeigt das Spiel (Weltraumspiel.html) im Vollbild.
/// Den Spielstand speichert die App selbst (UserDefaults), damit er sicher erhalten bleibt.
class GameViewController: UIViewController, WKScriptMessageHandler {
    private let saveKey = "weltraumspiel-save"
    private var webView: WKWebView!

    override var prefersStatusBarHidden: Bool { true }
    override var prefersHomeIndicatorAutoHidden: Bool { true }
    override var preferredScreenEdgesDeferringSystemGestures: UIRectEdge { .all }
    // iPhone/iPod: nur quer. iPad: alle Richtungen (Pflicht für iPad-Fenster), das Spiel zeigt hochkant einen Dreh-Hinweis.
    override var supportedInterfaceOrientations: UIInterfaceOrientationMask {
        UIDevice.current.userInterfaceIdiom == .pad ? .all : .landscape
    }

    override func loadView() {
        let config = WKWebViewConfiguration()
        let content = WKUserContentController()

        // Gespeicherten Spielstand vor dem Spielstart an die Seite geben.
        let saved = UserDefaults.standard.string(forKey: saveKey) ?? ""
        let data = try? JSONSerialization.data(withJSONObject: [saved], options: [])
        let arrayLiteral = data.flatMap { String(data: $0, encoding: .utf8) } ?? "[\"\"]"
        content.addUserScript(WKUserScript(source: "window.__nativeSave = \(arrayLiteral)[0];",
                                           injectionTime: .atDocumentStart, forMainFrameOnly: true))
        content.add(WeakHandler(self), name: "save")

        config.userContentController = content
        config.websiteDataStore = .default()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []

        webView = WKWebView(frame: .zero, configuration: config)
        webView.isOpaque = false
        webView.backgroundColor = UIColor(red: 0.02, green: 0.027, blue: 0.059, alpha: 1)
        webView.scrollView.isScrollEnabled = false
        webView.scrollView.bounces = false
        webView.scrollView.contentInsetAdjustmentBehavior = .never
        view = webView
    }

    override func viewDidLoad() {
        super.viewDidLoad()
        if let url = Bundle.main.url(forResource: "Weltraumspiel", withExtension: "html") {
            webView.loadFileURL(url, allowingReadAccessTo: url.deletingLastPathComponent())
        }
    }

    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        if message.name == "save", let json = message.body as? String {
            UserDefaults.standard.set(json, forKey: saveKey)
        }
    }
}

/// Verhindert, dass WebView und Controller sich gegenseitig festhalten.
private class WeakHandler: NSObject, WKScriptMessageHandler {
    weak var target: WKScriptMessageHandler?
    init(_ target: WKScriptMessageHandler) { self.target = target }
    func userContentController(_ c: WKUserContentController, didReceive m: WKScriptMessage) {
        target?.userContentController(c, didReceive: m)
    }
}
