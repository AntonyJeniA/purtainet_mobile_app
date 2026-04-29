// 🐦 Flutter imports:
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';

// 📦 Package imports:
import 'package:image_cropper/image_cropper.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';

// 🌎 Project imports:
import 'package:purta_i_net/app/providers/profile_provider.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';

class UserProfileView extends StatefulWidget {
  const UserProfileView({super.key});

  @override
  State<UserProfileView> createState() => _UserProfileViewState();
}

class _UserProfileViewState extends State<UserProfileView> with SingleTickerProviderStateMixin {
  int _selectedIndex = 0; // 0 = View, 1 = Update
  late AnimationController _controller;
  
  // Update Form State
  late TextEditingController _firstNameController;
  late TextEditingController _middleNameController;
  late TextEditingController _lastNameController;
  late TextEditingController _nickNameController;
  
  // Initial Values for Dirty Checking
  Map<String, dynamic> _initialValues = {};
  
  bool _showFirstName = true;
  bool _showMiddleName = false;
  bool _showLastName = true;
  bool _showNickName = false;
  
  XFile? _selectedImage;
  bool _isDataInitialized = false;
  bool _hasChanges = false;
  bool _isUploadingImage = false;

  // Style constants removed hardcoded kPrimaryColor
  final BoxDecoration _boxDecoration = BoxDecoration(
    color: Colors.transparent, // Controlled by theme/container
    border: Border.all(color: Colors.grey.shade300),
    borderRadius: BorderRadius.circular(5),
  );
  
