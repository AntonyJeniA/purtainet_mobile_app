import 'dart:convert';
import 'dart:typed_data';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/endpoint.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:purta_i_net/services/auth_interceptor.dart';
import 'package:purta_i_net/services/token_validation_service.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  final Dio _dio = Dio()
    ..interceptors.add(LogInterceptor(
      request: true,
      requestHeader: false,
      requestBody: false,
      responseHeader: false,
      responseBody: false,
      error: true,
      logPrint: (obj) => debugPrint(obj.toString()),
    ));
  // Note: AuthInterceptor is added in setContext method

  factory AuthService() => _instance;

  AuthService._internal();

  // Track if interceptor has been added
  bool _isInterceptorAdded = false;

  void setContext(BuildContext context) {
    // Only add interceptor once
    if (!_isInterceptorAdded) {
      _dio.interceptors.add(AuthInterceptor(context: context));
      _isInterceptorAdded = true;
      debugPrint('AuthService: Added AuthInterceptor');
    }
  }

// ============================================================================
  // OLD LOGIN FUNCTION - COMMENTED OUT - WILL BE REPLACED WITH NEW API
  // ============================================================================
  /*
  Future<Map<String, dynamic>> login(String email, String password) async {
    final String loginUrl = '$baseUrlUsers$loginApi'; // Assuming baseUrlUsers and loginApi are defined elsewhere
    try {
      Response response =
          await _dio.post(loginUrl, data: {'email': email, 'passwd': password});

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        if (data['status'] == 'success') {
          final user = data['user'];
          final jwt = data['jwt_token'];
          final authKey = user['company']['p_auth_key'];
            // =================================================================
          // === THE FIX IS HERE =============================================
          // =================================================================
          // --- MODIFIED: Extract the user_id and CONVERT IT TO A STRING ---
          final userId = user['user_id'].toString(); 
          // =================================================================

          // --- MODIFIED: Save all tokens and the user ID ---
          await TokenStorage().saveAllData(
            jwtToken: jwt,
            authKey: authKey,
            userId: userId, // <-- Pass the user ID to be saved
          );
          debugPrint("DEBUG: Tokens and User ID saved successfully in login()");
          
          // Clear token validation cache after successful login
          TokenValidationService().clearCache();
        }
        return data;
      } else {
        return {
          'status': 'error',
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        return e.response!.data as Map<String, dynamic>;
      }
      return {
        'status': 'error',
        'message': 'A network error occurred: ${e.message}'
      };
    } catch (e) {
      return {'status': 'error', 'message': 'An unexpected error occurred: $e'};
    }
  }
  */

  // ============================================================================
  // NEW LOGIN FUNCTION - WAITING FOR API DETAILS FROM USER
  // ============================================================================
  Future<Map<String, dynamic>> login(String email, String password) async {
    // TODO: Will be implemented based on new API details
    return {
      'status': 'error',
      'message':
          'New login API not yet implemented. Please provide API details.'
    };
  }

  // REGISTER
  Future<Map<String, dynamic>> register({
    required String firstName,
    required String lastName,
    required String username,
    required String email,
    required String password,
  }) async {
    final String registerUrl = '$baseUrlUsers$registerApi';
    try {
      final response = await _dio.post(
        registerUrl,
        data: {
          'first_name': firstName,
          'last_name': lastName,
          'username': username,
          'email': email,
          'passwd': password,
          'confirm_passwd': password,
        },
      );
      if (response.statusCode == 200) {
        final data = response.data is String
            ? json.decode(response.data) as Map<String, dynamic>
            : response.data;
        if (data['status'] == 'success') {
          return {
            'success': true,
            'message': data['Message'] ?? 'User registered successfully'
          };
        } else {
          if (data['Message'] is Map) {
            final errorMap = data['Message'] as Map;
            return {
              'success': false,
              'message': errorMap.values.first.toString()
            };
          }
          return {
            'success': false,
            'message': data['Message'] ?? 'Registration failed'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      if (e.response?.data != null) {
        try {
          final responseData = e.response!.data is String
              ? json.decode(e.response!.data) as Map<String, dynamic>
              : e.response!.data;
          if (responseData['Message'] is Map) {
            final errorMap = responseData['Message'] as Map;
            return {
              'success': false,
              'message': errorMap.values.first.toString()
            };
          }
          return {
            'success': false,
            'message': responseData['Message'] ?? 'An unknown server error'
          };
        } catch (_) {
          return {
            'success': false,
            'message': 'Failed to parse server error response.'
          };
        }
      }
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  // EMAIL FOLDER SUMMARY
  Future<Map<String, dynamic>> getFolderSummary() async {
    final String url = '$baseUrlEmails$readEmailSummaryApi';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();

      if (jwtToken == null || projectAuthKey == null) {
        return {
          'success': false,
          'message': 'Authentication tokens are missing.'
        };
      }

      final response = await _dio.get(url,
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey'
          }));

      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == true) {
          return {'success': true, 'data': data['data']};
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load folder summary'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  Future<Map<String, dynamic>> getEmailsByFolder(
      {required String folderName, int pageNo = 1, int perPage = 50}) async {
    final String url = '$baseUrlEmails$readEmailByFolderApi';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();
      if (jwtToken == null || projectAuthKey == null) {
        return {
          'success': false,
          'message': 'Authentication tokens are missing.'
        };
      }
      final response = await _dio.post(url,
          data: {
            'folder_name': folderName,
            'page_no': pageNo,
            'per_page': perPage
          },
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey'
          }));
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == true) {
          return {'success': true, 'data': data};
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load emails'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  Future<Map<String, dynamic>> getEmailContent(
      String emailId, String folderName) async {
    final String url = '$baseUrlEmails$readEmailBodyContentApi';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();
      if (jwtToken == null || projectAuthKey == null) {
        return {
          'success': false,
          'message': 'Authentication tokens are missing.'
        };
      }
      final response = await _dio.post(url,
          data: {'email_uid': emailId, 'folder_name': folderName},
          options: Options(headers: {
            'JWTAuth': 'Bearer $jwtToken',
            'ProjectAuth': 'Bearer $projectAuthKey'
          }));
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == true) {
          return {'success': true, 'data': data};
        } else {
          return {
            'success': false,
            'message': data['message'] ?? 'Failed to load email content'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  Future<Map<String, dynamic>> sendEmail({
    required List<String> toEmails,
    List<String> ccEmails = const [],
    List<String> bccEmails = const [],
    required String subject,
    required String message,
    List<String> filePaths = const [],
  }) async {
    final String url = '$baseUrlEmails$sendEmailApi';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();

      if (jwtToken == null || projectAuthKey == null) {
        return {
          'success': false,
          'message': 'Authentication tokens are missing.'
        };
      }

      final Map<String, dynamic> payload = {
        'reciver_emails': toEmails,
        'cc_emails': ccEmails,
        'bcc_emails': bccEmails,
        'subject': subject,
        'message': message,
        'file_path': filePaths,
      };

      final response = await _dio.post(
        url,
        data: json.encode(payload),
        options: Options(headers: {
          'Content-Type': 'application/json',
          'JWTAuth': 'Bearer $jwtToken',
          'ProjectAuth': 'Bearer $projectAuthKey'
        }),
      );

      if (response.statusCode == 200) {
        final responseData = response.data;
        if (responseData['status'] == true) {
          return {
            'success': true,
            'message': responseData['message'] ?? 'Email sent successfully'
          };
        } else {
          return {
            'success': false,
            'message': responseData['message'] ?? 'Failed to send email'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      debugPrint('Send Email Error: $e');
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  // This function is still needed for regular (non-inline) file attachments.
  Future<Map<String, dynamic>> uploadAttachment({
    required String fileName,
    required Uint8List fileBytes,
  }) async {
    final String url = '$baseUrlEmails$uploadAttachmentApi';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();

      if (jwtToken == null || projectAuthKey == null) {
        return {
          'success': false,
          'message': 'Authentication tokens are missing.'
        };
      }

      FormData formData = FormData.fromMap({
        'files[]': MultipartFile.fromBytes(fileBytes, filename: fileName),
      });

      final response = await _dio.post(
        url,
        data: formData,
        options: Options(headers: {
          'JWTAuth': 'Bearer $jwtToken',
          'ProjectAuth': 'Bearer $projectAuthKey'
        }),
      );

      if (response.statusCode == 200) {
        final responseData = response.data;
        if (responseData['Result'] == true ||
            responseData['Result'] == 'true') {
          return {'success': true, 'data': responseData};
        } else {
          return {
            'success': false,
            'message': responseData['Message'] ?? 'Failed to upload file'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      debugPrint('Upload Attachment DioError: $e');
      if (e.response != null && e.response?.data is Map) {
        return {
          'success': false,
          'message': e.response!.data['Message'] ??
              'A network error occurred during upload.'
        };
      }
      return {
        'success': false,
        'message': 'A network error occurred during upload: ${e.message}'
      };
    } catch (e) {
      debugPrint('Upload Attachment general error: $e');
      return {
        'success': false,
        'message': 'An unexpected error occurred during upload: $e'
      };
    }
  }

  Future<Map<String, dynamic>> sendPasswordResetLink(String email) async {
    final String url = '$baseUrlUsers$sendPasswordResetLinkApi';
    try {
      final response = await _dio.post(url,
          data: {'email': email, 'frontend_reset_link': frontresetUrl});
      if (response.statusCode == 200) {
        final data = response.data;
        return {
          'success': true,
          'message': data['message'] ?? 'Password reset link sent successfully.'
        };
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        return {
          'success': false,
          'message':
              e.response!.data['message'] ?? 'An unknown server error occurred.'
        };
      }
      return {
        'success': false,
        'message': 'A network error occurred: ${e.message}'
      };
    }
  }

  Future<Map<String, dynamic>> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    final String url = '$baseUrlUsers$resetPasswordApi';
    try {
      final response = await _dio.post(
        url,
        data: {
          'email': email,
          'token': token,
          'new_password': newPassword,
          'confirm_new_password': newPassword
        },
        options: Options(
            headers: {'Content-Type': 'application/json; charset=UTF-8'}),
      );
      if (response.statusCode == 200) {
        final data = response.data;
        if (data['status'] == true || data['status'] == 'true') {
          return {
            'success': true,
            'message': data['message'] ?? 'Password updated successfully.'
          };
        } else {
          return {
            'success': false,
            'message': data['message'] ??
                'Failed to reset password. The link may be invalid or expired.'
          };
        }
      } else {
        return {
          'success': false,
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      if (e.response != null) {
        debugPrint(
            'Dio error! Status: ${e.response?.statusCode}, Data: ${e.response?.data}');
        return {
          'success': false,
          'message': e.response?.data?['message'] ??
              'An unknown server error occurred.'
        };
      }
      debugPrint('Dio error without response: $e');
      return {
        'success': false,
        'message': 'A network error occurred. Please check your connection.'
      };
    }
  }

  Future<Map<String, dynamic>> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final String url = '$baseUrlUsers/change-password';
    try {
      final tokenStorage = TokenStorage();
      final jwtToken = await tokenStorage.getJwtToken();
      final projectAuthKey = await tokenStorage.getAuthKey();
      if (jwtToken == null || projectAuthKey == null) {
        return {
          'status': 'error',
          'message': 'Authentication tokens are missing. Please log in again.'
        };
      }
      final response = await _dio.post(
        url,
        data: {'old_password': oldPassword, 'new_password': newPassword},
        options: Options(headers: {
          'JWTAuth': 'Bearer $jwtToken',
          'ProjectAuth': 'Bearer $projectAuthKey',
          'Content-Type': 'application/json'
        }),
      );
      if (response.statusCode == 200) {
        return response.data;
      } else {
        return {
          'status': 'error',
          'message': 'Server Error: ${response.statusCode}'
        };
      }
    } on DioException catch (e) {
      if (e.response != null && e.response?.data is Map) {
        return e.response!.data;
      }
      return {
        'status': 'error',
        'message': 'A network error occurred: ${e.message}'
      };
    } catch (e) {
      return {'status': 'error', 'message': 'An unexpected error occurred: $e'};
    }
  }
}
