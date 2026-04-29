// lib/app/models/wip_log_model.dart

import 'package:flutter/material.dart';

class WipLogModel {
  final String slNo;
  final String code;
  final String name;
  final String content;
  final String stage;
  final String status;
  final String statusColor;
  final String statusColorFg;
  final String localTime;
  final String time;

  WipLogModel({
    required this.slNo,
    required this.code,
    required this.name,
    required this.content,
    required this.stage,
    required this.status,
    required this.statusColor,
    required this.statusColorFg,
    required this.localTime,
    required this.time,
  });

  factory WipLogModel.fromJson(Map<String, dynamic> json) {
    return WipLogModel(
      slNo: json['sl_no']?.toString() ?? '',
      code: json['code'] ?? '',
      name: json['name'] ?? '',
      content: json['content'] ?? '',
      stage: json['stage'] ?? '',
      status: json['status'] ?? '',
      statusColor: json['status_color'] ?? 'grey',
      statusColorFg: json['status_color_fg'] ?? 'white',
      localTime: json['local_time'] ?? '',
      time: json['time'] ?? '',
    );
  }

  Color get color {
    switch (statusColor.toLowerCase()) {
      case 'orange':
        return Colors.orange;
      case 'red':
        return Colors.red;
      case 'green':
        return Colors.green;
      case 'blue':
        return Colors.blue;
      default:
        return Colors.grey;
    }
  }

  Color get textColor {
    return statusColorFg.toLowerCase() == 'white' 
      ? Colors.white 
      : Colors.black;
  }
}
