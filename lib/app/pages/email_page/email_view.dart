// lib/app/pages/email_page/services/email_view.dart

import 'package:flutter/material.dart';
import 'package:responsive_grid/responsive_grid.dart';

// Ensure these imports point to your actual files
import 'components/_email_sidebar.dart';
import 'pages/pages.dart';

export 'pages/pages.dart';
export 'services/_services.dart';

final GlobalKey<ScaffoldState> emailScaffoldKey = GlobalKey<ScaffoldState>();

class EmailView extends StatefulWidget {
  const EmailView({
    super.key,
    required this.child,
  });

  final Widget child;

  @override
  State<EmailView> createState() => _EmailViewState();
}

class _EmailViewState extends State<EmailView> {
  final List<Widget> _composeWindows = [];
  int _windowIdCounter = 0;

  // This is for the floating window on desktop
  void _addFloatingComposeWindow(BoxConstraints constraints) {
    final int windowId = _windowIdCounter++;
    setState(() {
      _composeWindows.add(
        EmailComposeWindow(
          key: ValueKey(windowId),
          parentConstraints: constraints,
          isMobileLayout: false, // Desktop uses floating window
          onClose: () => _removeComposeWindow(windowId),
        ),
      );
    });
  }

  // This is for the full-screen page on mobile
  void _addFullScreenComposeWindow() {
    // --- THIS IS THE FIX ---
    // We use rootNavigator: true to find the top-most navigator.
    // This guarantees the page will cover the entire screen, including the main header.
    Navigator.of(context, rootNavigator: true).push(
      MaterialPageRoute(
        builder: (context) => EmailComposeWindow(
          // Pass a function to pop the root navigator
          onClose: () => Navigator.of(context, rootNavigator: true).pop(),
          isMobileLayout: true, // Mobile uses full-screen layout
        ),
      ),
    );
  }

  void _removeComposeWindow(int windowId) {
    setState(() {
      _composeWindows.removeWhere((widget) {
        final valueKey = widget.key as ValueKey<int>?;
        return valueKey?.value == windowId;
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final mqSize = MediaQuery.sizeOf(context);
    final isDesktop = mqSize.width >= 1240;

    return LayoutBuilder(
      builder: (context, constraints) {
        // The Stack is for the floating desktop window.
        return Stack(
          children: [
            _buildResponsiveBody(context, isDesktop, constraints),
            ..._composeWindows,
          ],
        );
      },
    );
  }

  Widget _buildResponsiveBody(
      BuildContext context, bool isDesktop, BoxConstraints constraints) {
    if (isDesktop) {
      // --- DESKTOP LAYOUT ---
      final padding = responsiveValue<double>(context, xs: 16, lg: 24);
      return Padding(
        padding: EdgeInsets.all(padding / 2.5),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: EdgeInsets.all(padding / 2.5),
              child: MyCustomEmailSidebar(
                onCompose: () => _addFloatingComposeWindow(constraints),
              ),
            ),
            Expanded(
              flex: 30,
              child: Container(
                width: double.infinity,
                margin: EdgeInsets.all(padding / 2.5),
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Theme.of(context).cardColor,
                ),
                child: widget.child,
              ),
            ),
          ],
        ),
      );
    } else {
      // --- MOBILE LAYOUT ---
      return Scaffold(
        key: emailScaffoldKey,
        backgroundColor: Colors.transparent,
        drawer: MyCustomEmailSidebar(
          onCompose: () {
            Navigator.of(context).pop();
            // Call the function that opens the TRUE FULL SCREEN page
            _addFullScreenComposeWindow();
          },
          onSelect: () {
            Navigator.of(context).pop();
          },
        ),
        body: widget.child,
      );
    }
  }
}
// import 'package:flutter/material.dart';
// import 'package:responsive_grid/responsive_grid.dart';

// // Correct import for your sidebar
// // --- NOTE: Make sure your renamed sidebar widget is exported from here ---
// import 'components/_components.dart';
// import 'pages/pages.dart';

