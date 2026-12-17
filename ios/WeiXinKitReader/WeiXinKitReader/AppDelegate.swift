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

        // Info.plist 未声明 Scene Manifest，App 走旧式 window 生命周期。
        // 从微信分享/「用其他应用打开」启动时，文件可能已在 launchOptions 中。
        if let url = launchOptions?[.url] as? URL {
            (window.rootViewController as? ReaderViewController)?.openIncomingFile(url: url)
        }
        return true
    }

    // 文档类型 / file URL 入口（legacy 生命周期下，微信「用其他应用打开」走这里）
    func application(_ app: UIApplication, open url: URL,
                     options: [UIApplication.OpenURLOptionsKey: Any] = [:]) -> Bool {
        (window?.rootViewController as? ReaderViewController)?.openIncomingFile(url: url)
        return true
    }
}
