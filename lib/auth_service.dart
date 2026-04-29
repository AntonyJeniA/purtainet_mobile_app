import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/api_client.dart';
import 'package:purta_i_net/constant.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

// ============================================================================
// AUTH SERVICE - READY FOR REAL API INTEGRATION
// ============================================================================
class NewAuthService {
  static final NewAuthService _instance = NewAuthService._internal();
  final ApiClient _apiClient = ApiClient();

  factory NewAuthService() => _instance;

  NewAuthService._internal();

  void setContext(BuildContext context) {
    debugPrint('NewAuthService: setContext called');
  }

  // ============================================================================
  // REAL LOGIN API INTEGRATION - Cookie-Based Authentication
  // Based on web Purtainet login flow
  //
  // TEMPORARY: Set this to true to use mock login for development
  // ============================================================================
  final bool useMockLogin = false; // Set to false for real API on mobile

  Future<Map<String, dynamic>> login(
      String loginString, String password) async {
    // Use mock login if enabled
    if (useMockLogin) {
      return mockLogin(loginString, password);
    }
    try {
      debugPrint("========== LOGIN API CALL ==========");
      debugPrint("Login String: $loginString");
      debugPrint("Password Length: ${password.length} chars");
      debugPrint("API URL: ${baseUrlWeb}login");

      // Clear any existing cookies/tokens before login
      await TokenStorage().deleteTokens();
      await _apiClient.clearCookies();
      debugPrint("🧹 Cleared existing cookies and tokens");

      // Step 1: Get the login page to retrieve the CSRF token (loginToken)
      final getResponse = await _apiClient.dio.get('${baseUrlWeb}login');
      debugPrint("GET Response Status: ${getResponse.statusCode}");

      // Extract loginToken from the HTML response
      String? loginToken;
      if (getResponse.data is String) {
        final htmlContent = getResponse.data as String;

        // Try multiple patterns to find the login token
        final patterns = [
          RegExp(r'name="loginToken"\s+value="([^"]+)"', caseSensitive: false),
          RegExp(r"name='loginToken'\s+value='([^']+)'", caseSensitive: false),
          RegExp(r'value="([^"]+)"\s+name="loginToken"', caseSensitive: false),
          RegExp(r'<input[^>]*name="loginToken"[^>]*value="([^"]+)"[^>]*>',
              caseSensitive: false),
          RegExp(r'loginToken"\s+value="([a-zA-Z0-9]+)"', caseSensitive: false),
        ];

        for (final pattern in patterns) {
          final match = pattern.firstMatch(htmlContent);
          if (match != null) {
            loginToken = match.group(1);
            debugPrint("✅ Found loginToken: $loginToken");
            break;
          }
        }

        if (loginToken == null) {
          debugPrint("❌ Could not find loginToken in HTML");
          // Print a snippet around where it should be
          final searchIndex = htmlContent.toLowerCase().indexOf('logintoken');
          if (searchIndex != -1) {
            final start = searchIndex > 50 ? searchIndex - 50 : 0;
            final end = searchIndex + 150 < htmlContent.length
                ? searchIndex + 150
                : htmlContent.length;
            debugPrint("Found 'logintoken' at position $searchIndex:");
            debugPrint(htmlContent.substring(start, end));
          } else {
            debugPrint("'logintoken' string not found in HTML at all");
            debugPrint("HTML length: ${htmlContent.length} characters");
          }
        }
      }

      if (loginToken == null) {
        return {
          'status': 'error',
          'message': 'Could not get login token from server',
        };
      }

      // Step 2: Submit login form with the token
      // IMPORTANT: The form data must match EXACTLY what the browser sends
      final trimmedLoginString = loginString.trim();
      final trimmedPassword = password.trim();

      debugPrint("📤 Preparing to submit login form...");
      debugPrint("  loginToken: $loginToken");
      debugPrint(
          "  login_string: '$trimmedLoginString' (length: ${trimmedLoginString.length})");
      debugPrint("  login_pass: [${trimmedPassword.length} chars]");

      // Use URL-encoded form data (not multipart FormData)
      final formData = {
        'loginToken': loginToken,
        'login_string': trimmedLoginString,
        'login_pass': trimmedPassword,
        'submit': 'Login',
      };

      debugPrint("🚀 Submitting POST request to ${baseUrlWeb}login...");

      // IMPORTANT: Don't follow redirects automatically
      // We need to check the redirect location to determine success
      final response = await _apiClient.dio.post(
        '${baseUrlWeb}login',
        data: formData,
        options: Options(
          contentType: Headers.formUrlEncodedContentType,
          followRedirects: false,
          validateStatus: (status) => status! < 500,
          headers: {
            'Referer': '${baseUrlWeb}login',
            'Origin': baseUrlWeb.replaceAll(RegExp(r'/$'), ''),
          },
        ),
      );

      debugPrint("✅ POST request completed");
      debugPrint("📥 Response Status: ${response.statusCode}");
      debugPrint("📥 Response Headers: ${response.headers.map}");

      // Log response data snippet for debugging
      if (response.data != null) {
        final dataStr = response.data.toString();
        if (dataStr.length > 200) {
          debugPrint(
              "📥 Response Data (first 200 chars): ${dataStr.substring(0, 200)}...");
        } else {
          debugPrint("📥 Response Data: $dataStr");
        }
      }

      // Check if we got a redirect (302/303) - this means login SUCCESS!
      if (response.statusCode == 302 || response.statusCode == 303) {
        final redirectLocation = response.headers.value('location');
        debugPrint("🔄 Redirect to: $redirectLocation");

        // If redirected away from login page, it's a success
        if (redirectLocation != null && !redirectLocation.contains('/login')) {
          // Get cookies
          final cookies = await _apiClient.getCookies(Uri.parse(baseUrlWeb));
          debugPrint("🍪 Cookies after login: ${cookies.length}");

          if (cookies.isEmpty) {
            debugPrint("⚠️ Warning: No cookies received, but got redirect");
          }

          // Save login state
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('user_login_string', loginString);
          await prefs.setBool('is_logged_in', true);

          // Save cookies as token
          if (cookies.isNotEmpty) {
            // Find session cookie or use first cookie
            var sessionCookie = cookies.firstOrNull;
            for (final cookie in cookies) {
              if (cookie.name.contains('PHPSESSID') ||
                  cookie.name.contains('session') ||
                  cookie.name.contains('auth') ||
                  cookie.name.contains('ci_session')) {
                sessionCookie = cookie;
                break;
              }
            }

            sessionCookie ??= cookies.first;

            // Get numeric user ID from server using user API
            String numericUserId = loginString; // fallback to email
            try {
              debugPrint("🔍 Fetching user profile to get numeric user ID...");
              
              // NEW: Try the most direct way first - profiles_api/get_profile_pic
              try {
                final picResponse = await _apiClient.dio.post(
                  '${baseUrlWeb}profiles_api/get_profile_pic?format=json',
                  data: {},
                  options: Options(contentType: Headers.jsonContentType),
                );
                if (picResponse.statusCode == 200 && picResponse.data != null) {
                  final data = picResponse.data;
                  final content = data['content'] ?? data['Content'];
                  final userIdFromPic = content?['user_id']?.toString();
                  if (userIdFromPic != null && userIdFromPic.isNotEmpty && userIdFromPic != 'null') {
                    numericUserId = userIdFromPic;
                    debugPrint("✅ Found numeric user ID from get_profile_pic: $numericUserId");
                  }
                }
              } catch (e) {
                debugPrint("⚠️ get_profile_pic failed: $e");
              }
              
              // Fallback: Try to get user info from the user reports API
              if (numericUserId == loginString) {
                final profileResponse = await _apiClient.dio.post(
                  '${baseUrlWeb}user_reports_api/get_current_project_userslist?format=json',
                  data: {},
                  options: Options(
                    contentType: Headers.jsonContentType,
                  ),
                );
                
                if (profileResponse.statusCode == 200 && profileResponse.data != null) {
                  final responseData = profileResponse.data;
                  if (responseData is Map && responseData['success'] == true) {
                    final content = responseData['content'];
                    if (content is Map && content['ResultData'] is List) {
                      final users = content['ResultData'] as List;
                      final currentLoginLower = loginString.toLowerCase();
                      
                      // Find the current user by email/username (case-insensitive)
                      for (final user in users) {
                        if (user is Map) {
                          final userEmail = (user['email'] ?? '').toString().toLowerCase();
                          final userUsername = (user['username'] ?? '').toString().toLowerCase();
                          final userLoginString = (user['login_string'] ?? '').toString().toLowerCase();
                          
                          if (userEmail == currentLoginLower || 
                              userUsername == currentLoginLower || 
                              userLoginString == currentLoginLower) {
                            final possibleId = user['id'] ?? user['uid'];
                            if (possibleId != null) {
                              numericUserId = possibleId.toString();
                              debugPrint("✅ Found numeric user ID from list: $numericUserId");
                              break;
                            }
                          }
                        }
                      }
                    }
                  }
                  
                  // If still not found, try dashboard HTML extraction as fallback
                  if (numericUserId == loginString) {
                    debugPrint("🔍 Trying dashboard HTML extraction as fallback...");
                    final dashboardResponse = await _apiClient.dio.get('${baseUrlWeb}dashboard');
                    if (dashboardResponse.statusCode == 200 && dashboardResponse.data is String) {
                      final htmlContent = dashboardResponse.data as String;
                      final userIdPatterns = [
                        RegExp(r'"user_id"[:\s]*"?(\d+)"?', caseSensitive: false),
                        RegExp(r'"userId"[:\s]*"?(\d+)"?', caseSensitive: false),
                        RegExp(r'user_id[:\s=]*["\x27]?(\d+)["\x27]?', caseSensitive: false),
                        RegExp(r'logged_user_id[:\s=]*["\x27]?(\d+)["\x27]?', caseSensitive: false),
                        RegExp(r'current_user_id[:\s=]*["\x27]?(\d+)["\x27]?', caseSensitive: false),
                      ];
                      for (final pattern in userIdPatterns) {
                        final match = pattern.firstMatch(htmlContent);
                        if (match != null && match.group(1) != null) {
                          numericUserId = match.group(1)!;
                          debugPrint("✅ Found numeric user ID from HTML: $numericUserId");
                          break;
                        }
                      }
                    }
                  }
                }
              }
            } catch (e) {
              debugPrint("⚠️ Failed to get user profile: $e");
            }

            await TokenStorage().saveAllData(
              jwtToken: sessionCookie.value,
              authKey: loginToken,
              userId: numericUserId, // Use numeric user ID instead of email
            );

            debugPrint("✅ Login successful!");
            debugPrint("Session Cookie: ${sessionCookie.name}");
            debugPrint("DEBUG: Saved UserID = $numericUserId");
          } else {
            // Save loginToken as fallback
            await TokenStorage().saveAllData(
              jwtToken: loginToken,
              authKey: loginToken,
              userId: loginString, // Keep email as fallback when no cookies
            );
            debugPrint("✅ Login successful (no cookies, using loginToken)");
          }

          return {
            'status': 'success',
            'message': 'Login successful',
          };
        }
      }

      // If status is 200, check the response for error messages
      if (response.statusCode == 200) {
        final responseData = response.data.toString();

        // Look for specific error message
        if (responseData.contains('Login Error') ||
            responseData.contains('Invalid Username') ||
            responseData.contains('Invalid Email') ||
            responseData.contains('Invalid Password')) {
          // Extract the error message
          final errorMatch =
              RegExp(r'Login Error[^<]*').firstMatch(responseData);
          final errorMsg = errorMatch?.group(0) ?? 'Invalid credentials';

          debugPrint("❌ Login failed: $errorMsg");
          return {
            'status': 'error',
            'message':
                'Invalid mobile number or password. Please check your credentials.',
          };
        }

        // If no error message but status 200, might still be success
        // Check for success indicators in the HTML
        if (responseData.contains('dashboard') ||
            responseData.contains('Welcome') ||
            responseData.contains('logout')) {
          final cookies = await _apiClient.getCookies(Uri.parse(baseUrlWeb));
          if (cookies.isNotEmpty) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('user_login_string', loginString);
            await prefs.setBool('is_logged_in', true);

            // Extract numeric user ID from the response HTML
            String numericUserId = loginString; // fallback to email
            final userIdPatterns = [
              RegExp(r'"user_id"[:\s]*"?(\d+)"?', caseSensitive: false),
              RegExp(r'"userId"[:\s]*"?(\d+)"?', caseSensitive: false),
              RegExp(r'user_id[:\s=]*["\x27]?(\d+)["\x27]?',
                  caseSensitive: false),
              RegExp(r'logged_user_id[:\s=]*["\x27]?(\d+)["\x27]?',
                  caseSensitive: false),
            ];

            for (final pattern in userIdPatterns) {
              final match = pattern.firstMatch(responseData);
              if (match != null && match.group(1) != null) {
                numericUserId = match.group(1)!;
                debugPrint(
                    "✅ Found numeric user ID in response: $numericUserId");
                break;
              }
            }

            final sessionCookie = cookies.first;
            await TokenStorage().saveAllData(
              jwtToken: sessionCookie.value,
              authKey: loginToken,
              userId: numericUserId, // Use numeric user ID instead of email
            );

            debugPrint("✅ Login successful (200 with success indicators)");
            debugPrint("DEBUG: Saved UserID = $numericUserId");
            return {
              'status': 'success',
              'message': 'Login successful',
            };
          }
        }
      }

      // If we reach here, login failed
      debugPrint("❌ Login failed - No success indicators found");
      debugPrint("Status: ${response.statusCode}");

      return {
        'status': 'error',
        'message': 'Login failed. Please check your credentials and try again.',
      };
    } on DioException catch (e) {
      debugPrint("❌ Login API Error: ${e.message}");

      String errorMessage = 'Login failed';

      if (e.response != null) {
        final data = e.response!.data;
        if (data is String && data.contains('Invalid')) {
          errorMessage = 'Invalid credentials';
        }
      } else if (e.type == DioExceptionType.connectionTimeout) {
        errorMessage = 'Connection timeout';
      } else if (e.type == DioExceptionType.connectionError) {
        errorMessage = 'No internet connection';
      }

      return {
        'status': 'error',
        'message': errorMessage,
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error: $e");
      return {
        'status': 'error',
        'message': 'An unexpected error occurred',
      };
    }
  }

