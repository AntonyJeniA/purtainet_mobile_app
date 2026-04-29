// lib/app/widgets/floating_label_field.dart

import 'dart:async';
import 'package:flutter/material.dart';

/// A custom text field with floating label, animated placeholder, and validation icons
class FloatingLabelField extends StatefulWidget {
  final TextEditingController controller;
  final String label;
  final String? hintText;
  final List<String>? animatedHints;
  final IconData? prefixIcon;
  final String? helpText;
  final String? Function(String?)? validator;
  final bool obscureText;
  final Widget? suffixIcon;
  final TextInputType? keyboardType;
  final AutovalidateMode? autovalidateMode;
  final bool showValidationIcon;
  final bool readOnly;
  final VoidCallback? onTap;

  const FloatingLabelField({
    super.key,
    required this.controller,
    required this.label,
    this.hintText,
    this.animatedHints,
    this.prefixIcon,
    this.helpText,
    this.validator,
    this.obscureText = false,
    this.suffixIcon,
    this.keyboardType,
    this.autovalidateMode,
    this.showValidationIcon = true,
    this.readOnly = false,
    this.onTap,
  });

  @override
  State<FloatingLabelField> createState() => _FloatingLabelFieldState();
}

class _FloatingLabelFieldState extends State<FloatingLabelField> {
  bool _isFocused = false;
  bool _isHovered = false;
  String? _errorText;
  final FocusNode _focusNode = FocusNode();
  Timer? _hintTimer;
  int _currentHintIndex = 0;
  String _currentHint = '';

  @override
  void initState() {
    super.initState();
    // Initialize with first animated hint or fallback to hintText
    if (widget.animatedHints != null && widget.animatedHints!.isNotEmpty) {
      _currentHint = widget.animatedHints![0];
      _startHintAnimation();
    } else {
      _currentHint = widget.hintText ?? '';
    }
    
    _focusNode.addListener(() {
      setState(() {
        _isFocused = _focusNode.hasFocus;
      });
    });
    
    // Listen to text changes to control animation
    widget.controller.addListener(() {
      _validateField();
      _handleTextChange();
    });
  }
  
  void _handleTextChange() {
    if (widget.animatedHints == null || widget.animatedHints!.isEmpty) {
      return;
    }
    
    if (widget.controller.text.isNotEmpty) {
      // Stop animation when user types
      _stopHintAnimation();
    } else {
      // Restart animation when field is cleared
      _startHintAnimation();
    }
  }

