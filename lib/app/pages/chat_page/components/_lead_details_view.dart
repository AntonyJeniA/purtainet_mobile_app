part of '../chat_view.dart';

class LeadDetailsView extends StatelessWidget {
  final UserModel lead;
  const LeadDetailsView({super.key, required this.lead});

  @override
  Widget build(BuildContext context) {
    // On mobile, this will be a full screen with a back button.
    // On desktop, it's just the content.
    final bool isMobile = _isMobileOrTablet(context);

    final content = ShadowContainer(
      showHeader: false,
      child: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          // Header with Avatar and Name
          Row(
            children: [
              AvatarWidget(
                imagePath: lead.influencerImage,
                size: const Size.square(60),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  lead.influencerName,
                  style: Theme.of(context)
                      .textTheme
                      .headlineSmall
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
          const Divider(height: 32),

          // Details Section
          _buildDetailRow(
            context,
            icon: Icons.email_outlined,
            title: "Email",
            subtitle: lead.email ?? 'Not provided',
          ),
          _buildDetailRow(
            context,
            icon: Icons.phone_outlined,
            title: "Phone Number",
            subtitle: lead.phoneNumber ?? 'Not provided',
          ),
          _buildDetailRow(
            context,
            icon: Icons.business_outlined,
            title: "Company Name",
            subtitle: lead.companyName ?? 'Not provided',
          ),
        ],
      ),
    );

    if (isMobile) {
      return Scaffold(
        appBar: AppBar(
          title: Text(lead.influencerName),
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: content,
        ),
      );
    }

    return content;
  }

  // Helper widget for a detail row
  Widget _buildDetailRow(BuildContext context,
      {required IconData icon,
      required String title,
      required String subtitle}) {
    final theme = Theme.of(context);
    return ListTile(
      leading: Icon(icon, color: theme.colorScheme.primary),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
      subtitle: Text(subtitle, style: theme.textTheme.bodyLarge),
      contentPadding: EdgeInsets.zero,
    );
  }

  // Helper function to check screen size
  bool _isMobileOrTablet(BuildContext context) {
    return rf.ResponsiveValue<bool>(
      context,
      conditionalValues: const [
        rf.Condition.between(start: 0, end: 1023, value: true)
      ],
      defaultValue: false,
    ).value;
  }
}