  // ============================================================================
  // MOCK LOGIN (Fallback for testing)
  // ============================================================================
  Future<Map<String, dynamic>> mockLogin(String email, String password) async {
    debugPrint("========== MOCK LOGIN (UI Development Mode) ==========");
    debugPrint("Email/Phone: $email");

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('mock_user_email', email);
    await prefs.setBool('is_logged_in', true);

    await TokenStorage().saveAllData(
      jwtToken: 'mock_jwt_token_for_ui_development',
      authKey: 'mock_auth_key_for_ui_development',
      userId: 'mock_user_id',
    );

    debugPrint("✅ Mock login successful with fake tokens");
    return {
      'status': 'success',
      'message': 'Login successful',
    };
  }

  // ============================================================================
  // MOCK REGISTER
  // ============================================================================
  Future<Map<String, dynamic>> register({
    required String email,
    required String password,
    String? firstName,
    String? lastName,
    String? username,
  }) async {
    return {'status': 'success', 'message': 'Registration successful (Mock)'};
  }

  // ============================================================================
  // LOGOUT - Server-side synchronization
  // ============================================================================
  Future<void> logout() async {
    try {
      debugPrint("========== LOGOUT START (Server/Cookie Cleanup) ==========");
      
      // 1. Captured logout URLs
      final logoutUrls = [
        '${baseUrlWeb}users/logout',
        '${baseUrlWeb}login?logout=1'
      ];

      // 2. Clear local auth artifacts (Safety check)
      // Usually done by TokenValidationService, but we do it here again to be safe.
      await TokenStorage().deleteTokens();
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove('user_login_string');
      await prefs.remove('is_logged_in');
      await prefs.remove('mock_user_email');
      
      debugPrint("✅ Local state and tokens purged.");

      // 3. Perform server-side cleanup
      for (final url in logoutUrls) {
        _apiClient.dio.get(
          url,
          options: Options(
            followRedirects: false,
            validateStatus: (status) => status! < 500,
          ),
        ).catchError((e) => debugPrint("⚠️ Background logout call failed: $e"));
      }

      // 4. Clear cookies after starting the requests
      // This is important to actually "kill" the session on the next request
      await _apiClient.clearCookies();
      debugPrint("🍪 Cookies cleared.");

    } catch (e) {
      debugPrint("❌ Unexpected Error in logout: $e");
      await TokenStorage().deleteTokens();
    }
  }