  final TextStyle _valueStyle = const TextStyle(fontSize: 13, fontWeight: FontWeight.w500);

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
        vsync: this, duration: const Duration(seconds: 10))
      ..repeat();
      
    _firstNameController = TextEditingController()..addListener(_checkForChanges);
    _middleNameController = TextEditingController()..addListener(_checkForChanges);
    _lastNameController = TextEditingController()..addListener(_checkForChanges);
    _nickNameController = TextEditingController()..addListener(_checkForChanges);
  }

  // Smart Dirty Check
  void _checkForChanges() {
    if (!_isDataInitialized) return;

    bool contentChanged = 
      _firstNameController.text != _initialValues['first_name'] ||
      _middleNameController.text != _initialValues['middle_name'] ||
      _lastNameController.text != _initialValues['last_name'] ||
      _nickNameController.text != _initialValues['nick_name'];

    bool checkboxChanged = 
      _showFirstName != _initialValues['show_first'] ||
      _showMiddleName != _initialValues['show_middle'] ||
      _showLastName != _initialValues['show_last'] ||
      _showNickName != _initialValues['show_nick'];
      
    bool changes = contentChanged || checkboxChanged;

    if (_hasChanges != changes) {
      if (mounted) setState(() => _hasChanges = changes);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _firstNameController.dispose();
    _middleNameController.dispose();
    _lastNameController.dispose();
    _nickNameController.dispose();
    super.dispose();
  }

  void _initializeFormData(ProfileProvider provider) {
    if (_isDataInitialized) return;
    
    final details = provider.profileDetails?['Content'];
    if (details != null) {
      // Set Text
      String fName = details['first_name']?.toString() ?? '';
      String mName = details['middle_name']?.toString() ?? '';
      String lName = details['last_name']?.toString() ?? '';
      String nName = details['nick_name']?.toString() ?? '';
      
      _firstNameController.text = fName;
      _middleNameController.text = mName;
      _lastNameController.text = lName;
      _nickNameController.text = nName;
      
      // Set Checkboxes from API data if available
      final defaults = details['default_values'];
      bool isVis(String key) {
        if (defaults == null) {
          // Fallback defaults
          return key == 'first_name' || key == 'last_name';
        }
        final val = defaults[key];
        return val.toString() == "1" || val == true || val == 1;
      }
      
      bool showF = isVis('first_name');
      bool showM = isVis('middle_name');
      bool showL = isVis('last_name');
      bool showN = isVis('nick_name');
      
      _showFirstName = showF;
      _showMiddleName = showM;
      _showLastName = showL;
      _showNickName = showN;
      
      // Store Initials
      _initialValues = {
        'first_name': fName,
        'middle_name': mName,
        'last_name': lName,
        'nick_name': nName,
        'show_first': showF,
        'show_middle': showM,
        'show_last': showL,
        'show_nick': showN,
      };
      
      _isDataInitialized = true;
      // Reset changes flag
       Future.microtask(() {
         if (mounted) setState(() => _hasChanges = false);
       });
    }
  }

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    
    // Show choice for Gallery or Camera
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(height: 10),
            const Text(
              "Select Image Source",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            ListTile(
              leading: const Icon(Icons.photo_library, color: Colors.blue),
              title: const Text('Pick from Gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
            ListTile(
              leading: const Icon(Icons.camera_alt, color: Colors.green),
              title: const Text('Take a Photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            const SizedBox(height: 10),
          ],
        ),
      ),
    );

    if (source == null) return;

    // We set maxWidth and maxHeight to 512px and 85% quality
    // This automatically compresses the image at the source to fit server limits.
    final XFile? pickedFile = await picker.pickImage(
      source: source,
      maxWidth: 1024, // High enough to allow good cropping
      maxHeight: 1024,
      imageQuality: 90, 
    );

    if (pickedFile != null) {
      // 2. Add manual cropping/resizing ("resize option" like in web)
      final croppedFile = await ImageCropper().cropImage(
        sourcePath: pickedFile.path,
        aspectRatio: const CropAspectRatio(ratioX: 1, ratioY: 1), // Force square like prof pics
        compressQuality: 85,
        maxWidth: 512,
        maxHeight: 512,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'Resize and Align',
            toolbarColor: Theme.of(context).primaryColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.square,
            lockAspectRatio: true,
          ),
          IOSUiSettings(
            title: 'Resize and Align',
          ),
        ],
      );

      if (croppedFile != null) {
        setState(() {
          _selectedImage = XFile(croppedFile.path);
        });
        
        final provider = Provider.of<ProfileProvider>(context, listen: false);
        _uploadImage(provider);
      }
    }
  }
  
  // Helpers
  String _getNickName(ProfileProvider p) => 
      p.profileDetails?['Content']?['nick_name']?.toString() ?? 
      p.profileData?['Content']?['nick_name']?.toString() ?? '';

  String _getValue(ProfileProvider p, String key) => 
      p.profileDetails?['Content']?[key]?.toString() ?? 
      p.profileData?['Content']?[key]?.toString() ?? '';


  // Separate Image Upload API call
  Future<void> _uploadImage(ProfileProvider provider) async {
    if (_selectedImage == null) return;
    
    setState(() => _isUploadingImage = true);
    
    try {
      final Uint8List bytes = await _selectedImage!.readAsBytes();
      
      // 1. Decode the image
      final ui.Codec codec = await ui.instantiateImageCodec(bytes);
      final ui.FrameInfo fi = await codec.getNextFrame();
      final ui.Image originalImage = fi.image;

      // 2. Calculate Center Crop (Square)
      final double side = math.min(originalImage.width, originalImage.height).toDouble();
      final double offsetX = (originalImage.width - side) / 2;
      final double offsetY = (originalImage.height - side) / 2;
      
      // Target size for profile (512x512 is high quality but light)
      const double targetSize = 512.0;

      // 3. Draw to a square canvas
      final ui.PictureRecorder recorder = ui.PictureRecorder();
      final ui.Canvas canvas = ui.Canvas(recorder);
      final ui.Paint paint = ui.Paint()..filterQuality = ui.FilterQuality.high;
      
      canvas.drawImageRect(
        originalImage,
        ui.Rect.fromLTWH(offsetX, offsetY, side, side), // Take center square
        ui.Rect.fromLTWH(0, 0, targetSize, targetSize), // Scale to 512x512
        paint,
      );
      
      final ui.Picture picture = recorder.endRecording();
      final ui.Image resizedImage = await picture.toImage(targetSize.toInt(), targetSize.toInt());
      
      // 4. Convert to real PNG
      final ByteData? pngByteData = await resizedImage.toByteData(format: ui.ImageByteFormat.png);
      if (pngByteData == null) throw Exception("Failed to convert image to PNG");
      
      final Uint8List pngBytes = pngByteData.buffer.asUint8List();
      String base64Image = base64Encode(pngBytes);
      
      // Force 'image/png' prefix
      String dataUri = "data:image/png;base64,$base64Image";

      // Pass user_id if available
      String userId = provider.profileData?['user_id']?.toString() ?? provider.profileDetails?['Content']?['user_id']?.toString() ?? "";
      bool success = await provider.uploadUserImage(context, dataUri, userId: userId);
      
      if (mounted) {
        setState(() => _isUploadingImage = false);
        if (success) {
           ToastHelper.showSuccess(context, 'Profile Picture Updated!');
           setState(() => _selectedImage = null); // Clear selection on success
           provider.refreshProfile(context);
        } else {
           // If we have an error message from our service patch
           if (provider.error != null && provider.error!.contains("filetype")) {
              ToastHelper.showError(context, 'Upload Failed: Server rejected file type.');
           } else {
              ToastHelper.showError(context, 'Image Upload Failed');
           }
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isUploadingImage = false);
        ToastHelper.showError(context, 'Error: $e');
      }
      debugPrint("Image upload error: $e");
    }
  }

  // Update Details API call
  Future<void> _saveDetails(ProfileProvider provider) async {
      final payload = {
        "user_id": provider.profileData?['user_id'] ?? provider.profileDetails?['Content']?['user_id'] ?? "",
        "default_values": {
          "first_name": _showFirstName ? "1" : "0",
          "middle_name": _showMiddleName ? "1" : "0", 
          "last_name": _showLastName ? "1" : "0",
          "nick_name": _showNickName ? "1" : "0"
        },
        "first_name": _firstNameController.text,
        "last_name": _lastNameController.text,
        "middle_name": _middleNameController.text.isEmpty ? null : _middleNameController.text,
        "nick_name": _nickNameController.text,
        "profile_pic_path": "", 
        "roles": "",
        "social_media": [],
        "user_email_signature": "",
        "verticals": []
      };

      bool success = await provider.updateUserProfile(payload);
      
      if (mounted) {
        if (success) {
           ToastHelper.showSuccess(context, 'Details Updated Successfully!');
           // Refresh initials to current values
           final details = provider.profileDetails?['Content']; // It should be updated by now
           if (details != null) {
              // Wait a bit or logic could be better, but re-init essentially happens if we left/returned.
              // For now, let's just create new initials from current form to stop green tick
              _initialValues = {
                'first_name': _firstNameController.text,
                'middle_name': _middleNameController.text,
                'last_name': _lastNameController.text,
                'nick_name': _nickNameController.text,
                'show_first': _showFirstName,
                'show_middle': _showMiddleName,
                'show_last': _showLastName,
                'show_nick': _showNickName,
              };
           }
           setState(() {
             _hasChanges = false;
             _selectedIndex = 0; // Go back to View
           });
        } else {
           ToastHelper.showError(context, 'Update Failed: ${provider.error}');
        }
      }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Consumer<ProfileProvider>(
        builder: (context, profileProvider, child) {
          if (profileProvider.isLoading) return const Center(child: CircularProgressIndicator());
          
          if (!_isDataInitialized && profileProvider.profileData != null) {
             _initializeFormData(profileProvider);
          }
          
          return IndexedStack(
            index: _selectedIndex,
            children: [
              _buildProfileView(context, profileProvider),
              _buildUpdateProfileView(context, profileProvider),
            ],
          );
        },
      ),
      floatingActionButton: Consumer<ProfileProvider>(
        builder: (context, provider, _) {
          IconData fabIcon;
          VoidCallback onPressed;
          Color bgColor = theme.primaryColor;
          if (_selectedIndex == 0) {
            // View Mode -> Switch to Update
            // User requested: "instead of int icon... give profile icon"
            fabIcon = Icons.manage_accounts; 
            onPressed = () => setState(() => _selectedIndex = 1);
            bgColor = theme.primaryColor;
          } else {
            // Update Mode
            if (_hasChanges) {
              // Has Actual Changes -> Save (Green Tick)
              fabIcon = Icons.check;
              bgColor = Colors.green;
              onPressed = () => _saveDetails(provider);
            } else {
              // No Changes -> Close/Back
              fabIcon = Icons.close;
              onPressed = () => setState(() {
                _selectedIndex = 0;
                // Revert changes if cancelled? For now just go back.
                 // Ideally revert controllers.
              });
            }
          }

          return FloatingActionButton(
            onPressed: onPressed,
            backgroundColor: bgColor,
            foregroundColor: Colors.white,
            shape: const CircleBorder(),
            child: Icon(fabIcon),
          );
        }
      ),
    );
  }

  // ===========================================================================
  // VIEW 1: PROFILE VIEW
  // ===========================================================================
  Widget _buildProfileView(BuildContext context, ProfileProvider profileProvider) {
    final theme = Theme.of(context);
    String companyName = profileProvider.currentCompany;
    if (companyName.isEmpty) companyName = "MN Service Providers";
    
    // Visibility Logic
    final details = profileProvider.profileDetails?['Content'];
    final defaults = details?['default_values']; // Map
    
    // Parse Visibility (API returns "1" or 1 or true for visible)
    bool isVisible(String key) {
      if (defaults == null) return true; // Default to show if no settings
      final val = defaults[key];
      return val.toString() == "1" || val == true || val == 1;
    }

    bool showFirst = isVisible('first_name');
    bool showMiddle = isVisible('middle_name');
    bool showLast = isVisible('last_name');
    bool showNick = isVisible('nick_name');

    return SingleChildScrollView(
      child: Column(
        children: [
          SizedBox(
            height: 240, 
            child: Stack(
              alignment: Alignment.topCenter,
              clipBehavior: Clip.none,
              children: [
                ClipPath(
                  clipper: CurveHeaderClipper(),
                  child: AnimatedBuilder(
                    animation: _controller,
                    builder: (context, child) {
                      return Container(
                        height: 200, 
                        width: double.infinity,
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              theme.primaryColor.withOpacity(0.95),
                              theme.primaryColor.withOpacity(0.85),
                              theme.primaryColor.withOpacity(0.75),
                            ],
                            transform: GradientRotation(_controller.value * 2 * math.pi),
                          ),
                        ),
                        child: CustomPaint(painter: SparklePainter(_controller.value)),
                      );
                    },
                  ),
                ),
                Positioned(
                  top: 70, 
                  child: CustomPaint(
                    size: const Size(300, 100),
                    painter: ArcTextPainter(
                      text: companyName,
                      textStyle: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold, letterSpacing: 2.0),
                      radius: 110, 
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0, 
                  child: Container(
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 4),
                      boxShadow: [BoxShadow(color: Colors.black26, blurRadius: 10, offset: const Offset(0, 5))],
                    ),
                    child: _buildProfilePicture(profileProvider),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Column(
              children: [
                if (showFirst) ...[
                  _buildCompactField("Name", profileProvider.userName, Icons.person),
                  const SizedBox(height: 10),
                ],
                // Combined Name Logic if needed, but user just said "show in profile page", likely distinct fields or just nickname
                
                if (showNick) ...[
                   _buildCompactField("Nick Name", _getNickName(profileProvider), Icons.badge),
                   const SizedBox(height: 10),
                ],
                
                _buildCompactField("Designation", profileProvider.designation, Icons.work),
                const SizedBox(height: 10),
                _buildCompactField("Contact No", profileProvider.userPhone, Icons.phone),
                const SizedBox(height: 10),
                _buildCompactField("Email", profileProvider.userEmail, Icons.email),
                const SizedBox(height: 10),
                _buildCompactField("Telegram Code", profileProvider.userTelegramCode, Icons.send),
                const SizedBox(height: 10),
                _buildCompactField("Telegram Status", profileProvider.userTelegramStatus, Icons.info),
                const SizedBox(height: 80), 
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ===========================================================================
  // VIEW 2: UPDATE
  // ===========================================================================
  Widget _buildUpdateProfileView(BuildContext context, ProfileProvider profileProvider) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      child: Column(
        children: [
          const SizedBox(height: 40), 
          
          // Image Update
          Center(
             child: Stack(
               alignment: Alignment.bottomRight,
               children: [
                 Container(
                    width: 140, // Slightly bigger to accommodate controls
                    height: 140,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey.shade300, width: 2),
                    ),
                    child: ClipOval(
                      child: _selectedImage != null
                        ? Image.file(File(_selectedImage!.path), fit: BoxFit.cover)
                        : _buildProfilePicture(profileProvider),
                    ),
                 ),
                 
                 // Camera/Edit Icon
                 GestureDetector(
                   onTap: _pickImage,
                   child: Container(
                     margin: const EdgeInsets.only(bottom: 5, right: 5), // Adjust position
                     height: 36,
                     width: 36,
                     decoration: BoxDecoration(
                       color: Theme.of(context).primaryColor,
                       shape: BoxShape.circle,
                     ),
                     child: const Icon(Icons.camera_alt, color: Colors.white, size: 18),
                   ),
                 ),

                 // Upload Icon (Only if image selected)
                 if (_selectedImage != null)
                   Positioned(
                     bottom: 0,
                     left: 0, // Left side for Upload
                     child: GestureDetector(
                       onTap: _isUploadingImage ? null : () => _uploadImage(profileProvider),
                       child: Container(
                         height: 36,
                         width: 36,
                         decoration: const BoxDecoration(
                           color: Colors.green, // Green for Upload
                           shape: BoxShape.circle,
                         ),
                         child: _isUploadingImage 
                           ? const Padding(padding: EdgeInsets.all(8), child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                           : const Icon(Icons.cloud_upload, color: Colors.white, size: 18),
                       ),
                     ),
                   )
               ],
             ),
          ),
          
          const SizedBox(height: 40),

          _buildEditBoxField("First Name", _firstNameController, isChecked: _showFirstName, onCheckChanged: (v) {
             setState(() => _showFirstName = v!);
             _checkForChanges();
          }),
          const SizedBox(height: 16),
          _buildEditBoxField("Middle Name", _middleNameController, isChecked: _showMiddleName, onCheckChanged: (v) {
             setState(() => _showMiddleName = v!);
             _checkForChanges();
          }),
          const SizedBox(height: 16),
          _buildEditBoxField("Last Name", _lastNameController, isChecked: _showLastName, onCheckChanged: (v) {
             setState(() => _showLastName = v!);
             _checkForChanges();
          }),
          const SizedBox(height: 16),
          _buildEditBoxField("Nick Name", _nickNameController, isChecked: _showNickName, onCheckChanged: (v) {
             setState(() => _showNickName = v!);
             _checkForChanges();
          }),
          
          const SizedBox(height: 24),
          
          _buildReadOnlyBoxField("Designation", profileProvider.designation, Icons.work),
          const SizedBox(height: 16),
          _buildReadOnlyBoxField("Contact No", profileProvider.userPhone, Icons.phone),
          const SizedBox(height: 16),
          _buildReadOnlyBoxField("Email", profileProvider.userEmail, Icons.email),
          
          const SizedBox(height: 80),
        ],
      ),
    );
  }

  // Custom Edit Box Field
  Widget _buildEditBoxField(String label, TextEditingController controller, {required bool isChecked, required ValueChanged<bool?> onCheckChanged}) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 12, color: theme.primaryColor, fontWeight: FontWeight.bold)),
        ),
        Container(
          height: 40,
          decoration: _boxDecoration,
          child: Row(
            children: [
              // 1. Prefix Icon
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(5), bottomLeft: Radius.circular(5)),
                ),
                child: const Icon(Icons.person, color: Colors.white, size: 18),
              ),
              
              // 2. Input Field
              Expanded(
                child: TextField(
                  controller: controller,
                  style: _valueStyle,
                  decoration: const InputDecoration(
                    contentPadding: EdgeInsets.symmetric(horizontal: 10, vertical: 11),
                    border: InputBorder.none,
                    isDense: true,
                  ),
                ),
              ),
              
              // 3. Right Checkbox (MATCHING STYLE: Deep Purple Background, White Check)
              GestureDetector(
                onTap: () => onCheckChanged(!isChecked),
                child: Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                     color: Theme.of(context).primaryColor, // Matches prefix
                     borderRadius: const BorderRadius.only(topRight: Radius.circular(5), bottomRight: Radius.circular(5)),
                  ),
                  child: Center(
                    child: SizedBox(
                      width: 20,
                      height: 20,
                      child: Theme(
                        data: ThemeData(unselectedWidgetColor: Colors.white), // Change border color when unchecked
                        child: Checkbox(
                          value: isChecked,
                          onChanged: onCheckChanged,
                          activeColor: Colors.transparent, // Use container color
                          checkColor: Colors.white,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(2)),
                          side: const BorderSide(color: Colors.white, width: 2), // White border
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
  
  Widget _buildReadOnlyBoxField(String label, String value, IconData icon) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 12, color: theme.primaryColor, fontWeight: FontWeight.bold)), 
        ),
        Container(
          height: 40,
          decoration: _boxDecoration.copyWith(color: Theme.of(context).colorScheme.tertiaryContainer),
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: Theme.of(context).primaryColor,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(5), bottomLeft: Radius.circular(5)),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  child: Text(value.isEmpty ? '-' : value, style: const TextStyle(fontSize: 13, color: Colors.black54)),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildProfilePicture(ProfileProvider profileProvider, {double size = 130}) {
  return Container(
    width: size,
    height: size,
    decoration: BoxDecoration(color: Theme.of(context).colorScheme.primaryContainer, shape: BoxShape.circle),
    child: ClipOval(
      child: profileProvider.profileData == null 
        ? Image.asset(
            'assets/images/static_images/avatars/placeholder_avatar/placeholder_avatar_01.png',
            fit: BoxFit.cover,
          )
        : profileProvider.profilePicUrl != null && profileProvider.profilePicUrl!.isNotEmpty && profileProvider.profilePicUrl != 'https://purtainet.com/'
          ? Image.network(
              profileProvider.profilePicUrl!, fit: BoxFit.cover,
              errorBuilder: (_, __, ___) => _fallbackImage(profileProvider, size: size),
            )
          : _fallbackImage(profileProvider, size: size),
    ),
  );
}

  Widget _fallbackImage(ProfileProvider p, {double size = 130}) {
  final initial = p.firstNameInitial;
  final theme = Theme.of(context);
  return Container(
    color: theme.primaryColor.withOpacity(0.1),
    child: Center(
      child: Text(
        initial,
        style: TextStyle(
          color: theme.primaryColor,
          fontSize: size * 0.4,
          fontWeight: FontWeight.bold
        ),
      ),
    ),
  );
}

  Widget _buildCompactField(String label, String value, IconData icon) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: 4),
          child: Text(label, style: TextStyle(fontSize: 11, color: theme.primaryColor, fontWeight: FontWeight.bold)),
        ),
        Container(
          height: 40,
          decoration: _boxDecoration,
          child: Row(
            children: [
              Container(
                width: 40,
                height: 40,
                decoration: BoxDecoration(
                  color: theme.primaryColor,
                  borderRadius: const BorderRadius.only(topLeft: Radius.circular(5), bottomLeft: Radius.circular(5)),
                ),
                child: Icon(icon, color: Colors.white, size: 18),
              ),
              Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                child: Text(
                  (value.isEmpty || value.toLowerCase() == 'no role') ? '' : value,
                  style: _valueStyle,
                  overflow: TextOverflow.ellipsis
                ),
              ),
            ),
            ],
          ),
        ),
      ],
    );
  }
}

class CurveHeaderClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height - 50);
    path.quadraticBezierTo(size.width / 2, size.height + 20, size.width, size.height - 50);
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }
  @override
  bool shouldReclip(old) => false;
}

class ArcTextPainter extends CustomPainter {
  final String text;
  final TextStyle textStyle;
  final double radius;

  ArcTextPainter({required this.text, required this.textStyle, required this.radius});

  @override
  void paint(Canvas canvas, Size size) {
    final textPainter = TextPainter(textDirection: TextDirection.ltr);
    final center = Offset(size.width / 2, radius + 20); 
    
    double totalAngle = text.length * 0.12; 
    double startAngle = -math.pi / 2 - totalAngle / 2;

    for (int i = 0; i < text.length; i++) {
      double angle = startAngle + (i * 0.12);
      textPainter.text = TextSpan(text: text[i], style: textStyle);
      textPainter.layout();
      
      double x = center.dx + radius * math.cos(angle);
      double y = center.dy + radius * math.sin(angle);
      
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(angle + math.pi / 2); 
      textPainter.paint(canvas, Offset(-textPainter.width / 2, -textPainter.height / 2));
      canvas.restore();
    }
  }
  @override
  bool shouldRepaint(old) => false;
}

class SparklePainter extends CustomPainter {
  final double val;
  SparklePainter(this.val);
  @override
  void paint(Canvas c, Size s) {
    final p = Paint()..color = Colors.white.withOpacity(0.08);
    final r = math.Random(1);
    for (int i = 0; i < 20; i++) {
        double x = (r.nextDouble() * s.width + val * 30) % s.width;
        double y = r.nextDouble() * s.height;
        c.drawCircle(Offset(x, y), r.nextDouble() * 3, p);
    }
  }
  @override
  bool shouldRepaint(old) => true;
}
