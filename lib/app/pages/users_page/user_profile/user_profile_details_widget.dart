// 🐦 Flutter imports:
import 'package:flutter/material.dart';

// 🌎 Project imports:
import '../../../../generated/l10n.dart' as l;
import '../../../core/helpers/fuctions/_get_image.dart';

class UserProfileDetailsWidget extends StatelessWidget {
  const UserProfileDetailsWidget({
    super.key,
    required double padding,
    required this.theme,
    required this.textTheme,
    this.profileData,
  }) : _padding = padding;

  final double _padding;
  final ThemeData theme;
  final TextTheme textTheme;
  final Map<String, dynamic>? profileData;

  Widget _buildProfileDetailRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.all(_padding),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: textTheme.bodyLarge,
              overflow: TextOverflow.ellipsis,
              maxLines: 1,
            ),
          ),
          Expanded(
            flex: 4,
            child: Row(
              children: [
                Text(
                  ':',
                  style: textTheme.bodyMedium,
                ),
                const SizedBox(width: 8.0),
                Flexible(
                  child: Text(
                    value,
                    overflow: TextOverflow.ellipsis,
                    maxLines: 1,
                    style: textTheme.bodyLarge,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final lang = l.S.of(context);
    
    // Extract data from API response
    final userEmail = profileData?['user_email'] ?? 'Not available';
    final userId = profileData?['user_id'] ?? 'Not available';
    final employeeCode = profileData?['Content']?['employee_code'] ?? 'Not available';
    final currentCompany = profileData?['current_company'] ?? 'Not available';
    final authLevel = profileData?['auth_level'] ?? 'Not available';
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          height: 178,
          width: MediaQuery.of(context).size.width,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                Colors.deepPurple.shade400,
                Colors.deepPurple.shade700,
              ],
            ),
            borderRadius: const BorderRadius.only(
              topRight: Radius.circular(20.0),
              topLeft: Radius.circular(20.0),
            ),
          ),
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.business,
                  size: 48,
                  color: Colors.white.withOpacity(0.9),
                ),
                const SizedBox(height: 8),
                Text(
                  currentCompany,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 70),
        Padding(
          padding: EdgeInsets.all(_padding),
          child: Container(
            decoration: BoxDecoration(
              color: theme.colorScheme.primaryContainer,
              borderRadius: BorderRadius.circular(8.0),
              border: Border.all(
                color: theme.colorScheme.outline,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildProfileDetailRow('User ID', userId),
                Divider(
                  color: theme.colorScheme.outline,
                  height: 0.0,
                ),
                _buildProfileDetailRow('Employee Code', employeeCode),
                Divider(
                  color: theme.colorScheme.outline,
                  height: 0.0,
                ),
                _buildProfileDetailRow(lang.email, userEmail),
                Divider(
                  color: theme.colorScheme.outline,
                  height: 0.0,
                ),
                _buildProfileDetailRow('Auth Level', authLevel),
                Divider(
                  color: theme.colorScheme.outline,
                  height: 0.0,
                ),
                _buildProfileDetailRow('Company', currentCompany),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
