package com.weixinkit.reader

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.OpenableColumns
import android.util.Base64
import android.webkit.JavascriptInterface
import android.webkit.WebSettings
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.activity.result.contract.ActivityResultContracts
import androidx.appcompat.app.AppCompatActivity
import java.io.File
import java.io.FileOutputStream

/**
 * 微阅文档 · 主界面
 * 职责：
 *  1) 接收微信「用其他应用打开」/系统分享进来的文件（ACTION_SEND / ACTION_VIEW）
 *  2) 把文件读成字节，交给内置 WebView 渲染（HTML 保留 JS 动态效果与 MathML 公式）
 *  3) 缓存原文件，供「系统打开」转交 WPS 等获得原样排版
 * 全程本地处理，不联网、不登录。
 */
class MainActivity : AppCompatActivity() {

    private lateinit var web: WebView
    private var pendingFile: Uri? = null
    private var cachedFile: File? = null
    private var cachedMime: String = "*/*"

    private val pickLauncher = registerForActivityResult(
        ActivityResultContracts.GetContent()
    ) { uri -> if (uri != null) deliverFile(uri) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        web = WebView(this)
        setContentView(web)

        val s: WebSettings = web.settings
        s.javaScriptEnabled = true
        s.domStorageEnabled = true
        s.allowFileAccess = true
        s.allowContentAccess = true
        s.setSupportZoom(false)
        s.mediaPlaybackRequiresUserGesture = false
        // 让本地 HTML 里的 iframe 也能执行 JS（数学讲义靠 iframe 承载）
        s.javaScriptCanOpenWindowsAutomatically = true
        s.mixedContentMode = WebSettings.MIXED_CONTENT_ALWAYS_ALLOW

        web.webViewClient = object : WebViewClient() {
            override fun onPageFinished(view: WebView?, url: String?) {
                pendingFile?.let { deliverFile(it); pendingFile = null }
            }
        }
        web.addJavascriptInterface(JsBridge(this), "Android")
        web.loadUrl("file:///android_asset/index.html")

        handleIntent(intent)
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        setIntent(intent)
        handleIntent(intent)
    }

    /** 从微信分享 / 系统打开的 Intent 中取出文件 Uri */
    private fun handleIntent(i: Intent?) {
        if (i == null) return
        val uri: Uri? = when (i.action) {
            Intent.ACTION_SEND -> if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU)
                i.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            else
                @Suppress("DEPRECATION") i.getParcelableExtra(Intent.EXTRA_STREAM)
            Intent.ACTION_VIEW -> i.data
            else -> null
        }
        if (uri != null) {
            // WebView 还没加载完就先记着，onPageFinished 后再送进去
            if (web.url == null || !web.url!!.contains("index.html")) pendingFile = uri
            else deliverFile(uri)
        }
    }

    private fun getFileName(u: Uri): String {
        var name: String? = null
        contentResolver.query(u, null, null, null, null)?.use { c ->
            val idx = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
            if (idx >= 0 && c.moveToFirst()) name = c.getString(idx)
        }
        return name ?: ("file_" + System.currentTimeMillis())
    }

    /** 读文件 → base64 → 调用页面 openFromNative，交由 JS 按类型渲染 */
    private fun deliverFile(uri: Uri) {
        try {
            val name = getFileName(uri)
            val bytes = contentResolver.openInputStream(uri)?.use { it.readBytes() }
            if (bytes == null) { toast("读取失败"); return }
            val b64 = Base64.encodeToString(bytes, Base64.NO_WRAP)
            var mime = contentResolver.getType(uri) ?: ""
            // 微信有时给 octet-stream，按扩展名补全 MIME
            if (mime.isEmpty() || mime == "application/octet-stream") mime = guessMime(name)
            cachedMime = mime

            // 缓存原文件，供「系统打开」用 Intent 交给 WPS/Office
            try {
                val f = File(cacheDir, name)
                FileOutputStream(f).use { it.write(bytes) }
                cachedFile = f
            } catch (e: Exception) {
                cachedFile = null
            }

            val js = "javascript:window.openFromNative(${jsStr(name)},${jsStr(b64)},${jsStr(mime)})"
            web.evaluateJavascript(js, null)
            toast("已打开：$name")
        } catch (e: Exception) {
            toast("打开失败：${e.message}")
        }
    }

    private fun guessMime(name: String): String = when {
        name.endsWith(".html", true) || name.endsWith(".htm", true) -> "text/html"
        name.endsWith(".pdf", true) -> "application/pdf"
        name.endsWith(".docx", true) -> "application/vnd.openxmlformats-officedocument.wordprocessingml.document"
        name.endsWith(".doc", true) -> "application/msword"
        name.endsWith(".xlsx", true) -> "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet"
        name.endsWith(".xls", true) -> "application/vnd.ms-excel"
        name.endsWith(".txt", true) -> "text/plain"
        else -> "application/octet-stream"
    }

    private fun jsStr(s: String): String =
        "\"" + s.replace("\\", "\\\\").replace("\"", "\\\"")
            .replace("\n", "\\n").replace("\r", "") + "\""

    private fun toast(msg: String) {
        Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
    }

    inner class JsBridge(private val ctx: Context) {
        @JavascriptInterface
        fun pickFile() {
            runOnUiThread { pickLauncher.launch("*/*") }
        }

        @JavascriptInterface
        fun openWithSystem() {
            runOnUiThread {
                val f = cachedFile
                if (f == null || !f.exists()) {
                    toast("未找到原文件，请重新打开")
                    return@runOnUiThread
                }
                try {
                    val uri = androidx.core.content.FileProvider.getUriForFile(
                        ctx, ctx.packageName + ".fileprovider", f)
                    val intent = Intent(Intent.ACTION_VIEW).apply {
                        setDataAndType(uri, cachedMime)
                        addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                    }
                    val chooser = Intent.createChooser(intent, "用其他应用打开（选 WPS / Office 可原样显示）")
                    ctx.startActivity(chooser)
                } catch (e: Exception) {
                    toast("系统打开失败：${e.message}")
                }
            }
        }

        @JavascriptInterface
        fun version(): String = "1.0"
    }
}
