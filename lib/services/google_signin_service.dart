import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/endpoint.dart';
import 'package:purta_i_net/services/auth_interceptor.dart';
import 'package:purta_i_net/tokenstorage.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:google_sign_in/google_sign_in.dart';

class GoogleSignInService {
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

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'profile',
    ],
  );

  // Track if interceptor has been added
  bool _isInterceptorAdded = false;

  // Method to set context for the interceptor when needed
  void setContext(BuildContext context) {
    // Only add interceptor once
    if (!_isInterceptorAdded) {
      _dio.interceptors.add(AuthInterceptor(context: context));
      _isInterceptorAdded = true;
      debugPrint('GoogleSignInService: Added AuthInterceptor');
    }
  }

  /// Sign in with Google and authenticate with backend
  Future<Map<String, dynamic>> signInWithGoogle() async {
    try {
      // Sign out first to ensure account picker shows
      await _googleSignIn.signOut();
      
      // Trigger the Google Sign-In flow
      final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
      
      if (googleUser == null) {
        // User cancelled the sign-in
        return {
          'status': 'error',
          'message': 'Google sign-in was cancelled'
        };
      }

      // Obtain the auth details from the request
      final GoogleSignInAuthentication googleAuth = await googleUser.authentication;
      
      // Get the ID token
      final String? idToken = googleAuth.idToken;
      
      if (idToken == null) {
        return {
          'status': 'error',
          'message': 'Failed to get Google ID token'
        };
      }

      // Send the ID token to your backend
      final String googleSignInUrl = '$baseUrlUsers/google-signin';
      
      final response = await _dio.post(
        googleSignInUrl,
        data: {
          'id_token': idToken,
          'email': googleUser.email,
          'display_name': googleUser.displayName,
          'photo_url': googleUser.photoUrl,
        },
      );

      if (response.statusCode == 200) {
        final data = response.data as Map<String, dynamic>;
        if (data['status'] == 'success') {
          final user = data['user'];
          final jwt = data['jwt_token'];
          final authKey = user['company']['p_auth_key'];
          final userId = user['user_id'].toString();

          // Save all tokens and the user ID
          await TokenStorage().saveAllData(
            jwtToken: jwt,
            authKey: authKey,
            userId: userId,
          );
          debugPrint("DEBUG: Google Sign-In tokens saved successfully");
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
      debugPrint('Google Sign-In error: $e');
      return {
        'status': 'error',
        'message': 'An unexpected error occurred during Google sign-in: $e'
      };
    }
  }
}