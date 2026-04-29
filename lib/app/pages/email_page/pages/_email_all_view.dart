// lib/app/pages/email_page/pages/_email_all_view.dart

import 'package:flutter/material.dart';
import 'pages.dart';

class EmailAllView extends StatelessWidget {
  const EmailAllView({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmailListView(
      // We don't have a specific enum, so we'll re-use 'inbox' for now
      // The API call will still use the correct folder name from the URL later
      listType: EmailListType.all,
      detailsRoute: '/email/all/details',
    );
  }
}
