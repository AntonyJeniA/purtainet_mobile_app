// import 'package:flutter/material.dart';

// import 'pages.dart';

// class EmailInboxView extends StatelessWidget {
//   const EmailInboxView({super.key});

//   @override
//   Widget build(BuildContext context) {
//     return const EmailListView(
//       listType: EmailListType.inbox,
//       detailsRoute: '/email/inbox/details',
//     );
//   }
// }
// lib/app/pages/email_page/pages/_email_inbox_view.dart

import 'package:flutter/material.dart';
import 'pages.dart';

// This is your original, correct code for this file.
class EmailInboxView extends StatelessWidget {
  const EmailInboxView({super.key});

  @override
  Widget build(BuildContext context) {
    return const EmailListView(
      listType:
          EmailListType.inbox, // It uses the enum, not a folderName string
      detailsRoute: '/email/inbox/details',
    );
  }
}
