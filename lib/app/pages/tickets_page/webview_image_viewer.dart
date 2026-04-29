import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/api_client.dart';

class WebViewImageViewer extends StatefulWidget {
  final String imageUrl;

  const WebViewImageViewer({super.key, required this.imageUrl});

  @override
  State<WebViewImageViewer> createState() => _WebViewImageViewerState();
}

class _WebViewImageViewerState extends State<WebViewImageViewer> {
  // Make nullable to prevent crash
  WebViewController? _controller;
  bool _isLoading = true;
  final TokenStorage _tokenStorage = TokenStorage();
  final ApiClient _apiClient = ApiClient();

  @override
  void initState() {
    super.initState();
    _initWebView();
  }

  Future<void> _initWebView() async {
    try {
      // 1. Prepare Cookie String
      final jwtToken = await _tokenStorage.getJwtToken();
      dynamic cookiesRaw = _apiClient.dio.options.headers['cookie'];
      String cookieValue = '';
      
      if (cookiesRaw is List) {
        cookieValue = cookiesRaw.join('; ');
      } else if (cookiesRaw != null) {
        cookieValue = cookiesRaw.toString();
      }
      
      if (cookieValue.isEmpty && jwtToken != null) {
        cookieValue = 'ci_session=$jwtToken';
      }

      // 2. Initialize Controller
      final controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageStarted: (String url) {},
            onPageFinished: (String url) {
              if (mounted) setState(() => _isLoading = false);
            },
            onWebResourceError: (WebResourceError error) {
              debugPrint("❌ WebView Error: ${error.description}");
            },
          ),
        );

      // 3. Inject Cookie (CRITICAL)
      if (cookieValue.isNotEmpty) {
        final cookieParts = cookieValue.split(';')[0].split('=');
        if (cookieParts.length >= 2) {
          debugPrint("🍪 Injecting Cookie for WebView...");
          await WebViewCookieManager().setCookie(
            WebViewCookie(
              name: cookieParts[0].trim(),
              value: cookieParts[1].trim(),
              domain: 'purtainet.com',
              path: '/',
            ),
          );
        }
      }

      // 4. Load Request
      // We load the URL directly so it acts exactly like a browser visit
      await controller.loadRequest(Uri.parse(widget.imageUrl));

      // 5. Update State
      if (mounted) {
        setState(() {
          _controller = controller;
        });
      }
    } catch (e) {
      debugPrint("❌ Error initializing WebView: $e");
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text("Image View", style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          // Only show WebView if controller is initialized
          if (_controller != null)
            Center(child: WebViewWidget(controller: _controller!)),
          if (_isLoading)
            const Center(child: CircularProgressIndicator(color: Colors.white)),
        ],
      ),
    );
  }
}
