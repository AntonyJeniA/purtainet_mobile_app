import 'package:flutter/material.dart';
import 'package:purta_i_net/app/services/daily_logs_service.dart';

class StocksProvider extends ChangeNotifier {
  final DailyLogsService _service = DailyLogsService();
  
  List<dynamic> _products = [];
  List<dynamic> get products => _products;

  List<dynamic> _units = [];
  List<dynamic> get units => _units;

  List<dynamic> _stockList = [];
  List<dynamic> get stockList => _stockList;

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String _errorMessage = '';
  String get errorMessage => _errorMessage;

  /// Load Products from API
  Future<void> loadProducts() async {
    _isLoading = true;
    _errorMessage = '';
    notifyListeners();

    try {
      final result = await _service.getProducts();
      if (result['success'] == true) {
        _products = result['data'] ?? [];
      } else {
        _errorMessage = result['message'] ?? 'Failed to load products';
      }
    } catch (e) {
      _errorMessage = 'Error loading products: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Load Units from API
  Future<void> loadUnits() async {
    try {
      final result = await _service.getUnits();
      if (result['success'] == true) {
        _units = result['data'] ?? [];
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error loading units: $e");
    }
  }

  /// Load existing stock updates for a daily log
  Future<Map<String, dynamic>> loadStockList(String dailyLogCode) async {
    _isLoading = true;
    _errorMessage = '';
    _stockList = []; 
    notifyListeners();

    try {
      final result = await _service.getStockUpdates(code: dailyLogCode);
      
      if (result['success'] == true) {
        final List<dynamic> rawList = result['data'] ?? [];
        // Filter out empty/invalid records
        _stockList = rawList.where((item) {
          final name = item['product_name']?.toString() ?? '';
          return name.trim().isNotEmpty;
        }).toList();
        
        return {'success': true, 'message': 'Stocks loaded successfully'};
      } else {
        _errorMessage = result['message'] ?? 'Failed to load stock list';
        _stockList = [];
        return {'success': false, 'message': _errorMessage};
      }
    } catch (e) {
      _errorMessage = 'Error loading stock list: $e';
      _stockList = [];
      return {'success': false, 'message': _errorMessage};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// Save stock update
  Future<Map<String, dynamic>> saveStock({
    required String dailyLogCode,
    required String productCode,
    required String unitTypeCode,
    required String openQty,
    required String closingQty,
  }) async {
    _isLoading = true;
    notifyListeners();

    try {
      final result = await _service.saveStockUpdate(
        dailyLogCode: dailyLogCode,
        productCode: productCode,
        unitTypeCode: unitTypeCode,
        openQty: openQty,
        closeQty: closingQty,
      );
      return result;
    } catch (e) {
      return {'success': false, 'message': 'Error saving stock: $e'};
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
