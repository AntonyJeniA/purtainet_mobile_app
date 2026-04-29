import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter/material.dart';

class TokenStorage {
  // --- Keys for storage ---
  static const String _jwtTokenKey = 'jwt_token';
  static const String _authKey = 'p_auth_key';
  static const String _userIdKey = 'user_id'; // <-- ADDED KEY FOR USER ID

  // --- MODIFIED: A single method to save all necessary data at once ---
  Future<void> saveAllData({
    required String jwtToken,
    required String authKey,
    required String userId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_jwtTokenKey, jwtToken);
    await prefs.setString(_authKey, authKey);
    await prefs.setString(_userIdKey, userId); // <-- SAVE THE USER ID
    debugPrint("TokenStorage: Saved JWT = $jwtToken");
    debugPrint("TokenStorage: Saved AuthKey = $authKey");
    debugPrint("TokenStorage: Saved UserID = $userId"); // <-- DEBUG PRINT
  }

  // Retrieve JWT token from SharedPreferences
  Future<String?> getJwtToken() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString(_jwtTokenKey);
    debugPrint("TokenStorage: Fetched JWT = $token");
    return token;
  }

  // Retrieve Auth key from SharedPreferences
  Future<String?> getAuthKey() async {
    final prefs = await SharedPreferences.getInstance();
    final key = prefs.getString(_authKey);
    debugPrint("TokenStorage: Fetched AuthKey = $key");
    return key;
  }

  // --- NEW: Method to retrieve the User ID ---
  Future<String?> getUserId() async {
    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString(_userIdKey);
    debugPrint("TokenStorage: Fetched UserID = $userId");
    return userId;
  }

  // --- MODIFIED: Clear all data including the user ID ---
  Future<void> deleteTokens() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_jwtTokenKey);
    await prefs.remove(_authKey);
    await prefs.remove(_userIdKey); // <-- REMOVE USER ID ON LOGOUT
    debugPrint("TokenStorage: All tokens and User ID cleared");
  }
  // --- Check if valid tokens exist ---
  Future<bool> hasValidTokens() async {
    final prefs = await SharedPreferences.getInstance();
    final jwt = prefs.getString(_jwtTokenKey);
    final auth = prefs.getString(_authKey);
    return jwt != null && jwt.isNotEmpty && auth != null && auth.isNotEmpty;
  }
}