  // ============================================================================
  // VALIDATE SESSION - Check if the current session is still valid on the server
  // ============================================================================
  Future<bool> validateSession() async {
    try {
      // Use a lightweight API call with short timeout for fast checks
      final response = await _apiClient.dio.post(
        '${baseUrlWeb}profiles_api/get_profile_pic?format=json',
        data: {},
        options: Options(
          contentType: Headers.jsonContentType,
          receiveTimeout: const Duration(seconds: 10),
          sendTimeout: const Duration(seconds: 10),
          followRedirects: false, // Don't follow redirects automatically
          validateStatus: (status) => status! < 500, // Handle 3xx and 4xx manually
        ),
      );

      // 1. If Redirect (302/303) -> Session INVALID (redirecting to login)
      if (response.statusCode == 302 || response.statusCode == 303) {
        debugPrint("⚠️ Server returned Redirect (${response.statusCode}) -> Session INVALID.");
        return false;
      }

      // 2. If 200 OK
      if (response.statusCode == 200) {
        // CHECK 1: If response is HTML login page -> LOGOUT
        if (response.data is String) {
          final content = response.data as String;
          if (content.contains('name="loginToken"')) {
             debugPrint("⚠️ Server returned login page HTML -> Session INVALID.");
             return false;
          }
        }

        // CHECK 2: If response is JSON success -> VALID
        final data = response.data;
        if (data is Map && (data['success'] == true || data['Success'] == true)) {
          return true; // Explicitly valid
        }
        
        // CHECK 3: If response is JSON error "Login Error" -> INVALID
        if (data is Map && data['message'] == 'Login Error') {
           return false;
        }

        // CHECK 4: If JSON success is EXPLICITLY FALSE -> INVALID
        if (data is Map && data['success'] == false) {
             debugPrint("⚠️ Server returned success:false -> Session INVALID.");
             return false;
        }

        debugPrint("⚠️ Ambiguous server response in validateSession -> Assuming VALID. Data: $data");
        return true; 
      }
      
      return true;
    } catch (e) {
      if (e is DioException && e.response?.statusCode == 401) {
        debugPrint("⚠️ Session invalid: 401 Unauthorized");
        return false;
      }
      // If we got a FormatException (JSON parse error) from Dio, it might be because we got HTML back
      // but without the 'loginToken' check in a String? 
      // Actually Dio throws on JSON parse error only if responseType is json.
      return true; 
    }
  }

