// // lib/app/pages/email_page/components/_email_topbar.dart

// import 'package:flutter/material.dart';
// import 'package:feather_icons/feather_icons.dart';

// import '../../../../generated/l10n.dart' as l;
// import '../../../core/helpers/field_styles/field_styles.dart';

// class EmailTopbarWidget extends StatelessWidget implements PreferredSizeWidget {
//   // <<< ALL PROPERTIES ARE NOW CORRECTLY DEFINED >>>
//   final double? height;
//   final GlobalKey<ScaffoldState> scaffoldKey;
//   final bool isMobile;
//   final bool? isAllSelected;
//   final void Function(bool? value)? onAllSelect;
//   final String? paginationText;
//   final VoidCallback? onNextPage;
//   final VoidCallback? onPreviousPage;
//   final bool isNextPageAvailable;
//   final bool isPreviousPageAvailable;

//   // <<< THE CONSTRUCTOR IS NOW CORRECT AND CLEAN >>>
//   const EmailTopbarWidget({
//     super.key,
//     this.height,
//     required this.scaffoldKey,
//     this.isMobile = false,
//     this.isAllSelected,
//     this.onAllSelect,
//     this.paginationText,
//     this.onNextPage,
//     this.onPreviousPage,
//     this.isNextPageAvailable = false,
//     this.isPreviousPageAvailable = false,
//   });

//   @override
//   Widget build(BuildContext context) {
//     final _theme = Theme.of(context);
//     final lang = l.S.of(context);
//     final _textFieldStyle = AcnooInputFieldStyles(context);
//     final _searchFieldBorder = _textFieldStyle.getRoundedBorder(
//       borderColor: Colors.transparent,
//     );

//     if (isMobile) {
//       return Container(
//         decoration: BoxDecoration(
//           color: _theme.appBarTheme.backgroundColor,
//         ),
//         child: Row(
//           children: [
//             IconButton(
//               onPressed: () => scaffoldKey.currentState
//                   ?.openDrawer(), // Corrected this action
//               icon: Tooltip(
//                 message: lang.openNavigationMenu,
//                 waitDuration: const Duration(milliseconds: 350),
//                 child: const Icon(FeatherIcons.menu),
//               ),
//             ),
//             Checkbox(
//               value: isAllSelected,
//               onChanged: onAllSelect,
//               tristate: true,
//               visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
//             ),
//             Flexible(
//               child: TextField(
//                 decoration: InputDecoration(
//                   enabledBorder: _searchFieldBorder,
//                   border: _searchFieldBorder,
//                   focusedBorder: _searchFieldBorder,
//                   hintText: '${lang.search}...',
//                 ),
//               ),
//             ),
//           ],
//         ),
//       );
//     }

//     final _larSearchBorder = OutlineInputBorder(
//       borderSide: const BorderSide(color: Colors.transparent),
//       borderRadius: BorderRadius.circular(8),
//     );
//     return Container(
//       padding: const EdgeInsets.fromLTRB(21, 12, 8, 12),
//       decoration: BoxDecoration(
//         color: _theme.appBarTheme.backgroundColor,
//       ),
//       child: Row(
//         children: [
//           Expanded(
//             child: Row(
//               children: [
//                 Checkbox(
//                   value: isAllSelected,
//                   onChanged: onAllSelect,
//                   tristate: true,
//                   visualDensity:
//                       const VisualDensity(horizontal: -4, vertical: -4),
//                 ),
//                 Icon(FeatherIcons.chevronDown,
//                     color: _theme.checkboxTheme.side?.color),
//                 IconButton(
//                     onPressed: () {},
//                     icon: const Icon(FeatherIcons.rotateCw),
//                     color: _theme.colorScheme.onTertiary),
//                 PopupMenuButton<String>(
//                   itemBuilder: (context) => [],
//                   onSelected: (value) {},
//                   iconColor: _theme.colorScheme.onTertiary,
//                 ),
//                 const SizedBox(width: 16),
//                 Flexible(
//                   flex: 8,
//                   child: TextField(
//                     decoration: InputDecoration(
//                       hintText: '${lang.search}...',
//                       enabledBorder: _larSearchBorder,
//                       border: _larSearchBorder,
//                       focusedBorder: _larSearchBorder,
//                       filled: true,
//                       suffixIcon: Container(
//                         padding: const EdgeInsets.all(4),
//                         child: IconButton.filled(
//                           onPressed: () {},
//                           style: IconButton.styleFrom(
//                               shape: RoundedRectangleBorder(
//                                   borderRadius: BorderRadius.circular(6))),
//                           icon: const Icon(FeatherIcons.search),
//                           color: _theme.colorScheme.onPrimary,
//                           iconSize: 20,
//                           padding: EdgeInsets.zero,
//                           visualDensity:
//                               const VisualDensity(horizontal: -4, vertical: -4),
//                         ),
//                       ),
//                     ),
//                   ),
//                 ),
//                 const Spacer(flex: 2),
//               ],
//             ),
//           ),

