part of '_topbar.dart';

class UserProfileAvatar extends StatelessWidget {
  const UserProfileAvatar({super.key});

  void _handleLogout(BuildContext context) {
    // 1. Disconnect WS first
    try {
      final ws = Provider.of<ReminderWebSocketProvider>(context, listen: false);
      ws.disconnect();
    } catch (_) {}

    // 2. Clear ProfileProvider data
    try {
      final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
      profileProvider.clearProfile();
    } catch (e) {
      debugPrint('Logout: failed to clear ProfileProvider: $e');
    }

    // 3. Clear TokenValidationService cache
    try {
      TokenValidationService().clearCache();
    } catch (e) {
      debugPrint('Logout: failed to clear TokenValidationService cache: $e');
    }

    // 4. Perform centralized logout (Server-side + Local Tokens) in background
    // We don't await this to ensure immediate UI response
    NewAuthService().logout().then((_) {
      debugPrint('Background logout completed.');
    }).catchError((e) {
      debugPrint('Background logout failed: $e');
    });
    
    debugPrint('Logout initiated: navigating to signin immediately.');

    // 5. Navigate to signin immediately
    context.go('/authentication/signin');
  }

  void _showChangePasswordDialog(BuildContext context) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) {
        return const ChangePasswordDialog();
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final _dropdownStyle = AcnooDropdownStyle(context);

    return Consumer<ProfileProvider>(
      builder: (context, profileProvider, child) {
        final userName = profileProvider.userName;
        final designation = profileProvider.designation;

        return ClipRRect(
          clipBehavior: Clip.antiAlias,
          borderRadius: BorderRadius.circular(60),
          child: DropdownButton2(
            underline: const SizedBox.shrink(),
            customButton: _buildButton(context, profileProvider),
            dropdownStyleData: _dropdownStyle.dropdownStyle.copyWith(
              width: responsiveValue<double>(
                context,
                xs: 200,
                md: 246,
              ),
              maxHeight: 425,
              offset: const Offset(0, -24),
              scrollbarTheme: _theme.scrollbarTheme.copyWith(
                thumbVisibility: WidgetStateProperty.all<bool>(false),
                trackVisibility: WidgetStateProperty.all<bool>(false),
              ),
            ),
            menuItemStyleData: _dropdownStyle.menuItemStyle.copyWith(
              customHeights: [60, 48, 48, 48, 48],
              padding: const EdgeInsets.symmetric(horizontal: 16),
            ),
            items: [
              DropdownMenuItem<String>(
                value: 'user_profile',
                child: _DropdownItemWrapper(
                  child: ListTile(
                    visualDensity: const VisualDensity(
                      horizontal: -4,
                      vertical: -4,
                    ),
                    contentPadding: EdgeInsets.zero,
                    title: Text(userName),
                    titleTextStyle: _theme.textTheme.bodyLarge?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                    subtitle: designation.isNotEmpty ? Text(designation) : null,
                    subtitleTextStyle: _theme.textTheme.bodyMedium?.copyWith(
                      color: _theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ),
          ...{
            "Profile": FeatherIcons.user,
            "Color Scheme": Icons.palette,
            "Change Password": FeatherIcons.lock,
            "Logout": FeatherIcons.power,
          }.entries.toList().asMap().entries.map((item) {
            return DropdownMenuItem(
              value: item.key,
              child: Align(
                alignment: AlignmentDirectional.bottomCenter,
                child: _DropdownItemWrapper(
                  child: ListTile(
                    key: ValueKey(item.value),
                    visualDensity: const VisualDensity(
                      horizontal: -4,
                      vertical: -4,
                     ),
                    contentPadding: EdgeInsets.zero,
                    leading: Icon(item.value.value, size: 20),
                    title: Text(item.value.key),
                    titleTextStyle: _theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w500,
                      color: _theme.colorScheme.onTertiaryContainer,
                    ),
                  ),
                ),
              ),
            );
          })
        ],
        onChanged: (value) {
          if (value == 0) {
            // Navigate to Profile page
            context.go('/users/user-profile');
          } else if (value == 1) {
            // Navigate to Color Scheme page
            context.go('/settings/color-scheme');
          } else if (value == 2) {
            _showChangePasswordDialog(context);
          } else if (value == 3) {
            _handleLogout(context);
          }
        },
      ),
    );
      },
    );
  }

  Widget _buildButton(BuildContext context, ProfileProvider profileProvider) {
    return LayoutBuilder(
      builder: (ctx, constraints) {
        final _size = constraints.biggest;
        final _theme = Theme.of(context);
        
        // Forcefully get correct initial directly from userName
        String displayInitial = profileProvider.firstNameInitial;
        if (displayInitial == 'U' && profileProvider.userName.isNotEmpty) {
            final name = profileProvider.userName;
            final cleanName = name
              .replaceAll(RegExp(r'^(Mr\.|Ms\.|Mrs\.|Dr\.|Prof\.)\s*', caseSensitive: false), '')
              .trim();
            if (cleanName.isNotEmpty) {
              displayInitial = cleanName[0].toUpperCase();
            }
        }
        
        final dimension = _size.height * 0.7;

        // Helper to build the initial-based avatar
        Widget _initialAvatar() {
          return Container(
            decoration: BoxDecoration(
              color: _theme.colorScheme.primaryContainer,
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                displayInitial,
                style: _theme.textTheme.titleLarge?.copyWith(
                  color: _theme.colorScheme.onPrimaryContainer,
                  fontWeight: FontWeight.bold,
                  fontSize: dimension * 0.45,
                ),
              ),
            ),
          );
        }

        return SizedBox.square(
          dimension: dimension,
          child: profileProvider.profileData == null
              ? ClipOval(
                  child: Image.asset(
                    'assets/images/static_images/avatars/placeholder_avatar/placeholder_avatar_01.png',
                    fit: BoxFit.cover,
                  ),
                )
              : profileProvider.profilePicUrl != null && profileProvider.profilePicUrl != 'https://purtainet.com/'
                  ? ClipOval(
                      child: Image.network(
                        profileProvider.profilePicUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (context, error, stackTrace) {
                          return _initialAvatar();
                        },
                        loadingBuilder: (context, child, loadingProgress) {
                          if (loadingProgress == null) return child;
                          return Stack(
                            fit: StackFit.expand,
                            children: [
                              _initialAvatar(),
                              Center(
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  valueColor: AlwaysStoppedAnimation<Color>(
                                    _theme.colorScheme.primary,
                                  ),
                                ),
                              ),
                            ],
                          );
                        },
                      ),
                    )
                  : _initialAvatar(),
        );
      },
    );
  }

  Widget _buildFallbackAvatar() {
    return const AvatarWidget(
      imagePath:
          'assets/images/static_images/avatars/placeholder_avatar/placeholder_avatar_01.png',
    );
  }
}

