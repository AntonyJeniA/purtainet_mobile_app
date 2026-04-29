// 🐦 Flutter imports:
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

// 🌎 Project imports:
import '../../../../generated/l10n.dart' as l;
import '../../../widgets/file_input_field/_file_input_field.dart';
import '../../../../services/desktop_notification_service.dart';

class UserProfileUpdateWidget extends StatelessWidget {
  const UserProfileUpdateWidget({
    super.key,
    required this.textTheme,
    this.profileData,
  });

  final TextTheme textTheme;
  final Map<String, dynamic>? profileData;

  Widget _buildTextFormField({
    required String initialValue,
    required bool obscureText,
  }) {
    return TextFormField(
      initialValue: initialValue,
      obscureText: obscureText,
      decoration: const InputDecoration(),
    );
  }

  Widget _buildRow({
    required String label,
    required String initialValue,
    required bool obscureText,
  }) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          flex: 1,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: textTheme.bodyLarge,
          ),
        ),
        const SizedBox(width: 4),
        Flexible(
          flex: 2,
          child: _buildTextFormField(
            initialValue: initialValue,
            obscureText: obscureText,
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    
    // Extract data from profile
    final userEmail = profileData?['user_email'] ?? 'admin@admin.com';
    final userId = profileData?['user_id'] ?? 'Admin';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildRow(
          label: lang.name,
          initialValue: userId,
          obscureText: false,
        ),
        const SizedBox(height: 16),
        _buildRow(
          label: lang.email,
          initialValue: userEmail,
          obscureText: false,
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Flexible(
              flex: 1,
              child: Text(
                lang.profilePicture,
                //'Profile Picture',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: textTheme.bodyLarge,
              ),
            ),
            const SizedBox(width: 4),
            const Flexible(
              flex: 2,
              child: AcnooFileInputField(
                decoration: InputDecoration(contentPadding: EdgeInsets.all(10)),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        _buildRow(
          //label: 'Current Password',
          label: lang.currentPassword,
          initialValue: '123456',
          obscureText: true,
        ),
        const SizedBox(height: 16),
        _buildRow(
          //label: 'New Password',
          label: lang.newPassword,
          initialValue: '123456',
          obscureText: true,
        ),
        const SizedBox(height: 16),
        _buildRow(
          //label: 'Confirm Password',
          label: lang.confirmPassword,
          initialValue: '123456',
          obscureText: true,
        ),
        const SizedBox(height: 34),
        ElevatedButton.icon(
          label: Text(
            lang.saveChanges,
            //'Save Changes',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          style: ElevatedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 12),
          ),
          onPressed: () {},
        ),
        if (kIsWeb) ...[
          const SizedBox(height: 16),
          ElevatedButton.icon(
            onPressed: () async {
              try {
                final granted = await DesktopNotificationService.instance.requestPermission();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(granted
                          ? 'Desktop notifications enabled!'
                          : 'Desktop notifications are blocked in your browser settings.'),
                      backgroundColor: granted ? Colors.green : Colors.orange,
                      duration: const Duration(seconds: 4),
                    ),
                  );
                }
              } catch (e) {
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('Error requesting notifications: $e'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
              }
            },
            icon: const Icon(Icons.desktop_windows, size: 16),
            label: const Text('Enable Desktop Notifications'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.green,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      ],
    );
  }
}
