package com.mnsp.purtainetapp

import android.annotation.SuppressLint
import android.app.Activity
import android.app.DownloadManager
import android.content.Context
import android.graphics.Bitmap
import android.net.Uri
import android.os.Bundle
import android.os.Environment
import android.view.View
import android.webkit.CookieManager
import android.webkit.WebView
import android.webkit.WebViewClient
import android.widget.Toast
import androidx.swiperefreshlayout.widget.SwipeRefreshLayout
import android.os.Handler
import android.os.Looper

class NativeWebViewActivity : Activity() {
    private lateinit var webView: WebView
    private lateinit var swipeRefreshLayout: SwipeRefreshLayout
    private lateinit var closeButton: android.widget.ImageButton
    private lateinit var downloadButton: android.widget.ImageButton
    private var imageUrl: String = ""
    private var cookiesString: String = ""
    private var isManualRefresh: Boolean = false
    private val refreshTimeoutHandler = Handler(Looper.getMainLooper())
    private var refreshTimeoutRunnable: Runnable? = null

    @SuppressLint("SetJavaScriptEnabled")
    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        
        // Get parameters from intent
        imageUrl = intent.getStringExtra("url") ?: ""
        cookiesString = intent.getStringExtra("cookies") ?: ""
        val pageTitle = intent.getStringExtra("title") ?: "Image Viewer"

        if (imageUrl.isEmpty()) {
            Toast.makeText(this, "Invalid URL", Toast.LENGTH_SHORT).show()
            finish()
            return
        }

        // Set title
        title = pageTitle

        // Create layout programmatically
        val layout = android.widget.RelativeLayout(this)
        layout.setBackgroundColor(android.graphics.Color.BLACK)

        // Create SwipeRefreshLayout
        swipeRefreshLayout = SwipeRefreshLayout(this).apply {
            layoutParams = android.widget.RelativeLayout.LayoutParams(
                android.widget.RelativeLayout.LayoutParams.MATCH_PARENT,
                android.widget.RelativeLayout.LayoutParams.MATCH_PARENT
            )
            // Set colors for the refresh indicator
            setColorSchemeColors(
                android.graphics.Color.parseColor("#2196F3"), // Blue
                android.graphics.Color.parseColor("#4CAF50"), // Green
                android.graphics.Color.parseColor("#FFC107")  // Amber
            )
            setProgressBackgroundColorSchemeColor(android.graphics.Color.WHITE)
            
            // Set refresh listener
            setOnRefreshListener {
                reloadImage()
            }
        }

        // Create WebView
        webView = WebView(this).apply {
            layoutParams = android.view.ViewGroup.LayoutParams(
                android.view.ViewGroup.LayoutParams.MATCH_PARENT,
                android.view.ViewGroup.LayoutParams.MATCH_PARENT
            )
            setBackgroundColor(android.graphics.Color.BLACK)
        }
        
        // Add WebView to SwipeRefreshLayout
        swipeRefreshLayout.addView(webView)

