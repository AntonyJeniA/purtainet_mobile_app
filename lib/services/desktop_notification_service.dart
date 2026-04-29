// lib/services/desktop_notification_service.dart
// Conditional export: IO as default, override with web on browsers.

export 'desktop_notification_service_io.dart'
    if (dart.library.html) 'desktop_notification_service_web.dart';