// export 'pages/pages.dart';
// export 'services/_services.dart';

// class EmailView extends StatefulWidget {
//   const EmailView({
//     super.key,
//     required this.child,
//   });

//   final Widget child;

//   @override
//   State<EmailView> createState() => _EmailViewState();
// }

// class _EmailViewState extends State<EmailView> {
//   final List<Widget> _composeWindows = [];
//   int _windowIdCounter = 0;

//   void _addComposeWindow(BoxConstraints constraints) {
//     final int windowId = _windowIdCounter++;
//     setState(() {
//       _composeWindows.add(
//         EmailComposeWindow(
//           key: ValueKey(windowId),
//           parentConstraints: constraints,
//           onClose: () => _removeComposeWindow(windowId),
//         ),
//       );
//     });
//   }

//   void _removeComposeWindow(int windowId) {
//     setState(() {
//       _composeWindows.removeWhere((widget) {
//         final valueKey = widget.key as ValueKey<int>?;
//         return valueKey?.value == windowId;
//       });
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _mqSize = MediaQuery.sizeOf(context);
//     final _isDesktop = _mqSize.width >= 1240;
//     final _padding = responsiveValue<double>(context, xs: 16, lg: 24);

//     return Scaffold(
//       // ===================================================================
//       // FIX #1: ADD THIS APPBAR.
//       // This creates the menu button (☰) on mobile to open the drawer.
//       // It will be null (and therefore invisible) on desktop.
//       // ===================================================================
//       appBar: _isDesktop
//           ? null
//           : AppBar(
//               title: Text('Email'),
//               elevation: 1.0,
//               backgroundColor: Theme.of(context).scaffoldBackgroundColor,
//             ),

//       // The drawer for mobile devices.
//       drawer: _isDesktop
//           ? null
//           : LayoutBuilder(
//               builder: (context, constraints) => MyCustomEmailSidebar(
//                 onCompose: () {
//                   // First, close the drawer
//                   Navigator.of(context).pop();
//                   // Then, open the compose window
//                   _addComposeWindow(BoxConstraints(
//                     maxWidth: _mqSize.width,
//                     maxHeight: _mqSize.height,
//                   ));
//                 },
//                 // ===========================================================
//                 // FIX #2: ADD ONSELECT CALLBACK
//                 // This closes the drawer after you tap "Inbox", "Sent", etc.
//                 // ===========================================================
//                 onSelect: () => Navigator.of(context).pop(),
//               ),
//             ),

//       // The main body of the screen.
//       body: LayoutBuilder(
//         builder: (context, constraints) {
//           return Stack(
//             children: [
//               Padding(
//                 padding: EdgeInsets.all(_padding / 2.5),
//                 child: Row(
//                   children: [
//                     // The sidebar for desktop devices (always visible).
//                     if (_isDesktop)
//                       Padding(
//                         padding: EdgeInsets.all(_padding / 2.5),
//                         child: MyCustomEmailSidebar(
//                           onCompose: () => _addComposeWindow(constraints),
//                           // Add onSelect here too for consistency, even if it's empty.
//                           onSelect: () {},
//                         ),
//                       ),

//                     // The main content area (Inbox, Sent, Details, etc.).
//                     Expanded(
//                       flex: 30,
//                       child: Container(
//                         width: double.infinity,
//                         margin: EdgeInsets.all(_padding / 2.5),
//                         clipBehavior: Clip.antiAlias,
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: widget.child,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               // This is where the floating compose windows will appear.
//               ..._composeWindows,
//             ],
//           );
//         },
//       ),
//     );
//   }
//}

// import 'package:flutter/material.dart';
// import 'package:responsive_grid/responsive_grid.dart';

// // Correct import for your sidebar
// import 'components/_email_sidebar.dart';
// import 'pages/pages.dart';

// export 'pages/pages.dart';
// export 'services/_services.dart';

// class EmailView extends StatefulWidget {
//   const EmailView({
//     super.key,
//     required this.child,
//   });

