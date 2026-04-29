part of '_sidebar.dart';

class SidebarItemModel {
  final String name;
  final String iconPath;
  final SidebarItemType sidebarItemType;
  final List<SidebarSubmenuModel>? submenus;
  final String? navigationPath;
  final bool isPage;
  final bool hasNotificationBadge;
  final NotificationProviderType? notificationProviderType;

  SidebarItemModel({
    required this.name,
    required this.iconPath,
    this.sidebarItemType = SidebarItemType.tile,
    this.submenus,
    this.navigationPath,
    this.isPage = false,
    this.hasNotificationBadge = false,
    this.notificationProviderType,
  }) : assert(
          sidebarItemType != SidebarItemType.submenu ||
              (submenus != null && submenus.isNotEmpty),
          'Sub menus cannot be null or empty if the item type is submenu',
        );
}

enum NotificationProviderType {
  chat,
  reminder,
}

// No changes needed for these classes
class SidebarSubmenuModel {
  final String name;
  final String? navigationPath;
  final bool isPage;

  SidebarSubmenuModel({
    required this.name,
    this.navigationPath,
    this.isPage = false,
  });
}

class GroupedMenuModel {
  final String name;
  final List<SidebarItemModel> menus;

  GroupedMenuModel({
    required this.name,
    required this.menus,
  });
}

enum SidebarItemType { tile, submenu }

// No changes needed for the top menus
List<SidebarItemModel> get _topMenus {
  return <SidebarItemModel>[
    SidebarItemModel(
      name: l.S.current.dashboard,
      iconPath: 'assets/images/sidebar_icons/home-dash-star.svg',
      navigationPath: '/dashboard',
      sidebarItemType: SidebarItemType.tile,
    ),
  ];
}

List<GroupedMenuModel> get _groupedMenus {
  return <GroupedMenuModel>[
    GroupedMenuModel(
      name: l.S.current.application,
      menus: [
        // SidebarItemModel(
        //   name: l.S.current.chat,
        //   iconPath: 'assets/images/sidebar_icons/chat-text.svg',
        //   navigationPath: '/chat',
        //   hasNotificationBadge: true,
        //   notificationProviderType: NotificationProviderType.chat,
        // ),
        // SidebarItemModel(
        //   name: l.S.current.kanban,
        //   iconPath: 'assets/images/sidebar_icons/kanban.svg',
        //   navigationPath: '/kanban',
        // ),
        // SidebarItemModel(
        //   name: 'Reminder',
        //   iconPath: 'assets/images/sidebar_icons/bell.svg',
        //   navigationPath: '/reminders',
        //   hasNotificationBadge: true,
        //   notificationProviderType: NotificationProviderType.reminder,
        // ),
        SidebarItemModel(
          name: 'Tickets',
          iconPath: 'assets/images/sidebar_icons/clipboard-text.svg',
          navigationPath: '/tickets',
        ),
        SidebarItemModel(
          name: 'User Daily',
          iconPath: 'assets/images/sidebar_icons/calendar.svg',
          navigationPath: '/attendance',
        ),
        SidebarItemModel(
          name: 'Daily Logs',
          iconPath: 'assets/images/sidebar_icons/note-list.svg',
          navigationPath: '/daily-logs',
        ),
        SidebarItemModel(
          name: 'Diary',
          iconPath: 'assets/images/sidebar_icons/note-list.svg',
          navigationPath: '/diary',
        ),
        SidebarItemModel(
          name: 'Contact Book',
          iconPath: 'assets/images/sidebar_icons/users-group.svg',
          navigationPath: '/contact-book',
        ),
        SidebarItemModel(
          name: 'Business Development',
          iconPath: 'assets/images/sidebar_icons/note-list.svg',
          sidebarItemType: SidebarItemType.submenu,
          navigationPath: '/business-development',
          submenus: [
            SidebarSubmenuModel(
              name: 'Requirement BD',
              navigationPath: 'requirements',
            ),
            SidebarSubmenuModel(
              name: 'Lead Details',
              navigationPath: 'sales-leads',
            ),
            SidebarSubmenuModel(
              name: 'Summary Bd',
              navigationPath: 'summary-bd',
            ),
            SidebarSubmenuModel(
              name: 'Sales Analysis',
              navigationPath: 'sales-analysis',
            ),
          ],
        ),
        SidebarItemModel(
          name: 'Notifications',
          iconPath: 'assets/images/sidebar_icons/bell.svg',
          navigationPath: '/notifications',
        ),
      ],
    ),
  ];
}


// part of '_sidebar.dart';

// // No changes needed to these data models
// class SidebarItemModel {
//   final String name;
//   final String iconPath;
//   final SidebarItemType sidebarItemType;
//   final List<SidebarSubmenuModel>? submenus;
//   final String? navigationPath;
//   final bool isPage;

//   SidebarItemModel({
//     required this.name,
//     required this.iconPath,
//     this.sidebarItemType = SidebarItemType.tile,
//     this.submenus,
//     this.navigationPath,
//     this.isPage = false,
//   }) : assert(
//           sidebarItemType != SidebarItemType.submenu || (submenus != null && submenus.isNotEmpty),
//           'Sub menus cannot be null or empty if the item type is submenu',
//         );
// }

