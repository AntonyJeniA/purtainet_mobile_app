// ✅ Modified EmailListView with Search Functionality
// Add this import to get the global key
import 'package:purta_i_net/app/pages/email_page/email_view.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:purta_i_net/allemailsfunctions.dart';
import '../../../models/models.dart' show EmailModel;
import '../components/_components.dart';

class EmailListView extends StatefulWidget {
  const EmailListView({
    super.key,
    required this.listType,
    this.detailsRoute,
  });

  final EmailListType listType;
  final String? detailsRoute;

  @override
  State<EmailListView> createState() => _EmailListViewState();
}

class _EmailListViewState extends State<EmailListView> {
  // All your state variables are correct and do not need to change.
  final AuthService _authService = AuthService();
  bool _isLoading = true;
  String? _errorMessage;
  List<EmailModel> emails = [];
  List<EmailModel> filteredEmails = [];
  List<int> selectedList = <int>[];
  int _currentPage = 1;
  int _perPage = 50;
  int _totalEmails = 0;
  String _searchQuery = '';
  bool _contextSet = false;

  // All your functions are correct and do not need to change.
  @override
  void initState() {
    super.initState();
    _fetchEmailsForFolder(page: 1);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Set context for AuthService to enable 401 error handling (only once)
    if (!_contextSet) {
      _authService.setContext(context);
      _contextSet = true;
    }
  }