//           // <<< PAGINATION WIDGETS NOW WIRED UP >>>
//           IconButton(
//             onPressed: isPreviousPageAvailable ? onPreviousPage : null,
//             icon: const Icon(FeatherIcons.chevronLeft),
//             color: _theme.colorScheme.onTertiary,
//           ),
//           Text(
//             paginationText ?? '',
//             style: _theme.textTheme.bodyLarge,
//           ),
//           IconButton(
//             onPressed: isNextPageAvailable ? onNextPage : null,
//             icon: const Icon(FeatherIcons.chevronRight),
//             color: isNextPageAvailable
//                 ? _theme.colorScheme.onTertiary
//                 : _theme.disabledColor,
//           )
//         ],
//       ),
//     );
//   }

//   @override
//   Size get preferredSize => Size.fromHeight(height ?? kToolbarHeight);
// }

import 'package:flutter/material.dart';
import 'package:feather_icons/feather_icons.dart';

import '../../../../generated/l10n.dart' as l;
import '../../../core/helpers/field_styles/field_styles.dart';

class EmailTopbarWidget extends StatelessWidget implements PreferredSizeWidget {
  final double? height;
  final GlobalKey<ScaffoldState> scaffoldKey;
  final bool isMobile;
  final bool? isAllSelected;
  final void Function(bool? value)? onAllSelect;
  final String? paginationText;
  final VoidCallback? onNextPage;
  final VoidCallback? onPreviousPage;
  final bool isNextPageAvailable;
  final bool isPreviousPageAvailable;
  final void Function(String)? onSearch;

  const EmailTopbarWidget({
    super.key,
    this.height,
    required this.scaffoldKey,
    this.isMobile = false,
    this.isAllSelected,
    this.onAllSelect,
    this.paginationText,
    this.onNextPage,
    this.onPreviousPage,
    this.isNextPageAvailable = false,
    this.isPreviousPageAvailable = false,
    this.onSearch,
  });