// class SidebarSubmenuModel {
//   final String name;
//   final String? navigationPath;
//   final bool isPage;

//   SidebarSubmenuModel({
//     required this.name,
//     this.navigationPath,
//     this.isPage = false,
//   });
// }

// class GroupedMenuModel {
//   final String name;
//   final List<SidebarItemModel> menus;

//   GroupedMenuModel({
//     required this.name,
//     required this.menus,
//   });
// }

// enum SidebarItemType { tile, submenu }

// // =========================================================================
// // NO CHANGES IN THIS SECTION
// // =========================================================================

// List<SidebarItemModel> get _topMenus {
//   return <SidebarItemModel>[
//     // --- DASHBOARD SECTION - MODIFIED ---
//     // This is now a single, clickable button, not a dropdown.
//     SidebarItemModel(
//       name: l.S.current.dashboard,
//       iconPath: 'assets/images/sidebar_icons/home-dash-star.svg',
//       navigationPath: '/dashboard', // It navigates directly to /dashboard
//       sidebarItemType: SidebarItemType.tile, // Changed this from .submenu
//       // The 'submenus' list has been completely removed.
//     ),

//     // The entire "Widgets" section is commented out
//     // SidebarItemModel(
//     //   name: l.S.current.widgets,
//     //   iconPath: 'assets/images/sidebar_icons/note-list.svg',
//     //   sidebarItemType: SidebarItemType.submenu,
//     //   navigationPath: '/widgets',
//     //   submenus: [
//     //     SidebarSubmenuModel(
//     //       name: l.S.current.general,
//     //       navigationPath: 'general-widgets',
//     //     ),
//     //     SidebarSubmenuModel(
//     //       name: l.S.current.chart,
//     //       navigationPath: 'chart-widgets',
//     //     ),
//     //   ],
//     // ),
//   ];
// }


// // =========================================================================
// // THE CHANGE IS IN THE LIST BELOW
// // =========================================================================

// List<GroupedMenuModel> get _groupedMenus {
//   return <GroupedMenuModel>[
//     // --- APPLICATION GROUP - MODIFIED ---
//     GroupedMenuModel(
//       name: l.S.current.application,
//       menus: [
//         // Kept only the Email link.
//         SidebarItemModel(
//           name: l.S.current.email,
//           iconPath: 'assets/images/sidebar_icons/envelope.svg',
//           navigationPath: '/email',
//         ),

//         // --- CHANGE IS HERE ---
//         // The Kanban menu item is now active.
//         SidebarItemModel(
//           name: l.S.current.kanban,
//           iconPath: 'assets/images/sidebar_icons/kanban.svg',
//           navigationPath: '/kanban',
//         ),
//         // --- END OF CHANGE ---

//         // All other application links remain commented out
//         // SidebarItemModel(
//         //   name: l.S.current.calendar,
//         //   iconPath: 'assets/images/sidebar_icons/calendar.svg',
//         //   navigationPath: '/calendar',
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.chat,
//         //   iconPath: 'assets/images/sidebar_icons/chat-text.svg',
//         //   navigationPath: '/chat',
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.projects,
//         //   iconPath: 'assets/images/sidebar_icons/copy-check.svg',
//         //   navigationPath: '/projects',
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.eCommerce,
//         //   iconPath: 'assets/images/sidebar_icons/cart.svg',
//         //   navigationPath: '/ecommerce',
//         //   sidebarItemType: SidebarItemType.submenu,
//         //   submenus: [
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.productList,
//         //       navigationPath: "product-list",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.productDetails,
//         //       navigationPath: "product-details",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.cart,
//         //       navigationPath: "cart",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.checkout,
//         //       navigationPath: "checkout",
//         //     ),
//         //   ],
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.POSInventory,
//         //   iconPath: 'assets/images/sidebar_icons/pos.svg',
//         //   navigationPath: '/pos-inventory',
//         //   sidebarItemType: SidebarItemType.submenu,
//         //   submenus: [
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.POSSale,
//         //       navigationPath: "sale",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.saleList,
//         //       navigationPath: "sale-list",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.purchase,
//         //       navigationPath: "purchase",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.purchaseList,
//         //       navigationPath: "purchase-list",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.product,
//         //       navigationPath: "product",
//         //     ),
//         //   ],
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.openAI,
//         //   iconPath: 'assets/images/sidebar_icons/ai.svg',
//         //   sidebarItemType: SidebarItemType.submenu,
//         //   navigationPath: '/open-ai',
//         //   submenus: [
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.aIWriter,
//         //       navigationPath: "ai-writter",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.aIImage,
//         //       navigationPath: "ai-image",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.aIChat,
//         //       navigationPath: "ai-chat",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.aICode,
//         //       navigationPath: "ai-code",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.aIVoiceover,
//         //       navigationPath: "ai-voiceover",
//         //     ),
//         //   ],
//         // ),
//         // SidebarItemModel(
//         //   name: l.S.current.users,
//         //   iconPath: 'assets/images/sidebar_icons/users-group.svg',
//         //   sidebarItemType: SidebarItemType.submenu,
//         //   navigationPath: '/users',
//         //   submenus: [
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.usersList,
//         //       navigationPath: "user-list",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.usersGrid,
//         //       navigationPath: "user-grid",
//         //     ),
//         //     SidebarSubmenuModel(
//         //       name: l.S.current.userProfile,
//         //       navigationPath: "user-profile",
//         //     ),
//         //   ],
//         // ),
//       ],
//     ),

