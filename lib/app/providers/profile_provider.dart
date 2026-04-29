import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/services/profile_service.dart';
import '_theme_provider.dart';

class ProfileProvider with ChangeNotifier {
  static final ProfileProvider _instance = ProfileProvider._internal();
  factory ProfileProvider() => _instance;
  ProfileProvider._internal();

  final ProfileService _profileService = ProfileService();

  Map<String, dynamic>? _profileData;
  Map<String, dynamic>? _profileDetails; // Detailed profile from get_details API
  String? _profilePicPath;
  bool _isLoading = false;
  String? _error;

  // Getters
  Map<String, dynamic>? get profileData => _profileData;
  Map<String, dynamic>? get profileDetails => _profileDetails;
  String? get profilePicPath => _profilePicPath;
  bool get isLoading => _isLoading;
  String? get error => _error;
  
  
  // Extract user name from detailed profile (first name + last name)
  String get userName {
    // Use first_name and last_name from detailed profile
    final firstName = _profileDetails?['Content']?['first_name'];
    final lastName = _profileDetails?['Content']?['last_name'];
    
    if (firstName != null && lastName != null) {
      return '$firstName $lastName';
    }
    
    // Fallback to email extraction
    final email = _profileData?['user_email'];
    if (email != null && email.toString().contains('@')) {
      return email.toString().split('@')[0].replaceAll('.', ' ').replaceAll('_', ' ');
    }
    // Fallback to user_id
    return _profileData?['user_id']?.toString() ?? 'User';
  }
  
  // Get first letter of actual first name (skip prefixes like Ms., Mr., etc.)
  String get firstNameInitial {
    // 1. Try detailed profile
    String? nameToProcess = _profileDetails?['first_name']?.toString() ?? 
                           _profileDetails?['Content']?['first_name']?.toString();
    
    // 2. If empty, try basic user name (from email or ID)
    if (nameToProcess == null || nameToProcess.isEmpty) {
      nameToProcess = userName;
    }

    // 3. Robust clean-up and extraction
    if (nameToProcess.isNotEmpty && nameToProcess != 'User') {
      // Remove common prefixes
      String cleanName = nameToProcess
          .replaceAll(RegExp(r'^(Mr\.|Ms\.|Mrs\.|Dr\.|Prof\.)\s*', caseSensitive: false), '')
          .trim();
          
      if (cleanName.isNotEmpty) {
        return cleanName[0].toUpperCase();
      }
    }

    // 4. Last resort: Try extracting from email directly
    final email = _profileData?['user_email']?.toString();
    if (email != null && email.isNotEmpty) {
       return email[0].toUpperCase();
    }
    
    return 'U';
  }
  
  // Get detailed profile values with flexible path checking
  String get userPhone {
      return _profileDetails?['phone_no']?.toString() ?? 
             _profileDetails?['Content']?['phone_no']?.toString() ?? 
             '';
  }

  String get userTelegramCode {
      return _profileDetails?['telegram_code']?.toString() ?? 
             _profileDetails?['Content']?['telegram_code']?.toString() ?? 
             '';
  }

  String get userTelegramStatus {
      return _profileDetails?['telegram_status']?.toString() ?? 
             _profileDetails?['Content']?['telegram_status']?.toString() ?? 
             'Not Active';
  }
  
  // Get designation from detailed profile
  String get designation {
    final value = _profileDetails?['designation']?.toString() ?? 
                 _profileDetails?['Content']?['designation']?.toString();
    
    if (value == null || value == 'User' || value.toLowerCase() == 'no role') {
      return '';
    }
    return value;
  }
  
  String get userEmail => _profileData?['user_email']?.toString() ?? '';
  String get employeeCode => _profileData?['Content']?['employee_code']?.toString() ?? '';
  String get currentCompany => _profileData?['current_company']?.toString() ?? '';
  String get authLevel => _profileData?['auth_level']?.toString() ?? '';
  String? get userId => _profileData?['user_id']?.toString();
  String? get profilePicUrl {
    if (_profilePicPath == null || 
        _profilePicPath!.isEmpty || 
        _profilePicPath == 'null') {
      return null;
    }
    return 'https://purtainet.com/$_profilePicPath';
  }

