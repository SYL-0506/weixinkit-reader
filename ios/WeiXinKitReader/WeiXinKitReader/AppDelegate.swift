import UIKit

@main
class AppDelegate: UIResponder, UIApplicationDelegate {

    var window: UIWindow?

    func application(_ application: UIApplication,
                     didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?) -> Bool {
        let window = UIWindow(frame: UIScreen.main.bounds)
        window.rootViewController = ReaderViewController()
        window.makeKeyAndVisible()
        self.window = window

        // 从微信分享/打开方式启动时，文件可能已在 launchOptions 中
        if let url = launchOptions?[.url] as? URL {
            (window.rootViewController as? ReaderViewController)?.openIncomingFile(url: url)
        }
        return true
    }

    // iOS 12 及以下的 file URL 入口（本文档类型分享会走这里）
    func application(_ app: UIApplication, open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        (window?.rootViewController as? ReaderViewController)?.openIncomingFile(url: url)
        return true
    }

    // 多场景：从「用其他应用打开」传入文件
    func application(_ application: UIApplication,
                     configurationForConnecting connectingSceneSession: UISceneSession,
                     options: UIScene.ConnectionOptions) -> UISceneConfiguration {
        if let context = options.urlContexts.first {
            (window?.rootViewController as? ReaderViewController)?.openIncomingFile(url: context.url)
        }
        return UISceneConfiguration(name: "Default Configuration", sessionRole: connectingSceneSession.role)
    }

    func application(_ application: UIApplication,
                     didDiscardSceneSessions sceneSessions: Set<UISceneSession>) {}
}