//   final Widget child;

//   @override
//   State<EmailView> createState() => _EmailViewState();
// }

// class _EmailViewState extends State<EmailView> {
//   final List<Widget> _composeWindows = [];
//   int _windowIdCounter = 0;

//   void _addComposeWindow(BoxConstraints constraints) {
//     final int windowId = _windowIdCounter++;
//     setState(() {
//       _composeWindows.add(
//         EmailComposeWindow(
//           key: ValueKey(windowId),
//           parentConstraints: constraints,
//           onClose: () => _removeComposeWindow(windowId),
//         ),
//       );
//     });
//   }

//   void _removeComposeWindow(int windowId) {
//     setState(() {
//       _composeWindows.removeWhere((widget) {
//         final valueKey = widget.key as ValueKey<int>?;
//         return valueKey?.value == windowId;
//       });
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _mqSize = MediaQuery.sizeOf(context);
//     final _isDesktop = _mqSize.width >= 1240;
//     final _padding = responsiveValue<double>(context, xs: 16, lg: 24);

//     return Scaffold(
//       drawer: _isDesktop
//           ? null
//           : LayoutBuilder(
//               builder: (context, constraints) => MyCustomEmailSidebar(
//                 onCompose: () {
//                   Navigator.of(context).pop();
//                   _addComposeWindow(BoxConstraints(
//                     maxWidth: _mqSize.width,
//                     maxHeight: _mqSize.height,
//                   ));
//                 },
//               ),
//             ),
//       body: LayoutBuilder(
//         builder: (context, constraints) {
//           return Stack(
//             children: [
//               Padding(
//                 padding: EdgeInsets.all(_padding / 2.5),
//                 child: Row(
//                   children: [
//                     if (_isDesktop)
//                       Padding(
//                         padding: EdgeInsets.all(_padding / 2.5),
//                         child: MyCustomEmailSidebar(
//                           onCompose: () => _addComposeWindow(constraints),
//                         ),
//                       ),
//                     Expanded(
//                       flex: 30,
//                       child: Container(
//                         width: double.infinity,
//                         margin: EdgeInsets.all(_padding / 2.5),
//                         clipBehavior: Clip.antiAlias,
//                         decoration: BoxDecoration(
//                           borderRadius: BorderRadius.circular(12),
//                         ),
//                         child: widget.child,
//                       ),
//                     ),
//                   ],
//                 ),
//               ),
//               ..._composeWindows,
//             ],
//           );
//         },
//       ),
//     );
//   }
// }

// // 🐦 Flutter imports:
// import 'package:flutter/material.dart';

// // 📦 Package imports:
// import 'package:responsive_grid/responsive_grid.dart';

// // 🌎 Project imports:
// import 'components/_components.dart';

// export 'pages/pages.dart';
// export 'services/_services.dart';

// class EmailView extends StatelessWidget {
//   const EmailView({
//     super.key,
//     required this.child,
//   });

//   final Widget child;
//   @override
//   Widget build(BuildContext context) {
//     final _mqSize = MediaQuery.sizeOf(context);
//     final _isDesktop = _mqSize.width >= 1240;

//     final _padding = responsiveValue<double>(context, xs: 16, lg: 24);

//     return Scaffold(
//       body: Padding(
//         padding: EdgeInsets.all(_padding / 2.5),
//         child: Row(
//           children: [
//             if (_isDesktop)
//               Padding(
//                 padding: EdgeInsets.all(_padding / 2.5),
//                 child: const EmailSidebarWidget(),
//               ),
//             Expanded(
//               flex: 30,
//               child: Container(
//                 width: double.maxFinite,
//                 margin: EdgeInsets.all(_padding / 2.5),
//                 clipBehavior: Clip.antiAlias,
//                 decoration: BoxDecoration(
//                   borderRadius: BorderRadius.circular(12),
//                 ),
//                 child: child,
//               ),
//             ),
//           ],
//         ),
//       ),
//     );
//   }
// }
