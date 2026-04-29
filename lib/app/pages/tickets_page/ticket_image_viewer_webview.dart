import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/api_client.dart';

/// WebView-based image viewer - uses real browser engine
/// This bypasses all HTTP client restrictions
class TicketImageViewerWebView extends StatefulWidget {
  final String imageUrl;

  const TicketImageViewerWebView({
    super.key,
    required this.imageUrl,
  });

  @override
  State<TicketImageViewerWebView> createState() => _TicketImageViewerWebViewState();
}

class _TicketImageViewerWebViewState extends State<TicketImageViewerWebView> {
  late final WebViewController _controller;
  final TokenStorage _tokenStorage = TokenStorage();
  final ApiClient _apiClient = ApiClient();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _initializeWebView();
  }

  Future<void> _initializeWebView() async {
    try {
      final jwtToken = await _tokenStorage.getJwtToken();
      
      // Get cookies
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

      debugPrint("🌐 WebView: Loading image with cookie");
      
      // Configure WebView
      _controller = WebViewController()
        ..setJavaScriptMode(JavaScriptMode.unrestricted)
        ..setBackgroundColor(Colors.black)
        ..setNavigationDelegate(
          NavigationDelegate(
            onPageFinished: (String url) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                });
              }
            },
          ),
        );

      // Inject cookie
      if (cookieValue.isNotEmpty) {
        final cookieParts = cookieValue.split(';')[0].split('=');
        if (cookieParts.length >= 2) {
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

      // Load HTML that displays the image
      final htmlContent = '''
        <!DOCTYPE html>
        <html>
        <head>
          <meta name="viewport" content="width=device-width, initial-scale=1.0">
          <style>
            * { margin: 0; padding: 0; box-sizing: border-box; }
            body {
              background: #000;
              display: flex;
              justify-content: center;
              align-items: center;
              min-height: 100vh;
              overflow: hidden;
            }
            img {
              max-width: 100%;
              max-height: 100vh;
              object-fit: contain;
              touch-action: pinch-zoom;
            }
          </style>
        </head>
        <body>
          <img src="${widget.imageUrl}" alt="Image" />
        </body>
        </html>
      ''';

      await _controller.loadHtmlString(htmlContent, baseUrl: 'https://purtainet.com/');
      
    } catch (e) {
      debugPrint("❌ Error initializing WebView: $e");
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        iconTheme: const IconThemeData(color: Colors.white),
        title: const Text('Image View', style: TextStyle(color: Colors.white)),
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _controller),
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: Colors.white),
            ),
        ],
      ),
    );
  }
}