  /// Load profile data - Call this after login
  Future<void> loadProfile(BuildContext context) async {
    debugPrint('🔄 ProfileProvider: Loading profile data...');
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Call both APIs
      final profilePicResult = await _profileService.getProfilePic();
      final profileLandingResult = await _profileService.fetchProfileLanding();

      if (profilePicResult['success']) {
        final content = profilePicResult['data'];
        
        _profileData = content;
        // Profile picture is nested inside Content.profile_pic_path
        _profilePicPath = content?['Content']?['profile_pic_path'];
        
        // Get user ID and fetch detailed profile
        final userId = content?['user_id']?.toString();
        if (userId != null) {
          final detailsResult = await _profileService.getProfileDetails(userId);
          if (detailsResult['success']) {
            _profileDetails = detailsResult['data'];
            debugPrint('✅ ProfileProvider: Detailed profile loaded');
            debugPrint('   - First Name: ${_profileDetails?['Content']?['first_name']}');
            debugPrint('   - Last Name: ${_profileDetails?['Content']?['last_name']}');
            debugPrint('   - Designation: ${_profileDetails?['Content']?['designation']}');
          }
        }
        
        _error = null;
        
        debugPrint('✅ ProfileProvider: Profile loaded successfully');
        
        // Sync theme with server-provided values
        try {
          if (!context.mounted) return;
          final themeProvider = Provider.of<AppThemeProvider>(context, listen: false);
          
          // Support both flat and nested 'theme_settings' formats based on actual server response
          final innerContent = content?['Content'];
          final themeSettings = content?['theme_settings'] ?? innerContent?['theme_settings'];
          
          final serverTheme = (content?['theme'] ?? themeSettings?['theme_type'] ?? innerContent?['theme'])?.toString();
          final serverFont = (content?['font_name'] ?? themeSettings?['font_name'] ?? innerContent?['font_name'])?.toString();
          
          if (serverTheme != null || serverFont != null) {
            themeProvider.updateFromServer(
              colorName: serverTheme,
              fontName: serverFont,
            );
          }
        } catch (e) {
          debugPrint('⚠️ Theme sync from profile failed: $e');
        }

        debugPrint('   - User Email: ${_profileData?['user_email']}');
        debugPrint('   - User ID: ${_profileData?['user_id']}');
        debugPrint('   - Company: ${_profileData?['current_company']}');
        debugPrint('   - Picture Path: $_profilePicPath');
        debugPrint('   - Picture URL: $profilePicUrl');
      } else {
        _error = profilePicResult['message'] ?? 'Failed to load profile';
        debugPrint('❌ ProfileProvider: ${_error}');
      }
    } catch (e) {
      _error = 'Error loading profile: $e';
      debugPrint('❌ ProfileProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Clear profile data - Call this on logout
  void clearProfile() {
    debugPrint('🗑️ ProfileProvider: Clearing profile data');
    _profileData = null;
    _profileDetails = null;
    _profilePicPath = null;
    _error = null;
    _isLoading = false;
    notifyListeners();
  }

  /// Refresh profile data
  Future<void> refreshProfile(BuildContext context) async {
    debugPrint('🔄 ProfileProvider: Refreshing profile data...');
    if (!context.mounted) return;
    await loadProfile(context);
  }

  // Function to update user profile details
  Future<bool> updateUserProfile(Map<String, dynamic> payload) async {
    _isLoading = true;
    notifyListeners();

    final result = await _profileService.updateProfile(payload);

    _isLoading = false;
    if (!result['success']) {
      _error = result['message'];
      notifyListeners();
      return false;
    } else {
      // Refresh details
      // Note: If you need theme sync here, you'd need context as well. 
      // But usually handled in the loadProfile call within updateUserProfile sequence if any.
      return true;
    }
  }

  // Function to upload profile image
  Future<bool> uploadUserImage(BuildContext context, String imageSource, {String? userId}) async {
    Map<String, dynamic> payload;
    
    // Heuristic: If short and no data URI prefix, assume file path
    if (imageSource.length < 500 && !imageSource.startsWith('data:')) {
       payload = {"file_path": imageSource};
    } else {
       payload = {"profile_pic": imageSource};
    }

    if (userId != null && userId.isNotEmpty) {
      payload["user_id"] = userId;
    }
    
    final result = await _profileService.uploadProfilePic(payload);
    
    if (result['success']) {
      if (!context.mounted) return true;
      await loadProfile(context); // Refresh logic
      return true;
    }
    return false;
  }
}