  @override
  void didUpdateWidget(covariant EmailListView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.listType != oldWidget.listType) {
      _fetchEmailsForFolder(page: 1);
    }
  }

  Future<void> _fetchEmailsForFolder({required int page}) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
      emails = [];
      filteredEmails = [];
      selectedList = [];
    });
    final String folderNameForApi = _getApiFolderName(widget.listType);
    final response = await _authService.getEmailsByFolder(
      folderName: folderNameForApi,
      pageNo: page,
      perPage: _perPage,
    );
    if (!mounted) return;
    if (response['success'] == true) {
      final responseData = response['data'];
      final List<dynamic> rawEmails = responseData['emails'] as List<dynamic>;
      final fetchedEmails =
          rawEmails.map((json) => EmailModel.fromJson(json)).toList();
      setState(() {
        emails = fetchedEmails;
        filteredEmails = _applySearchFilter(_searchQuery);
        _totalEmails = responseData['total_emails'] ?? 0;
        _currentPage = responseData['page_no'] ?? 1;
        _isLoading = false;
      });
    } else {
      setState(() {
        _errorMessage = response['message'];
        _isLoading = false;
      });
    }
  }

  String _getApiFolderName(EmailListType type) {
    switch (type) {
      case EmailListType.inbox:
        return 'INBOX';
      case EmailListType.sent:
        return '[Gmail]/Sent Mail';
      case EmailListType.drafts:
        return '[Gmail]/Drafts';
      case EmailListType.starred:
        return '[Gmail]/Starred';
      case EmailListType.spam:
        return '[Gmail]/Spam';
      case EmailListType.trash:
        return '[Gmail]/Bin';
      case EmailListType.all:
        return '[Gmail]/All Mail';
      case EmailListType.important:
        return '[Gmail]/Important';
    }
  }

  void _onSearch(String query) {
    setState(() {
      _searchQuery = query;
      filteredEmails = _applySearchFilter(query);
    });
  }

  List<EmailModel> _applySearchFilter(String query) {
    if (query.isEmpty) return [...emails];
    return emails.where((email) {
      final q = query.toLowerCase();
      return email.subject.toLowerCase().contains(q) ||
          email.sender.toLowerCase().contains(q) ||
          email.from.toLowerCase().contains(q) ||
          email.body.toLowerCase().contains(q);
    }).toList();
  }

  void _goToNextPage() {
    final totalPages = (_totalEmails / _perPage).ceil();
    if (_currentPage < totalPages) {
      _fetchEmailsForFolder(page: _currentPage + 1);
    }
  }

  void _goToPreviousPage() {
    if (_currentPage > 1) {
      _fetchEmailsForFolder(page: _currentPage - 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final _mqSize = MediaQuery.sizeOf(context);
    final bool useScaffold = _mqSize.width < 1240;

    // --- THIS IS THE FIX: We replace the Column with a NestedScrollView ---
    // This widget is designed to coordinate scrolling between a header and a body.
    return NestedScrollView(
      headerSliverBuilder: (BuildContext context, bool innerBoxIsScrolled) {
        // This builder creates the header part that will scroll away.
        return <Widget>[
          // We wrap your normal top bar widget in a SliverToBoxAdapter to make it
          // work inside the NestedScrollView.
          SliverToBoxAdapter(
            child: EmailTopbarWidget(
              // The key is still passed correctly to open the menu.
              scaffoldKey: emailScaffoldKey,
              paginationText:
                  '${(_currentPage - 1) * _perPage + 1}–${(_currentPage - 1) * _perPage + filteredEmails.length} of $_totalEmails',
              onNextPage: _goToNextPage,
              onPreviousPage: _goToPreviousPage,
              isNextPageAvailable: (_currentPage * _perPage) < _totalEmails,
              isPreviousPageAvailable: _currentPage > 1,
              onAllSelect: (_) {},
              isAllSelected: false,
              isMobile: useScaffold,
              onSearch: _onSearch,
            ),
          ),
        ];
      },
      // The body is the main scrollable content.
      body: Builder(builder: (context) {
        // We use a Builder to cleanly handle the different states.
        if (_isLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (_errorMessage != null) {
          return Center(child: Text(_errorMessage!));
        }
        if (filteredEmails.isEmpty) {
          return const Center(child: Text('No emails found.'));
        }
        // This is your original, working ListView of emails.
        return ListView.builder(
          padding: EdgeInsets.zero, // Important: remove default padding.
          itemCount: filteredEmails.length,
          itemBuilder: (ctx, idx) {
            final _email = filteredEmails[idx];
            return EmailTile(
              key: ValueKey(_email.id),
              email: _email,
              isSelected: selectedList.contains(idx),
              onSelect: (_) {
                setState(() {
                  selectedList.contains(idx)
                      ? selectedList.remove(idx)
                      : selectedList.add(idx);
                });
              },
              onTap: () async {
                setState(() {
                  _email.hasRead = true;
                });
                final currentFolder = widget.listType.name;
                await ctx.push('/email/$currentFolder/details/${_email.id}');
                setState(() {});
              },
              onStarTap: () {},
            );
          },
        );
      }),
    );
  }
}

enum EmailListType {
  inbox,
  sent,
  drafts,
  starred,
  spam,
  trash,
  all,
  important,
}

// // lib/app/pages/email_page/pages/_email_list.dart

// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';

// // <<< CHANGE 1: IMPORT THE SERVICE FILE >>>
// import 'package:purta_i_net/allemailsfunctions.dart';

// // <<< CHANGE 2: UPDATE THE MODEL IMPORT (no longer importing the dummy list) >>>
// import '../../../models/models.dart' show EmailModel;
// import '../components/_components.dart';

// class EmailListView extends StatefulWidget {
//   const EmailListView({
//     super.key,
//     required this.listType,
//     this.detailsRoute,
//   });

//   final EmailListType listType;
//   final String? detailsRoute;

//   @override
//   State<EmailListView> createState() => _EmailListViewState();
// }

// class _EmailListViewState extends State<EmailListView> {
//   final scaffoldKey = GlobalKey<ScaffoldState>();

//   // <<< CHANGE 3: ADD SERVICE INSTANCE AND NEW STATE VARIABLES >>>
//   final AuthService _authService = AuthService();
//   bool _isLoading = true;
//   String? _errorMessage;

//   // Your original 'emails' and 'selectedList' are still here
//   List<EmailModel> emails = [];
//   List<int> selectedList = <int>[];

//   @override
//   void initState() {
//     super.initState();
//     // <<< CHANGE 4: CALL THE NEW API FUNCTION INSTEAD OF THE OLD DUMMY ONE >>>
//     _fetchEmailsForFolder();
//   }

//   // <<< CHANGE 5: UPDATE THIS LIFECYCLE METHOD TO RE-FETCH DATA >>>
//   @override
//   void didUpdateWidget(covariant EmailListView oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     // If the user clicks a new folder in the sidebar, fetch the new emails
//     if (widget.listType != oldWidget.listType) {
//       _fetchEmailsForFolder();
//     }
//   }

//   // <<< CHANGE 6: REPLACE getEmailList WITH A REAL API CALL FUNCTION >>>
//   Future<void> _fetchEmailsForFolder() async {
//     // Start in a fresh loading state
//     setState(() {
//       _isLoading = true;
//       _errorMessage = null;
//       emails = []; // Clear old emails
//       selectedList = []; // Clear any previous selections
//     });

//     // Get the correct folder name string for the API
//     final String folderNameForApi = _getApiFolderName(widget.listType);

//     final response = await _authService.getEmailsByFolder(folderNameForApi);
//     if (!mounted) return; // Important check for async operations

//     if (response['success'] == true) {
//       final List<dynamic> rawEmails = response['data'] as List<dynamic>;
//       setState(() {
//         emails = rawEmails.map((json) => EmailModel.fromJson(json)).toList();
//         _isLoading = false;
//       });
//     } else {
//       setState(() {
//         _errorMessage = response['message'];
//         _isLoading = false;
//       });
//     }
//   }

//   // <<< CHANGE 7: ADD A HELPER TO MAP THE ENUM TO THE API'S FOLDER NAME >>>
//   String _getApiFolderName(EmailListType type) {
//     switch (type) {
//       case EmailListType.inbox:
//         return 'INBOX';
//       case EmailListType.sent:
//         return '[Gmail]/Sent Mail';
//       case EmailListType.drafts:
//         return '[Gmail]/Drafts';
//       case EmailListType.starred:
//         return '[Gmail]/Starred';
//       case EmailListType.spam:
//         return '[Gmail]/Spam';
//       case EmailListType.trash:
//         return '[Gmail]/Bin'; // 'Bin' is often used for Trash in Gmail
//       default:
//         return 'INBOX'; // Default to inbox if something is unhandled
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final _mqSize = MediaQuery.sizeOf(context);
//     final bool useScaffold = _mqSize.width < 1240;

//     // <<< CHANGE 8: UPDATE HOW THE MAIN CONTENT IS BUILT TO HANDLE STATES >>>
//     Widget content;
//     if (_isLoading) {
//       content = const Center(child: CircularProgressIndicator());
//     } else if (_errorMessage != null) {
//       content = Center(child: Text(_errorMessage!));
//     } else if (emails.isEmpty) {
//       content = const Center(child: Text('This folder is empty.'));
//     } else {
//       // Your original ListView.builder is perfect for the success case
//       content = ListView.builder(
//         itemCount: emails.length,
//         itemBuilder: (ctx, idx) {
//           final _email = emails[idx];
//           return EmailTile(
//             key: ValueKey(_email.id), // Use the real email ID for the key
//             email: _email,
//             isSelected: selectedList.contains(idx),
//             onSelect: (_) {
//               setState(() {
//                 selectedList.contains(idx)
//                     ? selectedList.remove(idx)
//                     : selectedList.add(idx);
//               });
//             },
//             onStarTap: () => setState(() {
//               _email.isStarred = !_email.isStarred;
//             }),
//             onTap: () {
//               ctx.push(widget.detailsRoute ?? '/404');
//             },
//           );
//         },
//       );
//     }

//     // <<< NO CHANGES TO THE SCAFFOLD/COLUMN STRUCTURE BELOW >>>
//     if (useScaffold) {
//       return Scaffold(
//         key: scaffoldKey,
//         backgroundColor: _theme.colorScheme.primaryContainer,
//         drawer: MyCustomEmailSidebar(
//           onSelect: () => scaffoldKey.currentState?.closeDrawer(),
//           onCompose: () {
//             scaffoldKey.currentState?.closeDrawer();
//             context.push('/compose-email');
//           },
//         ),
//         appBar: _buildTopbar(context, showMobileDesign: true),
//         body: content,
//       );
//     } else {
//       return Column(
//         children: [
//           _buildTopbar(context),
//           Expanded(child: content),
//         ],
//       );
//     }
//   }

//   // <<< NO CHANGES TO THE TOP BAR BUILDER >>>
//   PreferredSizeWidget _buildTopbar(
//     BuildContext context, {
//     bool showMobileDesign = false,
//   }) {
//     final allSelected =
//         emails.isNotEmpty && emails.length == selectedList.length
//             ? true
//             : selectedList.isNotEmpty
//                 ? null
//                 : false;
//     return EmailTopbarWidget(
//       height: showMobileDesign ? null : 68,
//       scaffoldKey: scaffoldKey,
//       isMobile: showMobileDesign,
//       isAllSelected: allSelected,
//       onAllSelect: (value) {
//         setState(
//           () {
//             selectedList = (value ?? false)
//                 ? List<int>.generate(emails.length, (index) => index)
//                 : [];
//           },
//         );
//       },
//     );
//   }
// }

// // <<< NO CHANGES TO THE ENUM >>>
// enum EmailListType { inbox, starred, sent, drafts, spam, trash }



// // Email list UI When change the Ui for the compose file

// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';

// import '../../../models/models.dart' show EmailModel, emailList;
// import '../components/_components.dart';

// class EmailListView extends StatefulWidget {
//   const EmailListView({
//     super.key,
//     required this.listType,
//     this.detailsRoute,
//   });

//   final EmailListType listType;
//   final String? detailsRoute;

//   @override
//   State<EmailListView> createState() => _EmailListViewState();
// }

// class _EmailListViewState extends State<EmailListView> {
//   final scaffoldKey = GlobalKey<ScaffoldState>();

//   List<int> selectedList = <int>[];
//   List<EmailModel> emails = [];

//   void getEmailList() {
//     emails.clear();
//     emails = emailList.where((element) {
//       return switch (widget.listType) {
//         EmailListType.starred => element.isStarred,
//         _ => true,
//       };
//     }).toList();
//     if (mounted) {
//       setState(() {});
//     }
//   }

//   @override
//   void initState() {
//     super.initState();
//     getEmailList();
//   }

//   @override
//   void didUpdateWidget(covariant EmailListView oldWidget) {
//     super.didUpdateWidget(oldWidget);
//     if (widget.listType != oldWidget.listType) {
//       getEmailList();
//     }
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final _mqSize = MediaQuery.sizeOf(context);
//     final bool useScaffold = _mqSize.width < 1240;

//     Widget content = ListView.builder(
//       itemCount: emails.length,
//       itemBuilder: (ctx, idx) {
//         final _email = emails[idx];
//         return EmailTile(
//           key: ValueKey(idx),
//           email: _email,
//           isSelected: selectedList.contains(idx),
//           onSelect: (_) {
//             setState(() {
//               selectedList.contains(idx)
//                   ? selectedList.remove(idx)
//                   : selectedList.add(idx);
//             });
//           },
//           onStarTap: () => setState(() {
//             _email.isStarred = !_email.isStarred;
//           }),
//           onTap: () {
//             ctx.push(widget.detailsRoute ?? '/404');
//           },
//         );
//       },
//     );

//     if (useScaffold) {
//       // On mobile, wrap in a Scaffold.
//       return Scaffold(
//         key: scaffoldKey,
//         backgroundColor: _theme.colorScheme.primaryContainer,
//         drawer: MyCustomEmailSidebar(
//           onSelect: () => scaffoldKey.currentState?.closeDrawer(),
//           onCompose: () {
//             scaffoldKey.currentState?.closeDrawer();
//             // This will now work correctly because the route is defined at the top level.
//             context.push('/compose-email');
//           },
//         ),
//         appBar: _buildTopbar(
//           context,
//           showMobileDesign: true,
//         ),
//         body: content,
//       );
//     } else {
//       // On desktop, return the content directly.
//       return Column(
//         children: [
//           _buildTopbar(context),
//           Expanded(child: content),
//         ],
//       );
//     }
//   }

//   PreferredSizeWidget _buildTopbar(
//     BuildContext context, {
//     bool showMobileDesign = false,
//   }) {
//     final allSelected =
//         emails.isNotEmpty && emails.length == selectedList.length
//             ? true
//             : selectedList.isNotEmpty
//                 ? null
//                 : false;
//     return EmailTopbarWidget(
//       height: showMobileDesign ? null : 68,
//       scaffoldKey: scaffoldKey,
//       isMobile: showMobileDesign,
//       isAllSelected: allSelected,
//       onAllSelect: (value) {
//         setState(
//           () {
//             selectedList = (value ?? false)
//                 ? List<int>.generate(emails.length, (index) => index)
//                 : [];
//           },
//         );
//       },
//     );
//   }
// }

// enum EmailListType { inbox, starred, sent, drafts, spam, trash }









// First acnoo code

// // 🐦 Flutter imports:
// import 'package:flutter/material.dart';

// // 📦 Package imports:
// import 'package:go_router/go_router.dart';

// // 🌎 Project imports:
// import '../../../models/models.dart' show EmailModel, emailList;
// import '../components/_components.dart';

// class EmailListView extends StatefulWidget {
//   const EmailListView({
//     super.key,
//     required this.listType,
//     this.detailsRoute,
//   });

//   final EmailListType listType;
//   final String? detailsRoute;

//   @override
//   State<EmailListView> createState() => _EmailListViewState();
// }

// class _EmailListViewState extends State<EmailListView> {
//   final scaffoldKey = GlobalKey<ScaffoldState>();

//   List<int> selectedList = <int>[];

//   List<EmailModel> emails = [];
//   void getEmailList() {
//     emails.clear();

//     emails = emailList.where((element) {
//       return switch (widget.listType) {
//         EmailListType.starred => element.isStarred,
//         _ => true,
//       };
//     }).toList();
//     setState(() => emails);
//   }

//   @override
//   void initState() {
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback((_) {
//       getEmailList();
//     });
//   }

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final _mqSize = MediaQuery.sizeOf(context);
//     final _isDesktop = _mqSize.width >= 1240;
//     final _isTablet = _mqSize.width >= 768 && !_isDesktop;
//     final _isMobile = _mqSize.width < 768;

//     return Scaffold(
//       key: scaffoldKey,
//       backgroundColor: _theme.colorScheme.primaryContainer,
//       appBar: _buildTopbar(
//         context,
//         showMobileDesign: _isMobile || _isTablet,
//       ),
//       drawer: _isMobile || _isTablet
//           ? EmailSidebarWidget(
//               onSelect: () => scaffoldKey.currentState?.closeDrawer(),
//             )
//           : null,
//       body: ListView.builder(
//         itemCount: emails.length,
//         itemBuilder: (ctx, idx) {
//           final _email = emails[idx];

//           return EmailTile(
//             key: ValueKey(idx),
//             email: _email,
//             isSelected: selectedList.contains(idx),
//             onSelect: (_) {
//               selectedList.contains(idx)
//                   ? selectedList.remove(idx)
//                   : selectedList.add(idx);

//               setState(() => selectedList);
//             },
//             onStarTap: () => setState(() {
//               _email.isStarred = !_email.isStarred;
//             }),
//             onTap: () {
//               ctx.push(widget.detailsRoute ?? '/404');
//             },
//           );
//         },
//       ),
//     );
//   }

//   PreferredSizeWidget _buildTopbar(
//     BuildContext context, {
//     bool showMobileDesign = false,
//   }) {
//     final allSelected =
//         emails.isNotEmpty && emails.length == selectedList.length
//             ? true
//             : selectedList.isNotEmpty
//                 ? null
//                 : false;

//     return EmailTopbarWidget(
//       height: showMobileDesign ? null : 68,
//       scaffoldKey: scaffoldKey,
//       isMobile: showMobileDesign,
//       isAllSelected: allSelected,
//       onAllSelect: (value) {
//         setState(
//           () {
//             selectedList = (value ?? false)
//                 ? List<int>.generate(emails.length, (index) => index)
//                 : [];
//           },
//         );
//       },
//     );
//   }
// }

// enum EmailListType { inbox, starred, sent, drafts, spam, trash }