        // Create download button in top right corner (left of close button)
        downloadButton = android.widget.ImageButton(this).apply {
            id = View.generateViewId()
            layoutParams = android.widget.RelativeLayout.LayoutParams(
                60, // width
                60  // height
            ).apply {
                addRule(android.widget.RelativeLayout.ALIGN_PARENT_TOP)
                addRule(android.widget.RelativeLayout.ALIGN_PARENT_END)
                setMargins(0, 40, 90, 0) // Position left of close button
            }
            
            setBackgroundColor(android.graphics.Color.TRANSPARENT)
            setPadding(0, 0, 0, 0)
            scaleType = android.widget.ImageView.ScaleType.CENTER
            
            // Create download icon
            val bitmap = android.graphics.Bitmap.createBitmap(60, 60, android.graphics.Bitmap.Config.ARGB_8888)
            val canvas = android.graphics.Canvas(bitmap)
            
            // Draw circle background
            val circlePaint = android.graphics.Paint().apply {
                color = android.graphics.Color.parseColor("#80000000")
                isAntiAlias = true
            }
            canvas.drawCircle(30f, 30f, 25f, circlePaint)
            
            // Draw download icon (arrow down to tray)
            val iconPaint = android.graphics.Paint().apply {
                color = android.graphics.Color.WHITE
                strokeWidth = 2.5f
                style = android.graphics.Paint.Style.STROKE
                strokeCap = android.graphics.Paint.Cap.ROUND
                strokeJoin = android.graphics.Paint.Join.ROUND
                isAntiAlias = true
            }
            
            // Draw arrow shaft (vertical line)
            canvas.drawLine(30f, 18f, 30f, 32f, iconPaint)
            
            // Draw arrow head (V shape)
            val arrowPath = android.graphics.Path().apply {
                moveTo(25f, 27f)  // Left point
                lineTo(30f, 32f)  // Bottom point
                lineTo(35f, 27f)  // Right point
            }
            canvas.drawPath(arrowPath, iconPaint)
            
            // Draw tray/box at bottom
            val trayPath = android.graphics.Path().apply {
                moveTo(22f, 36f)  // Left top
                lineTo(22f, 42f)  // Left bottom
                lineTo(38f, 42f)  // Right bottom
                lineTo(38f, 36f)  // Right top
            }
            canvas.drawPath(trayPath, iconPaint)
            
            // Draw tray top line
            canvas.drawLine(20f, 36f, 40f, 36f, iconPaint)
            
            setImageBitmap(bitmap)
            
            setOnClickListener {
                downloadImage()
            }
        }

        // Create close button (X) in top right corner - smaller size
        closeButton = android.widget.ImageButton(this).apply {
            layoutParams = android.widget.RelativeLayout.LayoutParams(
                60, // width - even smaller
                60  // height - even smaller
            ).apply {
                addRule(android.widget.RelativeLayout.ALIGN_PARENT_TOP)
                addRule(android.widget.RelativeLayout.ALIGN_PARENT_END)
                setMargins(0, 40, 20, 0)
            }
            
            setBackgroundColor(android.graphics.Color.TRANSPARENT)
            setPadding(0, 0, 0, 0)
            scaleType = android.widget.ImageView.ScaleType.CENTER
            
            // Use text "✕" as close icon
            val textPaint = android.graphics.Paint().apply {
                color = android.graphics.Color.WHITE
                textSize = 28f // smaller text
                textAlign = android.graphics.Paint.Align.CENTER
                isAntiAlias = true
                isFakeBoldText = true
            }
            
            // Create bitmap with X
            val bitmap = android.graphics.Bitmap.createBitmap(60, 60, android.graphics.Bitmap.Config.ARGB_8888)
            val canvas = android.graphics.Canvas(bitmap)
            
            // Draw circle background
            val circlePaint = android.graphics.Paint().apply {
                color = android.graphics.Color.parseColor("#80000000")
                isAntiAlias = true
            }
            canvas.drawCircle(30f, 30f, 25f, circlePaint)
            
            // Draw X
            canvas.drawText("✕", 30f, 40f, textPaint)
            
            setImageBitmap(bitmap)
            
            setOnClickListener {
                finish() // Close the activity
            }
        }

        layout.addView(swipeRefreshLayout)
        layout.addView(downloadButton)
        layout.addView(closeButton)
        setContentView(layout)

        // Configure WebView settings
        webView.settings.apply {
            javaScriptEnabled = true
            domStorageEnabled = true
            loadWithOverviewMode = true
            useWideViewPort = true
            builtInZoomControls = true
            displayZoomControls = false
            setSupportZoom(true)
            
            // Enable caching for better performance
            cacheMode = android.webkit.WebSettings.LOAD_DEFAULT
            databaseEnabled = true
            
            // Enable mixed content (HTTP images on HTTPS pages)
            mixedContentMode = android.webkit.WebSettings.MIXED_CONTENT_ALWAYS_ALLOW
            
            // Set user agent to mimic real Chrome browser
            userAgentString = "Mozilla/5.0 (Linux; Android 13; SM-G991B) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.6099.144 Mobile Safari/537.36"
            
            // Additional settings for better compatibility
            allowFileAccess = true
            allowContentAccess = true
            loadsImagesAutomatically = true
            blockNetworkImage = false
            blockNetworkLoads = false
        }

