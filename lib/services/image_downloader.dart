import 'dart:io';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:purta_i_net/services/api_client.dart';

class ImageDownloader {
  final ApiClient _apiClient = ApiClient();

  Future<Uint8List?> downloadImage(String url) async {
    HttpClient? client;
    try {
      debugPrint("📥 Starting image download for: $url");

      // Get all cookies from the cookie jar
      final uri = Uri.parse(url);
      final cookies = await _apiClient.getCookies(uri);

      // Build cookie string from actual cookies
      String cookieHeader =
          cookies.map((c) => '${c.name}=${c.value}').join('; ');

      debugPrint("🍪 Cookies to send: $cookieHeader");

      // Use native HttpClient with browser-like configuration
      client = HttpClient();

      // Configure client to behave like a browser
      client.connectionTimeout = const Duration(seconds: 30);
      client.idleTimeout = const Duration(seconds: 30);
      client.userAgent =
          'Mozilla/5.0 (Linux; Android 10; K) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36';

      debugPrint("🌐 Opening connection to: ${uri.host}${uri.path}");

      final request = await client.getUrl(uri);

      // Set browser-like headers - DISABLE compression to avoid server issues
      request.headers.set('Accept',
          'image/avif,image/webp,image/apng,image/svg+xml,image/*,*/*;q=0.8');
      request.headers.set('Accept-Language', 'en-US,en;q=0.9');
      request.headers.set('Cache-Control', 'no-cache');
      request.headers.set('Referer', 'https://purtainet.com/tasks');
      request.headers.set('Sec-Fetch-Dest', 'image');
      request.headers.set('Sec-Fetch-Mode', 'no-cors');
      request.headers.set('Sec-Fetch-Site', 'same-origin');
      // Don't set Accept-Encoding or Connection - let HttpClient handle it

      // Add cookies
      if (cookieHeader.isNotEmpty) {
        request.headers.set('Cookie', cookieHeader);
      }

      debugPrint("📤 Sending request with headers:");
      request.headers.forEach((name, values) {
        debugPrint("   $name: ${values.join(', ')}");
      });

      final response = await request.close();

      debugPrint("📥 Response Status: ${response.statusCode}");
      debugPrint("📥 Response Headers:");
      response.headers.forEach((name, values) {
        debugPrint("   $name: ${values.join(', ')}");
      });

      if (response.statusCode == 200) {
        // Read response as bytes
        final List<int> bytes = [];
        await for (var chunk in response) {
          bytes.addAll(chunk);
          debugPrint(
              "📦 Received chunk: ${chunk.length} bytes (total: ${bytes.length})");
        }

        final imageBytes = Uint8List.fromList(bytes);
        debugPrint(
            "✅ Image downloaded successfully! Total size: ${imageBytes.length} bytes");
        return imageBytes;
      } else {
        debugPrint("❌ HTTP ${response.statusCode}: ${response.reasonPhrase}");
        // Read error response
        final errorBody =
            await response.transform(const SystemEncoding().decoder).join();
        debugPrint("❌ Error body: $errorBody");
        return null;
      }
    } catch (e, stackTrace) {
      debugPrint("❌ Image Download Failed: $e");
      debugPrint("❌ Stack trace: $stackTrace");
      return null;
    } finally {
      client?.close(force: false);
    }
  }
}
