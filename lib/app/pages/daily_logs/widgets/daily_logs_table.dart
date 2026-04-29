import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:purta_i_net/app/providers/daily_logs_provider.dart';
import 'package:purta_i_net/app/core/theme/_app_colors.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'dailylog_map_modal.dart';

class DailyLogsTable extends StatelessWidget {
  const DailyLogsTable({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<DailyLogsProvider>();

    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.logs.isEmpty && !provider.isLoading) {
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

    return Card(
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: SingleChildScrollView(
                scrollDirection: Axis.vertical,
                child: DataTable(
                  headingRowColor: WidgetStateProperty.all(theme.colorScheme.primaryContainer.withOpacity(0.3)),
                  dataRowMaxHeight: 80,
                  columns: const [
                    DataColumn(label: Text('Employee Name')),
                    DataColumn(label: Text('Project Name')),
                    DataColumn(label: Text('Work Type')),
                    DataColumn(label: Text('Start/End Loc')),
                    DataColumn(label: Text('Start/End Time')),
                    DataColumn(label: Text('Duration')),
                    DataColumn(label: Text('Planned For Work')),
                    DataColumn(label: Text('Work Completed')),
                    DataColumn(label: Text('Next Day Plan')),
                    DataColumn(label: Text('Actions')),
                  ],
                  rows: provider.logs.map((log) {
                    return DataRow(
                      cells: [
                        DataCell(Text(log['employee_name'] ?? log['emp_name'] ?? 'N/A')),
                        DataCell(Text(log['project_name'] ?? 'N/A')),
                        DataCell(Text(log['worktype_name'] ?? 'N/A')),
                        DataCell(_buildLocationCell(log, theme, context)),
                        DataCell(_buildTimeCell(log)),
                        DataCell(Text(log['working_hours'] ?? log['att_payable'] ?? 'N/A')),
                        DataCell(Container(width: 150, child: Text(log['assigned_task'] ?? 'N/A', maxLines: 2, overflow: TextOverflow.ellipsis))),
                        DataCell(Container(width: 150, child: Text(log['my_work'] ?? 'N/A', maxLines: 2, overflow: TextOverflow.ellipsis))),
                        DataCell(Container(width: 150, child: Text(log['next_day_plan'] ?? 'N/A', maxLines: 2, overflow: TextOverflow.ellipsis))),
                        DataCell(_buildActionsCell(log, context, provider)),
                      ],
                    );
                  }).toList(),
                ),
              ),
            ),
          ),
          // Pagination Footer
          _buildPaginationFooter(theme, provider),
        ],
      ),
    );
  }

  Widget _buildLocationCell(Map<String, dynamic> log, ThemeData theme, BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          icon: Icon(Icons.location_on, color: theme.colorScheme.primary, size: 20),
          onPressed: () {
            showDialog(
              context: context,
              builder: (ctx) => DailylogMapModal(
                title: 'Start Location',
                locationString: log['start_location'],
              ),
            );
          },
          tooltip: 'Start Location',
        ),
        if (log['end_location'] != null)
          IconButton(
            icon: const Icon(Icons.location_on, color: Colors.red, size: 20),
            onPressed: () {
              showDialog(
                context: context,
                builder: (ctx) => DailylogMapModal(
                  title: 'End Location',
                  locationString: log['end_location'],
                ),
              );
            },
            tooltip: 'End Location',
          ),
      ],
    );
  }

  Widget _buildTimeCell(Map<String, dynamic> log) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(Icons.login, size: 14, color: Colors.green),
            const SizedBox(width: 4),
            Text(log['start_date_time'] ?? log['start_time'] ?? 'N/A', style: const TextStyle(fontSize: 11)),
          ],
        ),
        if (log['end_date_time'] != null || log['end_time'] != null)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.logout, size: 14, color: Colors.red),
              const SizedBox(width: 4),
              Text(log['end_date_time'] ?? log['end_time'] ?? 'N/A', style: const TextStyle(fontSize: 11)),
            ],
          ),
      ],
    );
  }

  Widget _buildActionsCell(Map<String, dynamic> log, BuildContext context, DailyLogsProvider provider) {
    return PopupMenuButton<String>(
      icon: const Icon(Icons.more_vert),
      onSelected: (val) async {
        if (val == 'delete') {
          final confirm = await showDialog<bool>(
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
          
          if (confirm == true) {
            final res = await provider.removeLog(log['code']);
            if (res['success']) {
              ToastHelper.showSuccess(context, res['message']);
            } else {
              ToastHelper.showError(context, res['message']);
            }
          }
        }
      },
      itemBuilder: (ctx) => [
        const PopupMenuItem(value: 'view', child: Text('View Details')),
        const PopupMenuItem(value: 'edit', child: Text('Edit Log')),
        const PopupMenuItem(
          value: 'delete', 
          child: Text('Delete', style: TextStyle(color: Colors.red)),
        ),
      ],
    );
  }

  Widget _buildPaginationFooter(ThemeData theme, DailyLogsProvider provider) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant.withOpacity(0.5))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'Showing ${provider.logs.length} of ${provider.totalCount} entries',
            style: theme.textTheme.bodySmall,
          ),
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.chevron_left),
                onPressed: provider.currentPage > 1 ? () => provider.setCurrentPage(provider.currentPage - 1) : null,
              ),
              Text('Page ${provider.currentPage} of ${provider.totalPages}'),
              IconButton(
                icon: const Icon(Icons.chevron_right),
                onPressed: provider.currentPage < provider.totalPages ? () => provider.setCurrentPage(provider.currentPage + 1) : null,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