        // Set cookies if provided
        if (cookiesString.isNotEmpty()) {
            val cookieManager = CookieManager.getInstance()
            cookieManager.setAcceptCookie(true)
            cookieManager.setAcceptThirdPartyCookies(webView, true)
            
            // Parse and set cookies
            val domain = extractDomain(imageUrl)
            cookiesString.split(";").forEach { cookie ->
                val trimmedCookie = cookie.trim()
                if (trimmedCookie.isNotEmpty()) {
                    cookieManager.setCookie(domain, trimmedCookie)
                }
            }
            cookieManager.flush()
        }

        // Set WebViewClient to handle page loading
        webView.webViewClient = object : WebViewClient() {
            override fun onPageStarted(view: WebView?, url: String?, favicon: Bitmap?) {
                super.onPageStarted(view, url, favicon)
                // Only show refresh indicator if it's a manual refresh
                // Don't show on initial load
                if (isManualRefresh) {
                    swipeRefreshLayout.isRefreshing = true
                }
            }

            override fun onPageFinished(view: WebView?, url: String?) {
                super.onPageFinished(view, url)
                // Cancel timeout since page loaded successfully
                refreshTimeoutRunnable?.let { refreshTimeoutHandler.removeCallbacks(it) }
                // Hide refresh indicator when page finishes loading
                swipeRefreshLayout.isRefreshing = false
                isManualRefresh = false // Reset flag
            }

            override fun onReceivedError(
                view: WebView?,
                errorCode: Int,
                description: String?,
                failingUrl: String?
            ) {
                super.onReceivedError(view, errorCode, description, failingUrl)
                // Cancel timeout since we got an error
                refreshTimeoutRunnable?.let { refreshTimeoutHandler.removeCallbacks(it) }
                swipeRefreshLayout.isRefreshing = false
                isManualRefresh = false // Reset flag
                Toast.makeText(
                    this@NativeWebViewActivity,
                    "Error: $description",
                    Toast.LENGTH_SHORT
                ).show()
            }

            // SECURE IMPLEMENTATION: Explicitly handle SSL errors by canceling the request.
            // This satisfies Google Play's "Unsafe Implementation of WebView SSL Error Handler" policy.
            override fun onReceivedSslError(
                view: WebView?,
                handler: android.webkit.SslErrorHandler?,
                error: android.net.http.SslError?
            ) {
                // DON'T call handler?.proceed() - this is what causes the policy violation.
                // Instead, call cancel() to stop the insecure connection.
                handler?.cancel()
                
                swipeRefreshLayout.isRefreshing = false
                isManualRefresh = false
                
                Toast.makeText(
                    this@NativeWebViewActivity,
                    "Security Error: The connection is not secure. Please check your internet or try again later.",
                    Toast.LENGTH_LONG
                ).show()
            }
        }

        // Load image in HTML
        val htmlContent = """
            <!DOCTYPE html>
            <html>
            <head>
                <meta name="viewport" content="width=device-width, initial-scale=1.0, maximum-scale=5.0, user-scalable=yes">
                <style>
                    * { 
                        margin: 0; 
                        padding: 0; 
                        box-sizing: border-box; 
                    }
                    body {
                        background: #000;
                        display: flex;
                        justify-content: center;
                        align-items: center;
                        min-height: 100vh;
                        overflow: auto;
                    }
                    img {
                        max-width: 100%;
                        height: auto;
                        display: block;
                        touch-action: pinch-zoom;
                    }
                    .container {
                        width: 100%;
                        padding: 10px;
                    }
                </style>
            </head>
            <body>
                <div class="container">
                    <img src="$imageUrl" alt="Image" />
                </div>
            </body>
            </html>
        """.trimIndent()

