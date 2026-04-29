// // 📦 Package imports:
// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import 'package:provider/provider.dart';

// // 🌎 Project imports:
// import '../pages/pages.dart';
// import '../providers/providers.dart';
import 'package:purta_i_net/app/pages/business_development/sales_leads/summary_bd_view.dart';

// abstract class AcnooAppRoutes {
//   //--------------Navigator Keys--------------//
//   static final _rootNavigatorKey = GlobalKey<NavigatorState>();
//   static final _emailShellNavigatorKey = GlobalKey<NavigatorState>();
//   //--------------Navigator Keys--------------//

//   static const _initialPath = '/';
//   static final routerConfig = GoRouter(
//     navigatorKey: GlobalKey<NavigatorState>(),
//     initialLocation: _initialPath,
//     routes: [
//       // Landing Route Handler
//       GoRoute(
//         path: _initialPath,
//         redirect: (context, state) {
//           final _appLangProvider = Provider.of<AppLanguageProvider>(context);

//           if (state.uri.queryParameters['rtl'] == 'true') {
//             _appLangProvider.isRTL = true;
//           }
//           return '/authentication/signup';
//         },
//       ),

//       // Global Shell Route - THIS IS THE MAIN APP FRAME
//       ShellRoute(
//         navigatorKey: _rootNavigatorKey,
//         pageBuilder: (context, state, child) {
//           return NoTransitionPage(
//             child: ShellRouteWrapper(child: child),
//           );
//         },
//         routes: [
//           // Dashboard Routes - THIS SECTION IS NOW ACTIVE
//           GoRoute(
//             path: '/dashboard',
//             redirect: (context, state) async {
//               if (state.fullPath == '/dashboard') {
//                 return '/dashboard/ecommerce-admin';
//               }
//               return null;
//             },
//             routes: [
//               GoRoute(
//                 path: 'ecommerce-admin',
//                 pageBuilder: (context, state) => const NoTransitionPage(
//                   child: ECommerceAdminDashboardView(),
//                 ),
//               ),
//               // All other dashboard pages are kept but commented out
//               //       GoRoute(
//               //         path: 'open-ai-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage(
//               //           child: OpenAIDashboardView(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'erp-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage(
//               //           child: ERPAdminDashboardView(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'pos-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage(
//               //           child: POSAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'earning-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: RewardEarningAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'sms-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: SMSAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'influencer-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: InfluencerAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'hrm-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: HRMAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'news-admin',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: NewsAdminDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'store-analytics',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: StoreAnalyticsDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'delivery',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: DeliveryDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'lms-management',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: LmsManagementDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'school-management',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: SchoolManagementDashboard(),
//               //         ),
//               //       ),
//               //       GoRoute(
//               //         path: 'pharmacy-pos',
//               //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//               //           child: PharmacyPosDashboard(),
//               //         ),
//               //       ),
//             ],
//           ),

//           // All other modules are safely commented out
//           //   // Widgets Routes
//           //   GoRoute(
//           //     path: '/widgets',
//           //     redirect: (context, state) async {
//           //       if (state.fullPath == '/widgets') {
//           //         return '/widgets/general-widgets';
//           //       }
//           //       return null;
//           //     },
//           //     routes: [
//           //       GoRoute(
//           //         path: 'general-widgets',
//           //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //           child: GeneralWidgetsView(),
//           //         ),
//           //       ),
//           //       GoRoute(
//           //         path: 'chart-widgets',
//           //         pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //           child: ChartWidgetsView(),
//           //         ),
//           //       ),
//           //     ],
//           //   ),

//           //   //--------------Application Section--------------//
//           //   GoRoute(
//           //     path: '/calendar',
//           //     pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //       child: CalendarView(),
//           //     ),
//           //   ),
//           //   GoRoute(
//           //     path: '/chat',
//           //     pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //       child: ChatView(),
//           //     ),
//           //   ),

