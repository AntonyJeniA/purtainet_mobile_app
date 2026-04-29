// lib/app/models/task_model.dart

import 'package:flutter/material.dart';

class TaskModel {
  final int id;
  final String title;
  final String note;
  final DateTime date;
  final TimeOfDay time; 
  final int remind;
  final String repeat;
  final Color color;

  TaskModel({
    required this.id,
    required this.title,
    required this.note,
    required this.date,
    required this.time, 
    required this.remind,
    required this.repeat,
    required this.color,
  });
}
