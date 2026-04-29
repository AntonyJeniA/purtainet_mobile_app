import 'package:flutter/material.dart';
import 'mobile_contact_list_card.dart';
import 'mobile_contact_grid_item.dart';

class MobileContactView extends StatelessWidget {
  final List<dynamic> contactList;
  final bool isListView;
  final Future<void> Function() onRefresh;
  final int totalCount;
  final Function(bool) onToggleView;

  const MobileContactView({
    super.key,
    required this.contactList,
    required this.isListView,
    required this.onRefresh,
    required this.totalCount,
    required this.onToggleView,
  });

  @override
  Widget build(BuildContext context) {
    if (contactList.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.person_off_outlined, size: 64, color: Colors.grey[300]),
            const SizedBox(height: 16),
            Text(
              "No records found\nPlease create New records",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: Colors.grey[500],
                fontWeight: FontWeight.w500,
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
              itemCount: contactList.length,
              itemBuilder: (context, index) {
                return MobileContactListCard(
                  item: contactList[index],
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
              itemCount: contactList.length,
              itemBuilder: (context, index) {
                return MobileContactGridItem(
                  item: contactList[index],
                );
              },
            ),
    );
  }
}