//           // Email Shell Routes - THIS SECTION IS NOW ACTIVE
//           GoRoute(
//             path: '/email',
//             redirect: (context, state) async {
//               if (state.fullPath == '/email') {
//                 return '/email/inbox';
//               }
//               return null;
//             },
//             routes: [
//               ShellRoute(
//                 navigatorKey: _emailShellNavigatorKey,
//                 pageBuilder: (context, state, child) {
//                   return NoTransitionPage(
//                     child: EmailView(child: child),
//                   );
//                 },
//                 routes: [
//                   GoRoute(
//                     path: 'inbox',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailInboxView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: 'starred',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailStarredView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: 'sent',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailSentView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: 'drafts',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailDraftsView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: 'spam',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailSpamView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: 'trash',
//                     parentNavigatorKey: _emailShellNavigatorKey,
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailTrashView(),
//                       );
//                     },
//                   ),
//                   GoRoute(
//                     path: ':folder/details',
//                     pageBuilder: (context, state) {
//                       return const NoTransitionPage<void>(
//                         child: EmailDetailsView(),
//                       );
//                     },
//                   ),
//                 ],
//               ),
//             ],
//           ),

//           // All other modules are safely commented out
//           //     GoRoute(
//           //       path: '/projects',
//           //       pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //         child: ProjectsView(),
//           //       ),
//           //     ),
//           //     GoRoute(
//           //       path: '/kanban',
//           //       pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //         child: KanbanView(),
//           //       ),
//           //     ),
//           //     // E-Commerce Routes
//           //     GoRoute(
//           //       path: '/ecommerce',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/ecommerce') {
//           //           return '/ecommerce/product-list';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: "product-list",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: ProductListView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "product-details",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: ProductDetailsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "cart",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: CartView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "checkout",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: CheckoutView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     // POS Inventory Routes
//           //     GoRoute(
//           //       path: '/pos-inventory',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/pos-inventory') {
//           //           return '/pos-inventory/sale';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: "sale",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: POSSaleView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "sale-list",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: POSSaleListView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "purchase",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: POSPurchaseView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "purchase-list",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: POSPurchaseListView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: "product",
//           //           pageBuilder: (context, state) => const NoTransitionPage(
//           //             child: POSProductView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     // Open AI Routes
//           //     GoRoute(
//           //       path: '/open-ai',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/open-ai') {
//           //           return '/open-ai/ai-writter';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'ai-writter',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AiWriterView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'ai-image',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AiImageView(),
//           //           ),
//           //         ),
//           //         StatefulShellRoute.indexedStack(
//           //           pageBuilder: (context, state, page) {
//           //             AIChatPageListener.initialize(page);
//           //             return NoTransitionPage(
//           //               child: AiChatView(page: page),
//           //             );
//           //           },
//           //           branches: [
//           //             StatefulShellBranch(
//           //               routes: [
//           //                 GoRoute(
//           //                   path: 'ai-chat',
//           //                   pageBuilder: (context, state) => const NoTransitionPage(
//           //                     child: AIChatDetailsView(),
//           //                   ),
//           //                 ),
//           //               ],
//           //             ),
//           //           ],
//           //         ),
//           //         GoRoute(
//           //           path: 'ai-code',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AiCodeView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'ai-voiceover',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AiVoiceoverView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     // Users Route
//           //     GoRoute(
//           //       path: '/users',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/users') {
//           //           return '/users/user-list';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'user-list',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: UsersListView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'user-grid',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: UsersGridView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'user-profile',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: UserProfileView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     //--------------Application Section--------------//
//           //     //--------------Tables & Forms--------------//
//           //     GoRoute(
//           //       path: '/tables',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/tables') {
//           //           return '/tables/basic-table';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'basic-table',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: BasicTableView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'data-table',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: DataTableView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     GoRoute(
//           //       path: '/forms',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/forms') {
//           //           return '/forms/basic-forms';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'basic-forms',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: BasicFormsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'form-select',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: FormSelectView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'form-validation',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: FormValidationView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     //--------------Tables & Forms--------------//
//           //     //--------------Components--------------//
//           //     GoRoute(
//           //       path: '/components',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/components') {
//           //           return '/components/buttons';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'buttons',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: ButtonsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'colors',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: ColorsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'alerts',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AlertsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'typography',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: TypographyView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'cards',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: CardsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'avatars',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: AvatarsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'dragndrop',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: DragAndDropView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     //--------------Components--------------//
//           //     //--------------Pages--------------//
//           //     GoRoute(
//           //       path: '/pages',
//           //       redirect: (context, state) async {
//           //         if (state.fullPath == '/pages') {
//           //           return '/pages/gallery';
//           //         }
//           //         return null;
//           //       },
//           //       routes: [
//           //         GoRoute(
//           //           path: 'gallery',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: GalleryView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'maps',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: MapsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'pricing',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: PricingView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'tabs-and-pills',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: TabsNPillsView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: '404',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: NotFoundView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'faqs',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: FaqView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'privacy-policy',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: PrivacyPolicyView(),
//           //           ),
//           //         ),
//           //         GoRoute(
//           //           path: 'terms-conditions',
//           //           pageBuilder: (context, state) => const NoTransitionPage<void>(
//           //             child: TermsConditionView(),
//           //           ),
//           //         ),
//           //       ],
//           //     ),
//           //     //--------------Pages--------------//
//         ],
//       ), // This is the closing bracket for the main ShellRoute

