import 'package:flutter/material.dart';
import 'daily_log_page.dart';
import 'monthly_logs_page.dart';
import 'leave_form_page.dart';

class AttendancePage extends StatefulWidget {
  const AttendancePage({super.key});

  @override
  State<AttendancePage> createState() => _AttendancePageState();
}

class _AttendancePageState extends State<AttendancePage> {
  String _selectedTab = 'Daily Log';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          _buildHeader(theme),
          Expanded(
            child: _buildContent(),
          ),
        ],
      ),
    );
  }

  Widget _buildHeader(ThemeData theme) {
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: isMobile ? 16 : 24,
        vertical: isMobile ? 12 : 20,
      ),
      color: theme.colorScheme.primaryContainer,
      child: isMobile ? _buildMobileHeader(theme) : _buildDesktopHeader(theme),
    );
  }

  Widget _buildMobileHeader(ThemeData theme) {
    return Row(
      children: [
        // Daily Log button - NOW VISIBLE
        _buildIconButton(
          icon: Icons.calendar_today,
          label: 'Daily Log',
          theme: theme,
        ),
        const SizedBox(width: 8),
        // Monthly Logs button
        _buildIconButton(
          icon: Icons.calendar_month,
          label: 'Monthly Logs',
          theme: theme,
        ),
        const SizedBox(width: 8),
        // Leave Form button
        _buildIconButton(
          icon: Icons.description,
          label: 'Leave Form',
          theme: theme,
        ),
        // Large title - CENTERED
        Expanded(
          child: Center(
            child: Text(
              _selectedTab == 'Monthly Logs' ? 'Monthly Log' : _selectedTab == 'Daily Log' ? 'User Daily' : _selectedTab,
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: theme.colorScheme.primary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDesktopHeader(ThemeData theme) {
    // Fixed return statement
    return Center(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Large title - changed to "User Daily"
          Text(
            'User Daily',
            style: TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(width: 24),
          // Tab buttons
          _buildOutlinedTabButton('Monthly Logs', theme),
          const SizedBox(width: 12),
          _buildOutlinedTabButton('Leave Form', theme),
        ],
      ),
    );
  }

  Widget _buildIconButton({
    required IconData icon,
    required String label,
    required ThemeData theme,
  }) {
    final isSelected = _selectedTab == label;
    final primaryColor = theme.colorScheme.primary;
    
    return InkWell(
      onTap: () => setState(() => _selectedTab = label),
      borderRadius: BorderRadius.circular(50),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: isSelected ? primaryColor : theme.colorScheme.primaryContainer,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
          border: Border.all(
            color: isSelected ? primaryColor : Colors.grey.shade300,
            width: 1,
          ),
        ),
        child: Icon(
          icon,
          color: isSelected ? Colors.white : primaryColor,
          size: 24,
        ),
      ),
    );
  }

  Widget _buildOutlinedTabButton(String label, ThemeData theme) {
    return InkWell(
      onTap: () => setState(() => _selectedTab = label),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(
          color: theme.colorScheme.primaryContainer,
          border: Border.all(
            color: theme.colorScheme.primary,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: theme.colorScheme.primary,
            fontSize: 16,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildContent() {
    switch (_selectedTab) {
      case 'Daily Log':
        return const DailyLogPage();
      case 'Monthly Logs':
        return const MonthlyLogsPage();
      case 'Leave Form':
        return const LeaveFormPage();
      default:
        return const DailyLogPage();
    }
  }
}
