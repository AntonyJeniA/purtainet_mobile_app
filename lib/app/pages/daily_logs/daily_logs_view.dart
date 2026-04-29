import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:responsive_framework/responsive_framework.dart' as rf;
import 'package:intl/intl.dart';
import 'package:purta_i_net/app/providers/daily_logs_provider.dart';
import 'package:purta_i_net/app/routes/app_routes.dart';
import 'widgets/daily_logs_filter_bar.dart';
import 'widgets/daily_logs_list.dart';
import 'widgets/daily_logs_grid.dart';

class DailyLogsView extends StatefulWidget {
  const DailyLogsView({super.key});

  @override
  State<DailyLogsView> createState() => _DailyLogsViewState();
}

class _DailyLogsViewState extends State<DailyLogsView> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = context.read<DailyLogsProvider>();
      provider.loadFilterOptions();
      provider.fetchLogs(refresh: true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = Provider.of<DailyLogsProvider>(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: Column(
        children: [
          DailyLogsFilterBar(
            onRefresh: () => provider.fetchLogs(refresh: true),
          ),
          Expanded(
            child: _buildBody(theme, provider),
          ),
        ],
      ),
      floatingActionButton: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // View Toggle FAB
          FloatingActionButton.small(
            heroTag: "view_toggle",
            onPressed: () => provider.setListView(!provider.isListView),
            backgroundColor: theme.colorScheme.secondaryContainer,
            child: Icon(
              provider.isListView ? Icons.grid_view_rounded : Icons.list,
              color: theme.colorScheme.onSecondaryContainer,
            ),
          ),
          const SizedBox(height: 12),
          // Add New FAB
          FloatingActionButton(
            heroTag: "add_log",
            onPressed: () async {
              final result = await AcnooAppRoutes.routerConfig.push('/daily-logs/new');
              if (result == true) {
                provider.fetchLogs(refresh: true);
              }
            },
            backgroundColor: theme.primaryColor,
            child: const Icon(Icons.add, color: Colors.white, size: 30),
          ),
        ],
      ),
    );
  }

  Widget _buildBody(ThemeData theme, DailyLogsProvider provider) {
    if (provider.isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (provider.errorMessage.isNotEmpty) {
      return _buildErrorView(theme, provider);
    }

    if (provider.logs.isEmpty) {
      return _buildErrorView(theme, provider);
    }

    return RefreshIndicator(
      onRefresh: () => provider.fetchLogs(refresh: true),
      child: provider.isListView
          ? const DailyLogsList()
          : DailyLogsGrid(logs: provider.logs),
    );
  }

  Widget _buildErrorView(ThemeData theme, DailyLogsProvider provider) {
    final hasError = provider.errorMessage.isNotEmpty;
    
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              hasError ? Icons.error_outline : Icons.info_outline,
              size: 64,
              color: hasError ? Colors.red : theme.disabledColor,
            ),
            const SizedBox(height: 16),
            Text(
              hasError ? 'Error Loading Logs' : 'No records found',
              style: theme.textTheme.titleMedium?.copyWith(
                color: hasError ? Colors.red : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              hasError ? provider.errorMessage : 'No daily logs found for the selected filters',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall,
            ),
            if (hasError) ...[  // Only show retry button for actual errors
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: () => provider.fetchLogs(refresh: true),
                child: const Text('Retry'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
