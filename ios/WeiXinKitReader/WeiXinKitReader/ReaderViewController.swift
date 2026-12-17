import UIKit
import WebKit
import UniformTypeIdentifiers

/**
 * 微阅文档 · iOS 主界面
 * WKWebView 承载内置渲染内核：HTML 保留 JS 动态效果与 MathML 公式；
 * PDF / Excel 交给页面内的 pdf.js / SheetJS 渲染。文件全程本地处理，不联网、不登录。
 *
 * 兼容说明（iOS 26+）：
 * - 不再使用 allowUniversalAccessFromFileURLs / allowFileAccessFromFileURLs 私有 KVC。
 *   新版本 WebKit 已移除这些内部键，setValue(forKey:) 会抛 NSUnknownKeyException 导致启动崩溃。
 *   本地资源读取统一由 loadFileURL(_:allowingReadAccessTo:) 授权，属公开 API。
 */
class ReaderViewController: UIViewController, WKScriptMessageHandler, UIDocumentPickerDelegate {

    private var webView: WKWebView!
    private var loaded = false
    private var pendingURL: URL?

    override func viewDidLoad() {
        super.viewDidLoad()
        view.backgroundColor = .systemBackground

        let config = WKWebViewConfiguration()
        config.allowsInlineMediaPlayback = true
        config.mediaTypesRequiringUserActionForPlayback = []
        let content = WKUserContentController()
        content.add(self, name: "appBridge")
        config.userContentController = content
        // 注意：这里刻意不设置任何私有 KVC 偏好，避免新 iOS 启动崩溃。

        webView = WKWebView(frame: view.bounds, configuration: config)
        webView.autoresizingMask = [.flexibleWidth, .flexibleHeight]
        webView.navigationDelegate = self
        view.addSubview(webView)

        loadMainPage()
    }

    private func loadMainPage() {
        // 资源可能在 www/ 子目录，也可能被 Xcode 拷到 bundle 根目录，两处都找
        var htmlURL: URL?
        if let p = Bundle.main.path(forResource: "index", ofType: "html", inDirectory: "www") {
            htmlURL = URL(fileURLWithPath: p)
        } else if let p = Bundle.main.path(forResource: "index", ofType: "html") {
            htmlURL = URL(fileURLWithPath: p)
        }
        if let url = htmlURL {
            webView.loadFileURL(url, allowingReadAccessTo: Bundle.main.bundleURL)
        } else {
            // 兜底：找不到内核页面也要显示可见提示，绝不留黑屏
            let fallback = """
            <!doctype html><html lang="zh-CN"><head><meta charset="utf-8">
            <meta name="viewport" content="width=device-width,initial-scale=1">
            <style>body{font-family:-apple-system,"PingFang SC",sans-serif;background:#eef2f6;color:#243244;
            margin:0;padding:32px;line-height:1.7}h1{font-size:20px}code{background:#dde5ee;padding:2px 6px;border-radius:4px}</style>
            </head><body><h1>微阅文档</h1><p>内置页面未能加载（资源缺失）。</p>
            <p>请重新安装本 App；若仍提示，请把这句话告诉开发者。</p></body></html>
            """
            webView.loadHTMLString(fallback, baseURL: nil)
        }
    }

    // MARK: - 接收微信「用其他应用打开」传入的文件
    func openIncomingFile(url: URL) {
        // 微信传入的是临时文件，需先做安全作用域访问并拷贝到沙盒
        let didStart = url.startAccessingSecurityScopedResource()
        defer { if didStart { url.stopAccessingSecurityScopedResource() } }

        let name = url.lastPathComponent
        let ext = (name as NSString).pathExtension.lowercased()
        let temp = FileManager.default.temporaryDirectory
            .appendingPathComponent("incoming_\(UUID().uuidString).\(ext)")
        do {
            try FileManager.default.copyItem(at: url, to: temp)
            deliverToWebView(fileURL: temp, name: name)
        } catch {
            print("copy failed: \(error)")
        }
    }

    private func deliverToWebView(fileURL: URL, name: String) {
        guard let data = try? Data(contentsOf: fileURL) else { return }
        let b64 = data.base64EncodedString()
        let mime = mimeType(for: name)
        let js = "window.openFromNative(\(jsString(name)),\(jsString(b64)),\(jsString(mime)))"
        if loaded {
            webView.evaluateJavaScript(js, completionHandler: nil)
        } else {
            pendingURL = fileURL
            // 页面加载完成后由 didFinish 再送
        }
        _ = js
    }

    private func mimeType(for name: String) -> String {
        let e = (name as NSString).pathExtension.lowercased()
        switch e {
        case "html", "htm": return "text/html"
        case "pdf": return "application/pdf"
        case "docx": return "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        case "doc": return "application/msword"
        case "xlsx": return "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        case "xls": return "application/vnd.ms-excel"
        case "txt": return "text/plain"
        default: return "application/octet-stream"
        }
    }

    private func jsString(_ s: String) -> String {
        let escaped = s.replacingOccurrences(of: "\\", with: "\\\\")
            .replacingOccurrences(of: "\"", with: "\\\"")
            .replacingOccurrences(of: "\n", with: "\\n")
        return "\"\(escaped)\""
    }

    // MARK: - App 内「选择文件」按钮
    @objc func pickFile() {
        var types: [UTType] = [UTType.html, UTType.pdf, UTType.spreadsheet, UTType.plainText]
        if let doc = UTType(filenameExtension: "docx") { types.append(doc) }
        if let docOld = UTType(filenameExtension: "doc") { types.append(docOld) }
        let picker = UIDocumentPickerViewController(forOpeningContentTypes: types, asCopy: true)
        picker.delegate = self
        picker.allowsMultipleSelection = false
        present(picker, animated: true)
    }

    func documentPicker(_ controller: UIDocumentPickerViewController,
                        didPickDocumentsAt urls: [URL]) {
        guard let url = urls.first else { return }
        openIncomingFile(url: url)
    }

    // MARK: - WKScriptMessageHandler（页面调用 appBridge）
    func userContentController(_ userContentController: WKUserContentController,
                               didReceive message: WKScriptMessage) {
        if message.name == "appBridge", message.body as? String == "pickFile" {
            DispatchQueue.main.async { self.pickFile() }
        }
    }

    deinit {
        webView.configuration.userContentController.removeScriptMessageHandler(forName: "appBridge")
    }
}

extension ReaderViewController: WKNavigationDelegate {
    func webView(_ webView: WKWebView, didFinish navigation: WKNavigation!) {
        loaded = true
        // 页面加载完后再注入之前暂存的文件
        if let f = pendingURL {
            pendingURL = nil
            openIncomingFile(url: f)
        }
    }

    func webView(_ webView: WKWebView, didFail navigation: WKNavigation!, withError error: Error) {
        print("webview fail: \(error)")
    }

    func webViewWebContentProcessDidTerminate(_ webView: WKWebView) {
        // 渲染进程被系统回收时重新加载，避免停留在黑屏
        webView.reload()
    }
}