//     // All other groups remain commented out
//     // // Tables & Forms Group
//     // GroupedMenuModel(
//     //   name: l.S.current.tablesForms,
//     //   menus: [
//     //     SidebarItemModel(
//     //       name: l.S.current.tables,
//     //       iconPath: 'assets/images/sidebar_icons/clipboard-text.svg',
//     //       sidebarItemType: SidebarItemType.submenu,
//     //       navigationPath: '/tables',
//     //       submenus: [
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.basicTable,
//     //           navigationPath: "basic-table",
//     //         ),
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.dataTable,
//     //           navigationPath: "data-table",
//     //         ),
//     //       ],
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.forms,
//     //       iconPath: 'assets/images/sidebar_icons/note-list.svg',
//     //       sidebarItemType: SidebarItemType.submenu,
//     //       navigationPath: '/forms',
//     //       submenus: [
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.basicForms,
//     //           navigationPath: 'basic-forms',
//     //         ),
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.formSelect,
//     //           navigationPath: 'form-select',
//     //         ),
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.validation,
//     //           navigationPath: 'form-validation',
//     //         ),
//     //       ],
//     //     ),
//     //   ],
//     // ),
//     // // Components Group
//     // GroupedMenuModel(
//     //   name: l.S.current.components,
//     //   menus: [
//     //     SidebarItemModel(
//     //       name: l.S.current.buttons,
//     //       iconPath: 'assets/images/sidebar_icons/checkbox-square-fill.svg',
//     //       navigationPath: '/components/buttons',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.colors,
//     //       iconPath: 'assets/images/sidebar_icons/palette.svg',
//     //       navigationPath: '/components/colors',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.alert,
//     //       iconPath: 'assets/images/sidebar_icons/alert-octagon.svg',
//     //       navigationPath: '/components/alerts',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.typography,
//     //       iconPath: 'assets/images/sidebar_icons/Language.svg',
//     //       navigationPath: '/components/typography',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.cards,
//     //       iconPath: 'assets/images/sidebar_icons/laptop.svg',
//     //       navigationPath: '/components/cards',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.avatars,
//     //       iconPath: 'assets/images/sidebar_icons/user.svg',
//     //       navigationPath: '/components/avatars',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.dragDrop,
//     //       iconPath: 'assets/images/sidebar_icons/arrows-move.svg',
//     //       navigationPath: '/components/dragndrop',
//     //     ),
//     //   ],
//     // ),
//     // // Pages
//     // GroupedMenuModel(
//     //   name: l.S.current.pages,
//     //   menus: [
//     //     SidebarItemModel(
//     //       name: l.S.current.authentication,
//     //       iconPath: 'assets/images/sidebar_icons/note-list.svg',
//     //       sidebarItemType: SidebarItemType.submenu,
//     //       navigationPath: '/authentication',
//     //       submenus: [
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.signUp,
//     //           navigationPath: 'signup',
//     //           isPage: true,
//     //         ),
//     //         SidebarSubmenuModel(
//     //           name: l.S.current.signIn,
//     //           navigationPath: 'signin',
//     //           isPage: true,
//     //         ),
//     //       ],
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.gallery,
//     //       iconPath: 'assets/images/sidebar_icons/image-gallery.svg',
//     //       navigationPath: '/pages/gallery',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.maps,
//     //       iconPath: 'assets/images/sidebar_icons/map-location.svg',
//     //       navigationPath: '/pages/maps',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.pricing,
//     //       iconPath: 'assets/images/sidebar_icons/money-bills.svg',
//     //       navigationPath: '/pages/pricing',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.fAQs,
//     //       iconPath: 'assets/images/sidebar_icons/question-square.svg',
//     //       navigationPath: '/pages/faqs',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.error,
//     //       iconPath: 'assets/images/sidebar_icons/diamond-exclamation.svg',
//     //       navigationPath: '/pages/404',
//     //       isPage: true,
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.tabsPills,
//     //       iconPath: 'assets/images/sidebar_icons/cursor-click.svg',
//     //       navigationPath: '/pages/tabs-and-pills',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.privacyPolicy,
//     //       iconPath: 'assets/images/sidebar_icons/exclamation-circle.svg',
//     //       navigationPath: '/pages/privacy-policy',
//     //     ),
//     //     SidebarItemModel(
//     //       name: l.S.current.termsConditions,
//     //       iconPath: 'assets/images/sidebar_icons/triangle-exclamation.svg',
//     //       navigationPath: '/pages/terms-conditions',
//     //     ),
//     //   ],
//     // ),
//   ];
// }