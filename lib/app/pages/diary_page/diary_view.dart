import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/diary_provider.dart';
import '../../providers/profile_provider.dart';
import 'widgets/diary_filter_bar.dart';
import 'widgets/mobile_diary_view.dart';
import 'diary_add_view.dart';
import 'package:intl/intl.dart';

class DiaryView extends StatefulWidget {
  const DiaryView({super.key});

  @override
  State<DiaryView> createState() => _DiaryViewState();
}

class _DiaryViewState extends State<DiaryView> {
  DateTime _fromDate = DateTime(2025, 4, 1);
  DateTime _toDate = DateTime(2026, 3, 31);
  final DateFormat _df = DateFormat('yyyy-MM-dd');

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _loadData();
    });
  }

  Future<void> _loadData() async {
    if (!mounted) return;
    
    // Capture context dependencies before any async gap
    final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
    final profileProvider = Provider.of<ProfileProvider>(context, listen: false);

    // Fetch view settings
    if (profileProvider.userId != null) {
      await diaryProvider.fetchViewSettings(profileProvider.userId!);
      if (!mounted) return;
    }

    // Fetch current user's name for permission checking
    await diaryProvider.fetchCurrentUserName();
    if (!mounted) return;

    // Fetch details
    await diaryProvider.fetchDiaryDetails(
      fromDate: _df.format(_fromDate),
      toDate: _df.format(_toDate),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final diaryProvider = Provider.of<DiaryProvider>(context);
    final isMobile = MediaQuery.of(context).size.width < 600;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: isMobile ? null : AppBar(
        title: Text('Diary (${diaryProvider.totalCount})'),
      ),
      body: Column(
        children: [
          DiaryFilterBar(
            fromDate: _fromDate,
            toDate: _toDate,
            onFromDateChanged: (date) {
              setState(() => _fromDate = date);
              _loadData();
            },
            onToDateChanged: (date) {
              setState(() => _toDate = date);
              _loadData();
            },
            onRefresh: _loadData,
          ),
          Expanded(
            child: diaryProvider.isLoading
                ? const Center(child: CircularProgressIndicator())
                : diaryProvider.error != null
                    ? Center(child: Text('Error: ${diaryProvider.error}'))
                    : isMobile
                        ? MobileDiaryView(
                            diaryList: diaryProvider.diaryList,
                            isListView: diaryProvider.isListView,
                            onRefresh: _loadData,
                            onToggleView: (val) {
                                if (!mounted) return;
                                final diaryProvider = Provider.of<DiaryProvider>(context, listen: false);
                                final profileProvider = Provider.of<ProfileProvider>(context, listen: false);
                                diaryProvider.toggleView(profileProvider.userId ?? "", val);
                            },
                          )
                        : _buildDesktopTable(theme, diaryProvider.diaryList),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () async {
          final result = await Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => const DiaryAddView(),
            ),
          );

          if (result == true) {
            _loadData(); // Refresh list after adding new diary
          }
        },
        backgroundColor: theme.primaryColor,
        child: const Icon(Icons.add, color: Colors.white, size: 30),
      ),
    );
  }

  Widget _buildDesktopTable(ThemeData theme, List<dynamic> data) {
    return SingleChildScrollView(
      scrollDirection: Axis.vertical,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          headingRowColor: MaterialStateProperty.all(theme.primaryColor.withOpacity(0.1)),
          columns: const [
            DataColumn(label: Text('Slno')),
            DataColumn(label: Text('Subject')),
            DataColumn(label: Text('Tagged By')),
            DataColumn(label: Text('Tagged To')),
            DataColumn(label: Text('Created By')),
            DataColumn(label: Text('Created At')),
          ],
          rows: data.map((item) {
            return DataRow(cells: [
              DataCell(Text(item['slno']?.toString() ?? '')),
              DataCell(Text(item['subject']?.toString() ?? '')),
              DataCell(Text(item['names_shared_by']?.toString() ?? '')),
              DataCell(Text(item['names_shared_to']?.toString() ?? '')),
              DataCell(Text(item['created_by']?.toString() ?? '')),
              DataCell(Text(item['created_at']?.toString() ?? '')),
            ]);
          }).toList(),
        ),
      ),
    );
  }
}
