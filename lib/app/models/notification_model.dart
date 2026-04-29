// lib/app/models/notification_model.dart

class NotificationModel {
  final String id; 
  final String name;
  final String link;
  final String color;
  final String timeElapsed;
  final String readStatus;
  final String type;
  final DateTime timestamp;

  NotificationModel({
    required this.id, 
    required this.name,
    required this.link,
    required this.color,
    required this.timeElapsed,
    required this.readStatus,
    required this.type,
    required this.timestamp,
  });

  factory NotificationModel.fromJson(Map<String, dynamic> json) {
    return NotificationModel(
      id: json['id']?.toString() ?? '',
      name: json['name'] ?? '',
      link: json['link'] ?? '',
      color: json['color'] ?? '',
      timeElapsed: json['time_elapsed'] ?? '',
      readStatus: json['read_status']?.toString() ?? '0',
      type: json['type'] ?? '',
      timestamp: DateTime.now(), // The API doesn't provide a precise DateTime, using timeElapsed for display
    );
  }

  // Map to local format if needed for title/subtitle UI
  String get title => name.split(',').first;
  String get subtitle => name.contains(',') ? name.substring(name.indexOf(',') + 1).trim() : name;
}