  // ============================================================================
  // CHANGE PASSWORD
  // Endpoint: users_api/change_password?format=json
  // ============================================================================
  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    try {
      debugPrint("========== CHANGE PASSWORD API CALL ==========");
      final url = '${baseUrlWeb}users_api/change_password?format=json';

      final payload = {
        'password': oldPassword,
        'new_password': newPassword,
        'confirm_password': confirmPassword,
      };

      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: {password: ***, new_password: ***, confirm_password: ***}");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Referer': '${baseUrlWeb}dashboard',
          },
        ),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == 'success' || data['success'] == true || data['Success'] == true) {
          return {
            'status': 'success',
            'message': data['message'] ?? data['content'] ?? data['Content'] ?? 'Password updated successfully!',
          };
        } else {
          return {
            'status': 'error',
            'message': data['message'] ?? data['content'] ?? data['Content'] ?? 'Failed to update password.',
          };
        }
      }

      return {
        'status': 'error',
        'message': 'Server Error: ${response.statusCode}',
      };
    } on DioException catch (e) {
      debugPrint("❌ Change Password API Error: ${e.message}");
      return {
        'status': 'error',
        'message': e.response?.data?['message'] ?? 'Network error occurred.',
      };
    } catch (e) {
      debugPrint("❌ Unexpected Error in changePassword: $e");
      return {
        'status': 'error',
        'message': 'An unexpected error occurred.',
      };
    }
  }
  // ============================================================================
  // AUTH HEADERS HELPER
  // ============================================================================
  // ============================================================================
  // REGISTER DEVICE TOKEN API
  // URL: https://dev.mnserviceproviders.com/api/v2wss/
  // Endpoint: /register-device-token
  // ============================================================================
  Future<bool> registerDeviceToken({
    required String userId,
    required String deviceToken,
  }) async {
    try {
      debugPrint("========== REGISTER DEVICE TOKEN API CALL ==========");
      const String registerUrl = "https://dev.mnserviceproviders.com/api/v2wss/register-device-token";
      
      final payload = {
        "user_id": userId.toString(), // Passing the user_code value (2308952358) as a String
        "device_token": deviceToken,
        "device_type": "android",
      };

      debugPrint("📍 URL: $registerUrl");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        registerUrl,
        data: payload, 
        options: Options(
          contentType: Headers.jsonContentType,
          headers: {
            'Accept': 'application/json',
          },
          extra: {'skipAuthInterceptor': true},
          sendTimeout: const Duration(seconds: 60),
          receiveTimeout: const Duration(seconds: 60),
        ),
      );

      if (response.statusCode == 200 || response.statusCode == 201) {
        debugPrint("✅ SUCCESS: Device token registered on MNSP server");
        return true;
      } else {
        debugPrint("⚠️ API Error ${response.statusCode}: ${response.data}");
        return false;
      }
    } catch (e) {
      debugPrint("❌ Error in registerDeviceToken: $e");
      return false;
    }
  }

  Future<Map<String, String>> getAuthHeaders() async {
    final token = await TokenStorage().getJwtToken() ?? '';
    final authKey = await TokenStorage().getAuthKey() ?? '';

    return {
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $token',
      'auth-key': authKey, // Add custom auth-key header
    };
  }
}