//       // Full Screen Pages
//       GoRoute(
//         path: '/authentication/signup',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SignupView(),
//         ),
//       ),
//       GoRoute(
//         path: '/authentication/signin',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SigninView(),
//         ),
//       ),
//     ],
//     // Corrected error builder for modern go_router versions
//     errorBuilder: (context, state) => const NotFoundView(),
//   );
// }

// //  second of UI navigation
// // 📦 Package imports:
// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import 'package:provider/provider.dart';

// // 🌎 Project imports:
// import '../pages/pages.dart';
// import '../providers/providers.dart';

// abstract class AcnooAppRoutes {
//   //--------------Navigator Keys--------------//
//   static final _rootNavigatorKey = GlobalKey<NavigatorState>();
//   static final _emailShellNavigatorKey = GlobalKey<NavigatorState>();
//   //--------------Navigator Keys--------------//

//   static const _initialPath = '/';
//   static final routerConfig = GoRouter(
//     navigatorKey: _rootNavigatorKey,
//     initialLocation: _initialPath,
//     routes: [
//       GoRoute(
//         path: _initialPath,
//         redirect: (context, state) {
//           final _appLangProvider = Provider.of<AppLanguageProvider>(context);

//           if (state.uri.queryParameters['rtl'] == 'true') {
//             _appLangProvider.isRTL = true;
//           }
//           return '/authentication/signin';
//         },
//       ),
//       ShellRoute(
//         navigatorKey: _emailShellNavigatorKey,
//         pageBuilder: (context, state, child) {
//           return NoTransitionPage(
//             child: ShellRouteWrapper(child: child),
//           );
//         },
//         routes: [
//           // All your main app routes...
//           GoRoute(
//             path: '/dashboard',
//             redirect: (context, state) => '/dashboard/ecommerce-admin',
//             routes: [
//               GoRoute(
//                 path: 'ecommerce-admin',
//                 pageBuilder: (context, state) => const NoTransitionPage(
//                   child: ECommerceAdminDashboardView(),
//                 ),
//               ),
//             ],
//           ),

