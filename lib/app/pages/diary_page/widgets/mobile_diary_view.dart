import 'package:flutter/material.dart';
import 'mobile_diary_list_card.dart';
import 'mobile_diary_grid_item.dart';

class MobileDiaryView extends StatelessWidget {
  final List<dynamic> diaryList;
  final bool isListView;
  final Function(bool) onToggleView;
  final Future<void> Function() onRefresh;

  const MobileDiaryView({
    super.key,
    required this.diaryList,
    required this.isListView,
    required this.onToggleView,
    required this.onRefresh,
  });

  @override
  Widget build(BuildContext context) {
    if (diaryList.isEmpty) {
      return RefreshIndicator(
        onRefresh: onRefresh,
        child: ListView(
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.2),
            Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.search_off, size: 64, color: Colors.grey[300]),
                  const SizedBox(height: 16),
                  Text(
                    'No records found.....',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey[500],
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: onRefresh,
      child: isListView
          ? ListView.builder(
              padding: const EdgeInsets.all(8),
              itemCount: diaryList.length,
              itemBuilder: (context, index) {
                return MobileDiaryListCard(
                  item: diaryList[index],
                  onRefresh: onRefresh,
                );
              },
            )
          : GridView.builder(
              padding: const EdgeInsets.all(8),
              gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 2,
                crossAxisSpacing: 8,
                mainAxisSpacing: 8,
                childAspectRatio: 1.3,
              ),
              itemCount: diaryList.length,
              itemBuilder: (context, index) {
                return MobileDiaryGridItem(
                  item: diaryList[index],
                  onRefresh: onRefresh,
                );
              },
            ),
    );
  }
}
