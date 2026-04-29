// lib/app/pages/email_page/pages/_email_important_view.dart

import 'package:flutter/material.dart';
import 'pages.dart';

class EmailImportantView extends StatelessWidget {
  const EmailImportantView({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmailListView(
      listType: EmailListType.important,
      detailsRoute: '/email/important/details',
    );
  }
}