//           ShellRoute(
//             pageBuilder: (context, state, child) {
//               return NoTransitionPage(child: EmailView(child: child));
//             },
//             routes: [
//               GoRoute(
//                 path: '/email',
//                 redirect: (_, __) => '/email/inbox',
//               ),
//               GoRoute(
//                 path: '/email/inbox',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailInboxView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/starred',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailStarredView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/sent',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailSentView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/drafts',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailDraftsView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/spam',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailSpamView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/trash',
//                 pageBuilder: (context, state) => const NoTransitionPage<void>(
//                   child: EmailTrashView(),
//                 ),
//               ),
//               GoRoute(
//                 path: '/email/:folder/details',
//                 pageBuilder: (context, state) {
//                   return const NoTransitionPage<void>(
//                     child: EmailDetailsView(),
//                   );
//                 },
//               ),
//             ],
//           ),
//         ],
//       ),
//       GoRoute(
//         path: '/compose-email',
//         parentNavigatorKey: _rootNavigatorKey,
//         pageBuilder: (context, state) => MaterialPage(
//           key: state.pageKey,
//           fullscreenDialog: true,
//           child: EmailComposeWindow(
//             isMobileLayout: true,
//             onClose: () => context.pop(),
//           ),
//         ),
//       ),
//       GoRoute(
//         path: '/authentication/signup',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SignupView(),
//         ),
//       ),
//       GoRoute(
//         path: '/authentication/signin',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SigninView(),
//         ),
//       )
//     ],
//     errorPageBuilder: (context, state) => const NoTransitionPage(
//       child: NotFoundView(),
//     ),
//   );
// }

// // lib/app/routes/app_routes.dart

// import 'package:flutter/material.dart';
// import 'package:go_router/go_router.dart';
// import 'package:provider/provider.dart';

// import '../pages/pages.dart';
// import '../providers/providers.dart';

// abstract class AcnooAppRoutes {
//   static final _rootNavigatorKey = GlobalKey<NavigatorState>();
//   static final _emailShellNavigatorKey = GlobalKey<NavigatorState>();

//   static const _initialPath = '/';
//   static final routerConfig = GoRouter(
//     navigatorKey: _rootNavigatorKey,
//     initialLocation: _initialPath,
//     routes: [
//       GoRoute(
//         path: _initialPath,
//         redirect: (context, state) {
//           final _appLangProvider =
//               Provider.of<AppLanguageProvider>(context, listen: false);
//           if (state.uri.queryParameters['rtl'] == 'true') {
//             _appLangProvider.isRTL = true;
//           }
//           return '/authentication/signin';
//         },
//       ),
//       ShellRoute(
//         navigatorKey: _emailShellNavigatorKey,
//         pageBuilder: (context, state, child) {
//           return NoTransitionPage(
//             child: ShellRouteWrapper(child: child),
//           );
//         },
//         routes: [
//           GoRoute(
//             path: '/dashboard',
//             redirect: (context, state) => '/dashboard/ecommerce-admin',
//             routes: [
//               GoRoute(
//                 path: 'ecommerce-admin',
//                 pageBuilder: (context, state) => const NoTransitionPage(
//                   child: ECommerceAdminDashboardView(),
//                 ),
//               ),
//             ],
//           ),
//           ShellRoute(
//             pageBuilder: (context, state, child) {
//               return NoTransitionPage(child: EmailView(child: child));
//             },
//             routes: [
//               GoRoute(
//                 path: '/email',
//                 redirect: (_, __) => '/email/inbox',
//               ),
//               GoRoute(
//                 path: '/email/inbox',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailInboxView()),
//               ),
//               GoRoute(
//                 path: '/email/starred',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailStarredView()),
//               ),
//               GoRoute(
//                 path: '/email/sent',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailSentView()),
//               ),
//               GoRoute(
//                 path: '/email/drafts',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailDraftsView()),
//               ),
//               GoRoute(
//                 path: '/email/spam',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailSpamView()),
//               ),
//               GoRoute(
//                 path: '/email/trash',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailTrashView()),
//               ),
//               GoRoute(
//                 path: '/email/all',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailAllView()),
//               ),
//               GoRoute(
//                 path: '/email/important',
//                 pageBuilder: (context, state) =>
//                     const NoTransitionPage<void>(child: EmailImportantView()),
//               ),
//               // This is the original, correct route for details.
//               // It can handle any folder name.
//               GoRoute(
//                 path: '/email/:folder/details/:emailId',
//                 pageBuilder: (context, state) {
//                   return NoTransitionPage<void>(
//                     child: EmailDetailsView(
//                       // It correctly gets the folder and emailId from the URL
//                       folderName: state.pathParameters['folder']!,
//                       emailId: state.pathParameters['emailId']!,
//                     ),
//                   );
//                 },
//               ),
//             ],
//           ),
//         ],
//       ),
//       GoRoute(
//         path: '/compose-email',
//         parentNavigatorKey: _rootNavigatorKey,
//         pageBuilder: (context, state) => MaterialPage(
//           key: state.pageKey,
//           fullscreenDialog: true,
//           child: EmailComposeWindow(
//             isMobileLayout: true,
//             onClose: () => context.pop(),
//           ),
//         ),
//       ),
//       GoRoute(
//         path: '/authentication/signup',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SignupView(),
//         ),
//       ),
//       GoRoute(
//         path: '/authentication/signin',
//         pageBuilder: (context, state) => const NoTransitionPage(
//           child: SigninView(),
//         ),
//       )
//     ],
//     errorPageBuilder: (context, state) => const NoTransitionPage(
//       child: NotFoundView(),
//     ),
//   );
// }

