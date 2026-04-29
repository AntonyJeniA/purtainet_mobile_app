// lib/app/pages/authentication/reset_password_view.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:feather_icons/feather_icons.dart';

// Ensure these import paths match your project structure
import '../../../allemailsfunctions.dart';
import '../../../generated/l10n.dart' as l;
import '../../widgets/widgets.dart';

// <<< --- CHANGE 1: THE WIDGET ONLY ACCEPTS TOKEN NOW --- >>>
class ResetPasswordView extends StatefulWidget {
  final String? token;

  const ResetPasswordView({super.key, required this.token});

  @override
  State<ResetPasswordView> createState() => _ResetPasswordViewState();
}

class _ResetPasswordViewState extends State<ResetPasswordView> {
  final _formKey = GlobalKey<FormState>();
  // <<< --- CHANGE 2: ADD THE EMAIL CONTROLLER BACK IN --- >>>
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  bool _isPasswordVisible = false;
  bool _isConfirmPasswordVisible = false;

  @override
  void initState() {
    super.initState();
    // <<< --- CHANGE 3: WE ONLY VALIDATE THAT THE TOKEN EXISTS --- >>>
    if (widget.token == null || widget.token!.isEmpty) {
      _errorMessage =
          'Invalid or missing reset token. Please request a new link.';
    }
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleResetPassword() async {
    if (widget.token == null) return;
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      // <<< --- CHANGE 4: GET THE EMAIL FROM THE TEXT CONTROLLER --- >>>
      final response = await _authService.resetPassword(
        email: _emailController.text.trim(),
        token: widget.token!,
        newPassword: _passwordController.text.trim(),
      );

      if (mounted) {
        if (response['success'] == true) {
          setState(() {
            _successMessage =
                response['message'] ?? 'Password has been reset successfully!';
          });
        } else {
          setState(() {
            _errorMessage = response['message'] ??
                'An error occurred. The email might be incorrect or the link expired.';
          });
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'An unexpected error occurred. Please try again.';
        });
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 400),
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: _successMessage != null
                ? _buildSuccessView(context)
                : _buildForm(context),
          ),
        ),
      ),
    );
  }

  Widget _buildForm(BuildContext context) {
    final lang = l.S.of(context);
    final theme = Theme.of(context);

    return Form(
      key: _formKey,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const CompanyHeaderWidget(),
          const SizedBox(height: 32),
          Text(
            "Reset Password",
            style: theme.textTheme.headlineSmall
                ?.copyWith(fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            "Enter your account's email and your new password.",
            style: theme.textTheme.bodyLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          if (widget.token == null || widget.token!.isEmpty)
            Padding(
              padding: const EdgeInsets.only(bottom: 16.0),
              child: Text(
                _errorMessage ??
                    "Invalid Token. Please request a new reset link from the sign-in page.",
                style: TextStyle(color: theme.colorScheme.error, fontSize: 16),
                textAlign: TextAlign.center,
              ),
            )
          else ...[
            // <<< --- CHANGE 5: ADD THE EMAIL INPUT FIELD TO THE UI --- >>>
            TextFieldLabelWrapper(
              labelText: lang.email,
              inputField: TextFormField(
                controller: _emailController,
                decoration:
                    InputDecoration(hintText: lang.enterYourEmailAddress),
                keyboardType: TextInputType.emailAddress,
                validator: (value) {
                  if (value == null || value.trim().isEmpty)
                    return 'Please enter your email';
                  final emailRegex =
                      RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                  if (!emailRegex.hasMatch(value.trim()))
                    return 'Please enter a valid email address';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 20),
            TextFieldLabelWrapper(
              labelText: "New Password",
              inputField: TextFormField(
                controller: _passwordController,
                obscureText: !_isPasswordVisible,
                decoration: InputDecoration(
                  hintText: "Enter your new password",
                  suffixIcon: IconButton(
                    onPressed: () => setState(
                        () => _isPasswordVisible = !_isPasswordVisible),
                    icon: Icon(_isPasswordVisible
                        ? FeatherIcons.eye
                        : FeatherIcons.eyeOff),
                  ),
                ),
                validator: (value) {
                  if (value == null || value.isEmpty)
                    return 'Please enter a password';
                  if (value.length < 8)
                    return 'Password must be at least 8 characters long';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 20),
            TextFieldLabelWrapper(
              labelText: "Confirm New Password",
              inputField: TextFormField(
                controller: _confirmPasswordController,
                obscureText: !_isConfirmPasswordVisible,
                decoration: InputDecoration(
                  hintText: "Confirm your new password",
                  suffixIcon: IconButton(
                    onPressed: () => setState(() =>
                        _isConfirmPasswordVisible = !_isConfirmPasswordVisible),
                    icon: Icon(_isConfirmPasswordVisible
                        ? FeatherIcons.eye
                        : FeatherIcons.eyeOff),
                  ),
                ),
                validator: (value) {
                  if (value != _passwordController.text)
                    return 'Passwords do not match';
                  return null;
                },
              ),
            ),
            const SizedBox(height: 24),
            if (_errorMessage != null)
              Padding(
                padding: const EdgeInsets.only(bottom: 16.0),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                  textAlign: TextAlign.center,
                ),
              ),
            SizedBox(
              height: 48,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _handleResetPassword,
                child: _isLoading
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                    : const Text("Reset Password"),
              ),
            ),
          ],
          const SizedBox(height: 24),
          TextButton(
              onPressed: () => context.go('/authentication/signin'),
              child: const Text("Back to Sign In")),
        ],
      ),
    );
  }

  Widget _buildSuccessView(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Icon(Icons.check_circle_outline, color: Colors.green, size: 80),
        const SizedBox(height: 24),
        Text(
          "Success!",
          style: theme.textTheme.headlineSmall
              ?.copyWith(fontWeight: FontWeight.bold),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 10),
        Text(
          _successMessage!,
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        SizedBox(
          height: 48,
          child: ElevatedButton(
            onPressed: () => context.go('/authentication/signin'),
            child: const Text("Back to Sign In"),
          ),
        )
      ],
    );
  }
}