class _DropdownItemWrapper extends StatelessWidget {
  const _DropdownItemWrapper({required this.child});
  final Widget child;
  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        border: BorderDirectional(
          bottom: BorderSide(
            color: _theme.colorScheme.outline,
          ),
        ),
      ),
      child: child,
    );
  }
}

class ChangePasswordDialog extends StatefulWidget {
  const ChangePasswordDialog({super.key});

  @override
  State<ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<ChangePasswordDialog> {
  final _formKey = GlobalKey<FormState>();
  final _oldPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final _authService = NewAuthService();

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  bool _oldPasswordVisible = false;
  bool _newPasswordVisible = false;
  bool _confirmPasswordVisible = false;

  @override
  void dispose() {
    _oldPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleChangePassword() async {
    // This now triggers validation on all fields before submitting.
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final response = await _authService.changePassword(
        oldPassword: _oldPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmPasswordController.text,
      );

      if (response['status'] == 'success') {
        setState(() {
          _successMessage =
              response['message'] ?? 'Password updated successfully!';
          _errorMessage = null;
        });
        Future.delayed(const Duration(seconds: 2), () {
          if (mounted) {
            Navigator.of(context).pop();
          }
        });
      } else {
        setState(() {
          _errorMessage = response['message'] ?? 'Failed to update password.';
          _successMessage = null;
        });
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'An unexpected error occurred.';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    if (_successMessage != null) {
      return Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 520),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 48),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_circle,
                    color: Colors.green.shade600, size: 60),
                const SizedBox(height: 20),
                Text(
                  'Success!',
                  style: theme.textTheme.titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  _successMessage!,
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      insetPadding: const EdgeInsets.all(16),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 520),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 34),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Change Password',
                style: theme.textTheme.headlineSmall
                    ?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 24),
              Form(
                key: _formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    TextFormField(
                      controller: _oldPasswordController,
                      obscureText: !_oldPasswordVisible,
                      // --- CHANGE IS HERE ---
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: InputDecoration(
                        labelText: 'Old Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_oldPasswordVisible
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(
                              () => _oldPasswordVisible = !_oldPasswordVisible),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter your old password';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _newPasswordController,
                      obscureText: !_newPasswordVisible,
                      // --- CHANGE IS HERE ---
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: InputDecoration(
                        labelText: 'New Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_newPasswordVisible
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(
                              () => _newPasswordVisible = !_newPasswordVisible),
                        ),
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'Please enter a new password';
                        }
                        if (value.length < 6) {
                          return 'Password must be at least 6 characters';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: _confirmPasswordController,
                      obscureText: !_confirmPasswordVisible,
                      // --- CHANGE IS HERE ---
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                      decoration: InputDecoration(
                        labelText: 'Confirm New Password',
                        border: const OutlineInputBorder(),
                        suffixIcon: IconButton(
                          icon: Icon(_confirmPasswordVisible
                              ? Icons.visibility_off
                              : Icons.visibility),
                          onPressed: () => setState(() =>
                              _confirmPasswordVisible =
                                  !_confirmPasswordVisible),
                        ),
                      ),
                      validator: (value) {
                        if (value != _newPasswordController.text) {
                          return 'Passwords do not match';
                        }
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              if (_errorMessage != null)
                Padding(
                  padding: const EdgeInsets.only(top: 16.0),
                  child: Center(
                    child: Text(
                      _errorMessage!,
                      style: TextStyle(color: theme.colorScheme.error),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              const SizedBox(height: 24),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed:
                        _isLoading ? null : () => Navigator.of(context).pop(),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  ElevatedButton(
                    onPressed: _isLoading ? null : _handleChangePassword,
                    style: ElevatedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 24, vertical: 12),
                    ),
                    child: _isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                                strokeWidth: 2, color: Colors.white),
                          )
                        : const Text('Update'),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}