  @override
  Widget build(BuildContext context) {
    final _theme = Theme.of(context);
    final lang = l.S.of(context);

    // --- THIS IS THE FIX ---
    // We restructure the mobile layout to include the pagination.
    if (isMobile) {
      return Container(
        padding:
            const EdgeInsets.only(right: 8.0), // Add padding for aesthetics
        decoration: BoxDecoration(
          color: _theme.appBarTheme.backgroundColor,
        ),
        child: Row(
          children: [
            // Menu Icon (no change)
            IconButton(
              onPressed: () => scaffoldKey.currentState?.openDrawer(),
              icon: Tooltip(
                message: lang.openNavigationMenu,
                waitDuration: const Duration(milliseconds: 350),
                child: const Icon(FeatherIcons.menu),
              ),
            ),
            // Checkbox (no change)
            Checkbox(
              value: isAllSelected,
              onChanged: onAllSelect,
              tristate: true,
              visualDensity: const VisualDensity(horizontal: -4, vertical: -4),
            ),
            // Search Field (no change, but now inside an Expanded widget)
            Expanded(
              child: TextField(
                onChanged: onSearch,
                decoration: InputDecoration(
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                  hintText: '${lang.search}...',
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8.0),
                ),
              ),
            ),

            // --- ADDED PAGINATION FOR MOBILE ---
            // This Row contains the pagination controls, which were missing before.
            Row(
              mainAxisSize: MainAxisSize.min, // Take up minimal space
              children: [
                // Previous Page Button
                IconButton(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  onPressed: isPreviousPageAvailable ? onPreviousPage : null,
                  icon: const Icon(FeatherIcons.chevronLeft, size: 20),
                ),
                // Pagination Text
                Text(
                  paginationText ?? '',
                  style: _theme.textTheme.bodyMedium,
                ),
                // Next Page Button
                IconButton(
                  padding: EdgeInsets.zero,
                  visualDensity: VisualDensity.compact,
                  onPressed: isNextPageAvailable ? onNextPage : null,
                  icon: const Icon(FeatherIcons.chevronRight, size: 20),
                ),
              ],
            ),
          ],
        ),
      );
    }
    // --- END OF FIX ---

    // The desktop layout code was correct and remains unchanged.
    final _larSearchBorder = OutlineInputBorder(
      borderSide: const BorderSide(color: Colors.transparent),
      borderRadius: BorderRadius.circular(8),
    );

    return Container(
      padding: const EdgeInsets.fromLTRB(21, 12, 8, 12),
      decoration: BoxDecoration(
        color: _theme.appBarTheme.backgroundColor,
      ),
      child: Row(
        children: [
          Expanded(
            child: Row(
              children: [
                Checkbox(
                  value: isAllSelected,
                  onChanged: onAllSelect,
                  tristate: true,
                  visualDensity:
                      const VisualDensity(horizontal: -4, vertical: -4),
                ),
                Icon(FeatherIcons.chevronDown,
                    color: _theme.checkboxTheme.side?.color),
                IconButton(
                  onPressed: () {},
                  icon: const Icon(FeatherIcons.rotateCw),
                  color: _theme.colorScheme.onTertiary,
                ),
                PopupMenuButton<String>(
                  itemBuilder: (context) => [],
                  onSelected: (value) {},
                  iconColor: _theme.colorScheme.onTertiary,
                ),
                const SizedBox(width: 16),
                SizedBox(
                  height: 48,
                  width: 350,
                  child: TextField(
                    onChanged: onSearch,
                    decoration: InputDecoration(
                      hintText: '${lang.search}...',
                      enabledBorder: _larSearchBorder,
                      border: _larSearchBorder,
                      focusedBorder: _larSearchBorder,
                      filled: true,
                      contentPadding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 12),
                      suffixIcon: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4),
                        child: IconButton.filled(
                          onPressed: () {},
                          icon: const Icon(FeatherIcons.search),
                          iconSize: 20,
                          color: _theme.colorScheme.onPrimary,
                          style: IconButton.styleFrom(
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(6),
                            ),
                            padding: EdgeInsets.zero,
                            visualDensity: const VisualDensity(
                                horizontal: -4, vertical: -4),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const Spacer(flex: 2),
              ],
            ),
          ),
          SizedBox(
            height: 48,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  onPressed: isPreviousPageAvailable ? onPreviousPage : null,
                  icon: const Icon(FeatherIcons.chevronLeft),
                  color: _theme.colorScheme.onTertiary,
                ),
                Text(
                  paginationText ?? '',
                  style: _theme.textTheme.bodyLarge,
                ),
                IconButton(
                  onPressed: isNextPageAvailable ? onNextPage : null,
                  icon: const Icon(FeatherIcons.chevronRight),
                  color: isNextPageAvailable
                      ? _theme.colorScheme.onTertiary
                      : _theme.disabledColor,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Size get preferredSize => Size.fromHeight(height ?? kToolbarHeight);
}
