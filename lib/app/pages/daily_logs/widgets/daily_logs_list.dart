import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/daily_logs_provider.dart';
import 'package:purta_i_net/app/core/theme/_app_colors.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/pages/daily_logs/widgets/dailylog_map_modal.dart';
import 'package:purta_i_net/app/pages/daily_logs/view_daily_log_page.dart';
import 'package:purta_i_net/app/providers/view_daily_log_provider.dart';
import 'package:purta_i_net/app/pages/daily_logs/additional_log_page.dart';
import 'package:purta_i_net/app/providers/additional_log_provider.dart';
import 'package:purta_i_net/app/pages/daily_logs/work_done_page.dart';
import 'package:purta_i_net/app/providers/work_done_provider.dart';
import 'package:purta_i_net/app/pages/daily_logs/stocks_page.dart';
import 'package:purta_i_net/app/providers/stocks_provider.dart';
import 'package:purta_i_net/app/pages/daily_logs/location_page.dart';
import 'package:purta_i_net/app/providers/location_provider.dart';
import 'package:purta_i_net/app/pages/daily_logs/travel_page.dart';
import 'package:purta_i_net/app/providers/travel_provider.dart';


class DailyLogsList extends StatelessWidget {
  const DailyLogsList({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<DailyLogsProvider>();

    if (provider.isLoading && provider.logs.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.logs.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.assignment_late_outlined, size: 64, color: theme.disabledColor),
            const SizedBox(height: 16),
            Text('No daily logs found', style: theme.textTheme.titleMedium),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: () => provider.fetchLogs(refresh: true),
              child: const Text('Reload'),
            ),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(12),
      itemCount: provider.logs.length,
      itemBuilder: (context, index) {
        final log = provider.logs[index];
        return _buildLogCard(context, theme, log, provider);
      },
    );
  }

  Widget _buildLogCard(BuildContext context, ThemeData theme, Map<String, dynamic> log, DailyLogsProvider provider) {
    const Color brandGreen = Color(0xFF1B5E20); // Dark green from wireframe

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.black54, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 5,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Employee Name and Attendance Type
          Padding(
            padding: const EdgeInsets.all(12.0),
            child: Row(
              children: [
                // Employee Name
                Expanded(
                  child: Row(
                    children: [
                      Icon(Icons.person_outline_rounded, size: 18, color: theme.primaryColor),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          log['employee_name'] ?? log['emp_name'] ?? 'N/A',
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ),
                // Menu
                const SizedBox(width: 4),
                PopupMenuButton<String>(
                  onSelected: (val) async {
                    if (val == 'view') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => ViewDailyLogProvider(),
                            child: ViewDailyLogPage(
                              logCode: log['code'] ?? '',
                            ),
                          ),
                        ),
                      );
                    } else if (val == 'additional') {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => AdditionalLogProvider(),
                            child: AdditionalLogPage(logCode: log['code'] ?? ''),
                          ),
                        ),
                      );
                    } else if (val == 'workdone') {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => WorkDoneProvider(),
                            child: WorkDonePage(logCode: log['code'] ?? ''),
                          ),
                        ),
                      );
                    } else if (val == 'stocks') {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => StocksProvider(),
                            child: StocksPage(logCode: log['code'] ?? ''),
                          ),
                        ),
                      );
                    } else if (val == 'location') {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => LocationProvider(),
                            child: LocationPage(logCode: log['code'] ?? ''),
                          ),
                        ),
                      );
                    } else if (val == 'travels') {
                       Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => ChangeNotifierProvider(
                            create: (_) => TravelProvider(),
                            child: TravelPage(logCode: log['code'] ?? ''),
                          ),
                        ),
                      );
                    }
                  },
                  padding: EdgeInsets.zero,
                  icon: const Icon(Icons.more_vert, size: 22),
                  constraints: const BoxConstraints(minWidth: 180),
                  itemBuilder: (context) => [
                    _buildMenuItem(Icons.visibility_outlined, 'view', 'View'),
                    _buildMenuItem(Icons.add_circle_outline, 'additional', 'Additional'),
                    _buildMenuItem(Icons.work_outline, 'workdone', 'Workdone'),
                    _buildMenuItem(Icons.directions_bus_outlined, 'travels', 'Travels'),
                    _buildMenuItem(Icons.inventory_2_outlined, 'stocks', 'Stocks'),
                    _buildMenuItem(Icons.location_on_outlined, 'location', 'Location'),
                  ],
                ),
              ],
            ),
          ),
          
          // Time Bars Section
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                _buildTimeBarWithIcon(Icons.login_rounded, 'Start', log['start_date_time'] ?? log['start_time'], Colors.green),
                const SizedBox(height: 8),
                _buildTimeBarWithIcon(Icons.logout_rounded, 'End', log['end_date_time'] ?? log['end_time'], Colors.red),
              ],
            ),
          ),
          
          // Bottom Row
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
            child: Row(
              children: [
                Icon(Icons.schedule_rounded, size: 14, color: theme.hintColor),
                const SizedBox(width: 4),
                Text(
                  log['shift_name'] ?? 'Regular Shift',
                  style: theme.textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600, color: Colors.black54),
                ),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.green.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    log['attendance_type'] ?? 'Present',
                    style: const TextStyle(
                      color: Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeBarWithIcon(IconData icon, String label, String? time, Color color) {
    return Row(
      children: [
        Icon(icon, size: 16, color: color),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontSize: 11, color: Colors.grey, fontWeight: FontWeight.bold)),
        const Spacer(),
        Text(
          _formatDateTime(time),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ],
    );
  }

  Widget _buildTimeWithIcon(IconData icon, String label, String? time, Color color) {
    // Legacy helper if needed, but using _buildTimeBarWithIcon for new layout
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 14, color: color),
            const SizedBox(width: 4),
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 2),
        Text(
          _formatDateTime(time),
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13),
        ),
      ],
    );
  }

  String _formatDateTime(String? dt) {
    if (dt == null || dt == 'N/A' || dt.isEmpty) return 'N/A';
    return dt; // Show full string as per user request: 2025-12-29 08:50:46
  }

  Widget _buildStatusBadge(Map<String, dynamic> log) {
    bool isApproved = log['is_approved'] == 'yes';
    final color = isApproved ? Colors.green : Colors.orange;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity(0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        isApproved ? 'Approved' : 'Unapproved',
        style: TextStyle(
          fontSize: 11,
          fontWeight: FontWeight.bold,
          color: color,
        ),
      ),
    );
  }

  Widget _buildIconInfo(IconData icon, String label, String value, ThemeData theme) {
    return Expanded(
      child: Row(
        children: [
          Icon(icon, size: 16, color: theme.primaryColor.withOpacity(0.7)),
          const SizedBox(width: 6),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 10, color: theme.hintColor)),
                Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500), overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTimeSection(BuildContext context, String label, String time, String? location, Color color) {
    return InkWell(
      onTap: () {
        if (location != null) {
          showDialog(
            context: context,
            builder: (ctx) => DailylogMapModal(
              title: label,
              locationString: location,
            ),
          );
        }
      },
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 2),
          Row(
            children: [
              Icon(Icons.access_time, size: 12, color: color),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  time.split(' ').last, 
                  style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold),
                ),
              ),
              if (location != null)
                Icon(Icons.location_on, size: 14, color: color),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildExpandableContent(ThemeData theme, Map<String, dynamic> log) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: theme.colorScheme.primaryContainer.withOpacity(0.1),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (log['assigned_task'] != null) ...[
            const Text('Planned Task:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            Text(log['assigned_task'], style: const TextStyle(fontSize: 11)),
            const SizedBox(height: 8),
          ],
          if (log['my_work'] != null) ...[
            const Text('Work Completed:', style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold)),
            Text(log['my_work'], style: const TextStyle(fontSize: 11)),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return TextButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16, color: color),
      label: Text(label, style: TextStyle(fontSize: 12, color: color)),
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
        backgroundColor: color.withOpacity(0.05),
      ),
    );
  }

  Future<bool?> _showDeleteDialog(BuildContext context) {
    return showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Delete Log'),
        content: const Text('Are you sure you want to delete this log?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Cancel')),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true), 
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }


  PopupMenuItem<String> _buildMenuItem(IconData icon, String value, String text) {
    return PopupMenuItem(
      value: value,
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.black54),
          const SizedBox(width: 12),
          Text(text, style: const TextStyle(fontSize: 13)),
        ],
      ),
    );
  }
}