  void _startHintAnimation() {
    // Only start if not already running and field is empty
    if (_hintTimer != null || widget.controller.text.isNotEmpty) {
      return;
    }
    
    _hintTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      // Cycle placeholder when field is empty (regardless of focus)
      if (widget.controller.text.isEmpty && mounted) {
        setState(() {
          _currentHintIndex = (_currentHintIndex + 1) % widget.animatedHints!.length;
          _currentHint = widget.animatedHints![_currentHintIndex];
        });
      }
    });
  }
  
  void _stopHintAnimation() {
    if (_hintTimer != null) {
      _hintTimer!.cancel();
      _hintTimer = null;
      // Reset to first hint when stopping
      if (widget.animatedHints != null && widget.animatedHints!.isNotEmpty) {
        _currentHint = widget.animatedHints![0];
        _currentHintIndex = 0;
      }
    }
  }

  @override
  void dispose() {
    _hintTimer?.cancel();
    _focusNode.dispose();
    widget.controller.removeListener(_validateField);
    super.dispose();
  }

  void _validateField() {
    if (widget.validator != null) {
      setState(() {
        _errorText = widget.validator!(widget.controller.text);
      });
    }
  }

  bool get _isValid => widget.controller.text.isNotEmpty && _errorText == null;
  bool get _isInvalid => _errorText != null && _errorText!.isNotEmpty;
  bool get _showHelp => !_isInvalid && !_isValid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    // Calculate right padding based on what icons are shown
    double rightPadding = 16;
    if (widget.suffixIcon != null && widget.showValidationIcon) {
      rightPadding = 96; // Space for both password toggle and validation icon
    } else if (widget.suffixIcon != null) {
      rightPadding = 48; // Space for password toggle only
    } else if (widget.showValidationIcon) {
      rightPadding = 48; // Space for validation icon only
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        MouseRegion(
          onEnter: (_) => setState(() => _isHovered = true),
          onExit: (_) => setState(() => _isHovered = false),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Main input field
              TextFormField(
                controller: widget.controller,
                focusNode: _focusNode,
                obscureText: widget.obscureText,
                keyboardType: widget.keyboardType,
                autovalidateMode: widget.autovalidateMode,
                readOnly: widget.readOnly,
                onTap: widget.onTap,
                style: theme.textTheme.bodyMedium,
                decoration: InputDecoration(
                  labelText: widget.label,
                  hintText: _currentHint,
                  floatingLabelBehavior: FloatingLabelBehavior.always,
                  contentPadding: EdgeInsets.only(
                    left: widget.prefixIcon != null ? 48 : 16,
                    right: rightPadding,
                    top: 16,
                    bottom: 16,
                  ),
                  // Prefix icon
                  prefixIcon: widget.prefixIcon != null
                      ? Icon(
                          widget.prefixIcon,
                          size: 20,
                          color: _isFocused
                              ? theme.colorScheme.primary
                              : theme.colorScheme.onSurface.withOpacity(0.6),
                        )
                      : null,
                  prefixIconConstraints: const BoxConstraints(minWidth: 48),
                  // Suffix icon (for password visibility toggle)
                  suffixIcon: widget.suffixIcon,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.colorScheme.outline),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: _isInvalid
                          ? theme.colorScheme.error
                          : theme.colorScheme.outline,
                    ),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(
                      color: _isInvalid
                          ? theme.colorScheme.error
                          : theme.colorScheme.primary,
                      width: 2,
                    ),
                  ),
                  errorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.colorScheme.error),
                  ),
                  focusedErrorBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(8),
                    borderSide: BorderSide(color: theme.colorScheme.error, width: 2),
                  ),
                  errorStyle: const TextStyle(height: 0, fontSize: 0), // Hide Flutter's default error
                ),
                validator: (value) {
                  final error = widget.validator?.call(value);
                  // Update our error state when validator runs
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      setState(() {
                        _errorText = error;
                      });
                    }
                  });
                  return error;
                },
              ),

              // Validation/Help icon on the right (before password toggle)
              if (widget.showValidationIcon)
                Positioned(
                  right: widget.suffixIcon != null ? 52 : 12,
                  top: 0,
                  bottom: 0,
                  child: Align(
                    alignment: Alignment.center,
                    child: _buildValidationIcon(theme),
                  ),
                ),
            ],
          ),
        ),
        // Error message below field - always show if there's an error
        if (_errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6, left: 12),
            child: Text(
              _errorText!,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.error,
                fontSize: 12,
                height: 1.2,
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildValidationIcon(ThemeData theme) {
    if (_isValid) {
      // Green checkmark - no tooltip
      return const Icon(
        Icons.check_circle,
        color: Colors.green,
        size: 20,
      );
    } else if (_isInvalid) {
      // Red X with error tooltip (hover only)
      return Tooltip(
        message: _errorText ?? 'Invalid input',
        preferBelow: false,
        verticalOffset: 20,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: theme.colorScheme.errorContainer,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        textStyle: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onErrorContainer,
        ),
        child: Icon(
          Icons.cancel,
          color: theme.colorScheme.error,
          size: 20,
        ),
      );
    } else if (_showHelp && widget.helpText != null) {
      // Help icon with tooltip (works on hover for web, tap for mobile)
      return Tooltip(
        message: widget.helpText!,
        preferBelow: false,
        verticalOffset: 20,
        padding: const EdgeInsets.all(12),
        triggerMode: TooltipTriggerMode.tap,
        decoration: BoxDecoration(
          color: theme.colorScheme.surfaceVariant,
          borderRadius: BorderRadius.circular(8),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        textStyle: theme.textTheme.bodySmall?.copyWith(
          color: theme.colorScheme.onSurfaceVariant,
        ),
        child: Icon(
          Icons.help_outline,
          color: theme.colorScheme.onSurface.withOpacity(0.5),
          size: 20,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  void _showHelpDialog(ThemeData theme, String message, {required bool isError}) {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 300), // Limit width
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Icon
                  Icon(
                    isError ? Icons.error_outline : Icons.lightbulb_outline,
                    color: isError ? theme.colorScheme.error : Colors.amber,
                    size: 40,
                  ),
                  const SizedBox(height: 12),
                  // Title
                  Text(
                    isError ? 'Error' : widget.label,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 8),
                  // Message
                  Text(
                    message,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurface.withOpacity(0.7),
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 16),
                  // Button
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                        ),
                      ),
                      child: const Text('Got it'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
