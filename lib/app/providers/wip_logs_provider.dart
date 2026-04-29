// lib/app/providers/wip_logs_provider.dart

import 'package:flutter/material.dart';
import '../models/wip_log_model.dart';
import '../services/wip_service.dart';

class WipLogsProvider extends ChangeNotifier {
  final WipService _wipService = WipService();
  
  List<WipLogModel> _wipLogs = [];
  bool _isLoading = false;
  int _totalCount = 0;
  String? _errorMessage;

  List<WipLogModel> get wipLogs => _wipLogs;
  bool get isLoading => _isLoading;
  int get totalCount => _totalCount;
  String? get errorMessage => _errorMessage;

  Future<void> fetchWipLogs() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final result = await _wipService.getWipLists();
      
      if (result['success'] == true) {
        final List list = result['list'];
        _wipLogs = list.map((item) => WipLogModel.fromJson(item)).toList();
        _totalCount = result['total'] ?? _wipLogs.length;
      } else {
        _errorMessage = result['message'] ?? 'Failed to load WIP updates';
      }
    } catch (e) {
      _errorMessage = 'Error: $e';
      debugPrint('Error in WipLogsProvider: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void clearLogs() {
    _wipLogs = [];
    _totalCount = 0;
    notifyListeners();
  }
}
