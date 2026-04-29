import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/daily_logs_provider.dart';
import 'package:purta_i_net/app/core/theme/_app_colors.dart';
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


class DailyLogsGrid extends StatelessWidget {
  final List<Map<String, dynamic>> logs;

  const DailyLogsGrid({super.key, required this.logs});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return GridView.builder(
      padding: const EdgeInsets.all(12),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisExtent: 180, // Height for compact 2-col cards
        crossAxisSpacing: 10,
        mainAxisSpacing: 10,
      ),
      itemCount: logs.length,
      itemBuilder: (context, index) {
        final log = logs[index];
        return _buildLogCard(context, theme, log);
      },
    );
  }

  Widget _buildLogCard(BuildContext context, ThemeData theme, Map<String, dynamic> log) {
    bool isApproved = log['is_approved'] == 'yes';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25), // More rounded as per wireframe
        border: Border.all(color: Colors.black12, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.04),
            blurRadius: 6,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Top Row: Menu (Left) and Employee Name (Right)
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Transform.translate(
                offset: const Offset(-12, -8), // Move menu icon to far left corner
                child: PopupMenuButton<String>(
                  onSelected: (val) {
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
                  icon: const Icon(Icons.more_vert, size: 16, color: Colors.black54),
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
              ),
              Expanded(
                child: Transform.translate(
                  offset: const Offset(-20, 0), // Move name left to close gap
                  child: Padding(
                    padding: const EdgeInsets.only(top: 0, right: 8),
                    child: Text(
                      log['employee_name'] ?? log['emp_name'] ?? 'N/A',
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                        color: Colors.black87,
                      ),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ),
              ),
            ],
          ),
          
          const Spacer(),
          
          // Center: Start & End Times
          _buildCompactInfoRow(Icons.login_rounded, 'Start', _formatTimeOnly(log['start_date_time'] ?? log['start_time']), Colors.green),
          const SizedBox(height: 6),
          _buildCompactInfoRow(Icons.logout_rounded, 'End', _formatTimeOnly(log['end_date_time'] ?? log['end_time']), Colors.red),
          
          const Spacer(),
          
          // Bottom Row: Shift and Attendance Type
          Row(
            children: [
              Expanded(
                child: Text(
                  log['shift_name'] ?? 'Shift',
                  style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: Colors.black54),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 4),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  log['attendance_type'] ?? 'Present',
                  style: const TextStyle(color: Colors.green, fontWeight: FontWeight.bold, fontSize: 10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  String _formatTimeOnly(String? dt) {
    if (dt == null || dt == 'N/A' || dt.isEmpty) return 'N/A';
    if (dt.contains(' ')) {
      final parts = dt.split(' ');
      if (parts.length > 1) {
        final timePart = parts[1];
        if (timePart.contains(':')) {
          final tParts = timePart.split(':');
          if (tParts.length >= 2) return "${tParts[0]}:${tParts[1]}";
        }
        return timePart;
      }
    }
    return dt;
  }

  Widget _buildCompactInfoRow(IconData icon, String label, String value, Color color) {
    return Row(
      children: [
        Icon(icon, size: 12, color: color),
        const SizedBox(width: 4),
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
        const Spacer(),
        Text(value, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 11)),
      ],
    );
  }

  Widget _buildModernStatusBadge(bool isApproved) {
    final color = isApproved ? Colors.green : Colors.orange;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        isApproved ? 'Approved' : 'Unapproved',
        style: TextStyle(fontSize: 9, fontWeight: FontWeight.bold, color: color),
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String text, ThemeData theme) {
    return Row(
      children: [
        Icon(icon, size: 16, color: theme.primaryColor.withOpacity(0.6)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            text,
            style: theme.textTheme.bodySmall?.copyWith(fontSize: 12),
            overflow: TextOverflow.ellipsis,
          ),
        ),
      ],
    );
  }

  Widget _buildTimeItem(IconData icon, String label, String time, Color color) {
    final timeOnly = time.contains(' ') ? time.split(' ').last : time;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 9, color: Colors.grey, fontWeight: FontWeight.bold)),
        const SizedBox(height: 2),
        Row(
          children: [
            Icon(icon, size: 12, color: color),
            const SizedBox(width: 4),
            Text(timeOnly, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold)),
          ],
        ),
      ],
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
