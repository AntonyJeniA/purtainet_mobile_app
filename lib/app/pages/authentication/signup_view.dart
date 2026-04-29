import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import 'package:feather_icons/feather_icons.dart';
import 'package:go_router/go_router.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;

import 'package:purta_i_net/allemailsfunctions.dart';
import '../../../generated/l10n.dart' as l;
import '../../core/helpers/fuctions/helper_functions.dart';
import '../../core/static/static.dart';
import '../../widgets/widgets.dart';
import '../../core/app_config/app_config.dart';
import '../../widgets/floating_label_field.dart';

class SignupView extends StatefulWidget {
  const SignupView({super.key});
  @override
  State<SignupView> createState() => _SignupViewState();
}

class _SignupViewState extends State<SignupView> {
  final _formKey = GlobalKey<FormState>();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();
  final AuthService _authService = AuthService();

  bool _isLoading = false;
  String? _errorMessage;
  bool _showPassword = false;
  bool _showConfirmPassword = false;

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    final response = await _authService.register(
      firstName: _firstNameController.text.trim(),
      lastName: _lastNameController.text.trim(),
      username: _usernameController.text.trim(),
      email: _emailController.text.trim(),
      password: _passwordController.text.trim(),
    );

    if (!mounted) return;

    if (response['success'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(response['message'] ??
              'Registration successful! Please sign in.'),
          backgroundColor: Colors.green,
        ),
      );
      context.go('/authentication/signin');
    } else {
      setState(() {
        _errorMessage = response['message'];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    final _theme = Theme.of(context);
    final _screenWidth = MediaQuery.sizeOf(context).width;
    final _desktopView = _screenWidth >= 1200;

    // <<< FULL CODE FOR THE BUTTON STYLE >>>
    final _ssoButtonStyle = OutlinedButton.styleFrom(
      side: BorderSide(
        color: _theme.colorScheme.outline,
      ),
      foregroundColor: _theme.colorScheme.onTertiary,
      padding: rf.ResponsiveValue<EdgeInsetsGeometry?>(
        context,
        conditionalValues: [
          const rf.Condition.between(
            start: 0,
            end: 576,
            value: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          ),
        ],
      ).value,
    );
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        backgroundColor: Theme.of(context).colorScheme.background,
        body: Row(
              children: [
                Flexible(
                  child: Container(
                    constraints: BoxConstraints(
                      minWidth: _desktopView ? (_screenWidth * 0.45) : _screenWidth,
                    ),
                    decoration: BoxDecoration(
                      color: _theme.colorScheme.primaryContainer,
                    ),
                    child: SafeArea(
                      child: Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 375),
                          child: SingleChildScrollView(
                            padding: const EdgeInsets.all(16),
                            child: Form(
                              key: _formKey,
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  Text(
                                    lang.signUp,
                                    style: _theme.textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                                  ),
                                  const SizedBox(height: 10),
                                  Text.rich(
                                    TextSpan(
                                      text: lang.alreadyHaveAnAccount,
                                      children: [
                                        TextSpan(
                                          text: lang.signIn,
                                          style: _theme.textTheme.labelLarge?.copyWith(color: _theme.colorScheme.primary),
                                          recognizer: TapGestureRecognizer()..onTap = () => context.push('/authentication/signin'),
                                        ),
                                      ],
                                    ),
                                    style: _theme.textTheme.labelLarge?.copyWith(color: _theme.checkboxTheme.side?.color),
                                  ),
                                  const SizedBox(height: 16),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: OutlinedButton.icon(
                                          onPressed: () {},
                                          label: Text(lang.useGoogle),
                                          icon: getImageType(AcnooStaticImage.googleIcon, height: 14, width: 14),
                                          style: _ssoButtonStyle,
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Flexible(
                                        child: OutlinedButton.icon(
                                          onPressed: () {},
                                          label: Text(lang.useApple),
                                          icon: getImageType(AcnooStaticImage.appleIcon, height: 14, width: 14),
                                          style: _ssoButtonStyle,
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 20),
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      Flexible(child: Container(height: 1, color: _theme.colorScheme.outline)),
                                      const SizedBox(width: 10),
                                      Text(lang.or, style: _theme.textTheme.bodyMedium?.copyWith()),
                                      const SizedBox(width: 10),
                                      Flexible(child: Container(height: 1, color: _theme.colorScheme.outline)),
                                    ],
                                  ),
                                  const SizedBox(height: 20),

                                  FloatingLabelField(
                                    controller: _firstNameController,
                                    label: 'First Name',
                                    hintText: 'Enter first name',
                                    animatedHints: const [
                                      'e.g. John',
                                      'e.g. Sarah',
                                      'e.g. Michael',
                                    ],
                                    prefixIcon: Icons.person_outline,
                                    helpText: 'Enter your first name',
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    validator: (value) => (value == null || value.trim().isEmpty) 
                                        ? 'Please enter your first name' 
                                        : null,
                                  ),
                                  const SizedBox(height: 20),
                                  FloatingLabelField(
                                    controller: _lastNameController,
                                    label: 'Last Name',
                                    hintText: 'Enter last name',
                                    animatedHints: const [
                                      'e.g. Smith',
                                      'e.g. Johnson',
                                      'e.g. Williams',
                                    ],
                                    prefixIcon: Icons.person_outline,
                                    helpText: 'Enter your last name',
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    validator: (value) => (value == null || value.trim().isEmpty) 
                                        ? 'Please enter your last name' 
                                        : null,
                                  ),
                                  const SizedBox(height: 20),
                                  FloatingLabelField(
                                    controller: _usernameController,
                                    label: 'Username (Phone Number)',
                                    hintText: 'Enter your phone number',
                                    animatedHints: const [
                                      'e.g. +1234567890',
                                      'e.g. 9876543210',
                                      'e.g. +44 1234 567890',
                                    ],
                                    prefixIcon: Icons.phone_outlined,
                                    helpText: 'Enter your phone number as username',
                                    keyboardType: TextInputType.phone,
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    validator: (value) => (value == null || value.trim().isEmpty) 
                                        ? 'Please enter a phone number' 
                                        : null,
                                  ),
                                  const SizedBox(height: 20),
                                  FloatingLabelField(
                                    controller: _emailController,
                                    label: lang.email,
                                    hintText: lang.enterEmailAddress,
                                    animatedHints: const [
                                      'e.g. john@example.com',
                                      'e.g. user@company.com',
                                      'e.g. admin@domain.com',
                                    ],
                                    prefixIcon: Icons.email_outlined,
                                    helpText: 'Enter a valid email address',
                                    keyboardType: TextInputType.emailAddress,
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    validator: (value) {
                                      if (value == null || value.trim().isEmpty) {
                                        return 'Please enter your email';
                                      }
                                      final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
                                      if (!emailRegex.hasMatch(value.trim())) {
                                        return 'Please enter a valid email address';
                                      }
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  FloatingLabelField(
                                    controller: _passwordController,
                                    label: lang.password,
                                    hintText: lang.enterYourPassword,
                                    animatedHints: const [
                                      'Min 8 characters',
                                      'Include letters & numbers',
                                      'Create strong password',
                                    ],
                                    prefixIcon: Icons.lock_outline,
                                    helpText: 'Password must be at least 8 characters with letters and numbers',
                                    obscureText: !_showPassword,
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _showPassword = !_showPassword),
                                      icon: Icon(_showPassword ? FeatherIcons.eye : FeatherIcons.eyeOff),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) return 'Please enter a password';
                                      if (value.length < 8) return 'Password must be at least 8 characters';
                                      if (!RegExp(r'[A-Za-z]').hasMatch(value)) return 'Password must contain a letter';
                                      if (!RegExp(r'[0-9]').hasMatch(value)) return 'Password must contain a number';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  FloatingLabelField(
                                    controller: _confirmPasswordController,
                                    label: 'Confirm Password',
                                    hintText: 'Enter your password again',
                                    animatedHints: const [
                                      'Re-enter password',
                                      'Confirm your password',
                                      'Type password again',
                                    ],
                                    prefixIcon: Icons.lock_outline,
                                    helpText: 'Re-enter your password to confirm',
                                    obscureText: !_showConfirmPassword,
                                    autovalidateMode: AutovalidateMode.onUserInteraction,
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _showConfirmPassword = !_showConfirmPassword),
                                      icon: Icon(_showConfirmPassword ? FeatherIcons.eye : FeatherIcons.eyeOff),
                                    ),
                                    validator: (value) {
                                      if (value == null || value.isEmpty) return 'Please confirm your password';
                                      if (value != _passwordController.text) return 'Passwords do not match';
                                      return null;
                                    },
                                  ),
                                  const SizedBox(height: 20),
                                  if (_errorMessage != null)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 16.0),
                                      child: Text(_errorMessage!, style: TextStyle(color: _theme.colorScheme.error)),
                                    ),
                                  SizedBox(
                                    width: double.maxFinite,
                                    child: ElevatedButton(
                                      onPressed: _isLoading ? null : _handleRegister,
                                      child: _isLoading
                                          ? const SizedBox(height: 20, width: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                                          : Text(lang.signUp),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                // Right side image (only show on desktop)
                if (_desktopView)
                  Flexible(
                    child: Container(
                      constraints: BoxConstraints(
                        minWidth: _screenWidth * 0.55,
                      ),
                      decoration: BoxDecoration(
                        color: _theme.colorScheme.tertiaryContainer,
                      ),
                      child: getImageType(
                        AcnooStaticImage.signUpCover,
                        fit: BoxFit.contain,
                        height: double.maxFinite,
                      ),
                    ),
                  ),
              ],
            ),
      ),
    );
  }
}