        // Load HTML with base URL to maintain cookies
        webView.loadDataWithBaseURL(
            extractDomain(imageUrl),
            htmlContent,
            "text/html",
            "UTF-8",
            null
        )
    }

    private fun downloadImage() {
        try {
            // Extract filename from URL
            val fileName = imageUrl.substringAfterLast("/")
            
            // Show starting message
            Toast.makeText(this, "Starting download...", Toast.LENGTH_SHORT).show()
            
            // Create download request
            val request = DownloadManager.Request(Uri.parse(imageUrl)).apply {
                setTitle(fileName)
                setDescription("Downloading image from Purtainet")
                setNotificationVisibility(DownloadManager.Request.VISIBILITY_VISIBLE_NOTIFY_COMPLETED)
                setDestinationInExternalPublicDir(Environment.DIRECTORY_DOWNLOADS, fileName)
                
                // Add cookies for authentication
                if (cookiesString.isNotEmpty()) {
                    addRequestHeader("Cookie", cookiesString)
                }
                
                // Add user agent to mimic browser
                addRequestHeader("User-Agent", "Mozilla/5.0 (Linux; Android 13) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/120.0.6099.144 Mobile Safari/537.36")
                
                // Allow download over mobile network
                setAllowedNetworkTypes(DownloadManager.Request.NETWORK_WIFI or DownloadManager.Request.NETWORK_MOBILE)
                setAllowedOverMetered(true)
                setAllowedOverRoaming(true)
            }
            
            // Get download service and enqueue
            val downloadManager = getSystemService(Context.DOWNLOAD_SERVICE) as DownloadManager
            val downloadId = downloadManager.enqueue(request)
            
            // Show success message
            Toast.makeText(
                this,
                "Download started! Check notification.",
                Toast.LENGTH_LONG
            ).show()
            
        } catch (e: Exception) {
            Toast.makeText(
                this,
                "Download failed: ${e.message}",
                Toast.LENGTH_LONG
            ).show()
        }
    }

    private fun reloadImage() {
        try {
            // Cancel any existing timeout
            refreshTimeoutRunnable?.let { refreshTimeoutHandler.removeCallbacks(it) }
            
            // Set flag to indicate this is a manual refresh
            isManualRefresh = true
            
            // DON'T clear cache - keep progressive loading like View button
            // This allows the image to load progressively (small → full)
            // webView.clearCache(true) // REMOVED
            
            // Reload the page (keeps cache for progressive loading)
            webView.reload()
            
            // Show toast
            Toast.makeText(this, "Refreshing image...", Toast.LENGTH_SHORT).show()
            
            // Set timeout to stop refresh indicator after 2 seconds
            // Short timeout because image loads progressively (doesn't fully finish)
            refreshTimeoutRunnable = Runnable {
                swipeRefreshLayout.isRefreshing = false
                isManualRefresh = false
            }
            refreshTimeoutHandler.postDelayed(refreshTimeoutRunnable!!, 2000) // 2 seconds
            
        } catch (e: Exception) {
            swipeRefreshLayout.isRefreshing = false
            isManualRefresh = false
            Toast.makeText(this, "Refresh failed: ${e.message}", Toast.LENGTH_SHORT).show()
        }
    }

    override fun onBackPressed() {
        if (webView.canGoBack()) {
            webView.goBack()
        } else {
            super.onBackPressed()
        }
    }

    override fun onDestroy() {
        // Clean up timeout handler
        refreshTimeoutRunnable?.let { refreshTimeoutHandler.removeCallbacks(it) }
        webView.destroy()
        super.onDestroy()
    }

    private fun extractDomain(url: String): String {
        return try {
            val uri = android.net.Uri.parse(url)
            uri.host ?: url
        } catch (e: Exception) {
            url
        }
    }
}