// lib/app/router/app_router.dart
// lib/app/routes/app_routes.dart
// lib/app/routes/app_routes.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:purta_i_net/services/token_validation_service.dart';

import '../pages/pages.dart';
import '../pages/task/task_view.dart';
import '../pages/authentication/reset_password_view.dart';
import '../pages/tickets_page/tickets_list_view.dart';
import '../pages/attendance_page/attendance_page.dart';
import '../pages/tickets_page/notifications_page.dart';
import '../pages/diary_page/diary_view.dart';
import '../pages/daily_logs/add_daily_log_page.dart';
import '../providers/providers.dart';
import '../providers/add_daily_log_provider.dart';
import '../providers/sales_analysis_provider.dart';

abstract class AcnooAppRoutes {
  static final _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final _mainShellNavigatorKey =
      GlobalKey<NavigatorState>(); // Renamed for clarity

  static const _publicPages = [
    '/authentication/signin',
    '/authentication/signup',
    '/authentication/reset-password',
  ];

  static const _initialPath = '/';
  static final routerConfig = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: _initialPath,
    redirect: (BuildContext context, GoRouterState state) async {
      // Use the token validation service for better token handling
      final tokenValidationService = TokenValidationService();
      final isLoggedIn = await tokenValidationService.isLoggedIn();
      final isPublicPage = _publicPages.contains(state.matchedLocation);

      debugPrint(
          'GoRouter: isLoggedIn=$isLoggedIn, isPublicPage=$isPublicPage, location=${state.matchedLocation}');

      // If user is not logged in and tries to access a protected page, redirect to signin.
      if (!isLoggedIn && !isPublicPage) {
        debugPrint(
            'GoRouter: Redirecting to login - User not logged in, accessing protected route.');
        return '/authentication/signin';
      }

      // If user is logged in and tries to access a public page (except signup), redirect to the dashboard.
      if (isLoggedIn &&
          isPublicPage &&
          state.matchedLocation != '/authentication/signup') {
        debugPrint(
            'GoRouter: Redirecting to dashboard - User already logged in.');
        return '/dashboard';
      }

      // No redirection needed.
      return null;
    },
    routes: [
      GoRoute(
        path: _initialPath,
        redirect: (context, state) => '/dashboard',
      ),

      // This ShellRoute defines the main layout of the app (with sidebar and topbar).
      ShellRoute(
        navigatorKey: _mainShellNavigatorKey,
        pageBuilder: (context, state, child) =>
            NoTransitionPage(child: ShellRouteWrapper(child: child)),
        routes: [
          GoRoute(
            path: '/dashboard',
            redirect: (context, state) => '/dashboard/ecommerce-admin',
            routes: [
              GoRoute(
                path: 'ecommerce-admin',
                pageBuilder: (context, state) => const NoTransitionPage(
                    child: ECommerceAdminDashboardView()),
              ),
            ],
          ),

          GoRoute(
            path: '/kanban',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: KanbanView(),
            ),
          ),

          GoRoute(
            path: '/reminders',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: TaskView(),
            ),
          ),

          // --- TICKETS MODULE ROUTE ---
          GoRoute(
            path: '/tickets',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: TicketsListView(),
            ),
          ),

          GoRoute(
            path: '/attendance',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: AttendancePage(),
            ),
          ),
          
          // --- DAILY LOGS MODULE ROUTE ---
          GoRoute(
            path: '/daily-logs',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: DailyLogsView(),
            ),
            routes: [
              GoRoute(
                path: 'new',
                pageBuilder: (context, state) => NoTransitionPage<void>(
                  child: ChangeNotifierProvider(
                    create: (_) => AddDailyLogProvider(),
                    child: const AddDailyLogPage(),
                  ),
                ),
              ),
            ],
          ),

          // --- BD REQUIREMENTS MODULE ROUTE ---
          GoRoute(
            path: '/business-development/requirements',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              child: ChangeNotifierProvider(
                create: (_) => BdRequirementsProvider(),
                child: const BdRequirementsView(),
              ),
            ),
          ),

          // --- SALES LEADS MODULE ROUTE ---
          GoRoute(
            path: '/business-development/sales-leads',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: SalesLeadsView(),
            ),
          ),
          
          // --- SUMMARY BD ROUTE ---
          GoRoute(
            path: '/business-development/summary-bd',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: SummaryBdView(),
            ),
          ),
          
          // --- SALES ANALYSIS ROUTE ---
          GoRoute(
            path: '/business-development/sales-analysis',
            pageBuilder: (context, state) => NoTransitionPage<void>(
              child: ChangeNotifierProvider(
                create: (_) => SalesAnalysisProvider(),
                child: const SalesAnalysisView(),
              ),
            ),
          ),
          
          // --- NOTIFICATIONS MODULE ROUTE ---
          GoRoute(
            path: '/notifications',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: NotificationsPage(),
            ),
          ),

          // --- DIARY MODULE ROUTE ---
          GoRoute(
            path: '/diary',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: DiaryView(),
            ),
          ),
          
          // --- CONTACT BOOK MODULE ROUTE ---
          GoRoute(
            path: '/contact-book',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: ContactBookView(),
            ),
            routes: [
              GoRoute(
                path: 'add',
                pageBuilder: (context, state) {
                  final initialData = state.extra as Map<String, String?>?;
                  return NoTransitionPage<void>(
                    child: ContactAddView(initialData: initialData),
                  );
                },
              ),
            ],
          ),

          // --- USER PROFILE ROUTE ---
          GoRoute(
            path: '/users/user-profile',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: UserProfileView(),
            ),
          ),

          // --- COLOR SCHEME ROUTE ---
          GoRoute(
            path: '/settings/color-scheme',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: ColorSchemePage(),
            ),
          ),

          // --- THIS IS THE NEWLY ADDED CHAT MODULE ROUTE ---
          GoRoute(
            path: '/chat',
            pageBuilder: (context, state) => const NoTransitionPage<void>(
              child: ChatView(),
            ),
          ),
          // --- END OF NEW ROUTE ---
        ],
      ),

      // Routes that are displayed outside of the main shell (e.g., full-screen dialogs)
      GoRoute(
        path: '/compose-email',
        parentNavigatorKey: _rootNavigatorKey,
        pageBuilder: (context, state) => MaterialPage(
          key: state.pageKey,
          fullscreenDialog: true,
          child: EmailComposeWindow(
            isMobileLayout: true,
            onClose: () => context.pop(),
          ),
        ),
      ),

      // Authentication pages that do not have the main shell
      GoRoute(
        path: '/authentication/signup',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SignupView()),
      ),
      GoRoute(
        path: '/authentication/signin',
        pageBuilder: (context, state) =>
            const NoTransitionPage(child: SigninView()),
      ),
      GoRoute(
        path: '/authentication/reset-password',
        pageBuilder: (context, state) {
          final token = state.uri.queryParameters['token'];
          return NoTransitionPage(
            child: ResetPasswordView(token: token),
          );
        },
      ),
    ],
    // A clear error page for any route that is not found.
    errorPageBuilder: (context, state) => const NoTransitionPage(
      child: NotFoundView(),
    ),
  );
}
