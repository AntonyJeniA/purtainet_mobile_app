import 'package:flutter/material.dart';
import 'package:fluttertoast/fluttertoast.dart';
import '../services/bd_requirements_service.dart';

class AddBdRequirementProvider with ChangeNotifier {
  final BdRequirementsService _service = BdRequirementsService();

  // Form Controllers
  final TextEditingController nameController = TextEditingController();
  final TextEditingController shortNameController = TextEditingController();
  final TextEditingController aboutController = TextEditingController();
  final TextEditingController billingSearchController = TextEditingController();
  final TextEditingController deliverySearchController = TextEditingController();
  
  // State
  bool _isITProject = false;
  Map<String, dynamic>? _selectedBillingAddress;
  Map<String, dynamic>? _selectedDeliveryAddress;

  // Search Results
  List<Map<String, dynamic>> _billingSearchResults = [];
  List<Map<String, dynamic>> _deliverySearchResults = [];
  bool _isSearchingBilling = false;
  bool _isSearchingDelivery = false;
  bool _isCreating = false;

  // Getters
  bool get isITProject => _isITProject;
  Map<String, dynamic>? get selectedBillingAddress => _selectedBillingAddress;
  Map<String, dynamic>? get selectedDeliveryAddress => _selectedDeliveryAddress;
  List<Map<String, dynamic>> get billingSearchResults => _billingSearchResults;
  List<Map<String, dynamic>> get deliverySearchResults => _deliverySearchResults;
  bool get isSearchingBilling => _isSearchingBilling;
  bool get isSearchingDelivery => _isSearchingDelivery;
  bool get isCreating => _isCreating;

  // Setters
  void setITProject(bool? val) {
    _isITProject = val ?? false;
    notifyListeners();
  }

  void selectBillingAddress(Map<String, dynamic> address) {
    _selectedBillingAddress = address;
    billingSearchController.text = getDisplayString(address);
    _billingSearchResults = []; // Clear results after selection
    notifyListeners();
  }

  void selectDeliveryAddress(Map<String, dynamic> address) {
    _selectedDeliveryAddress = address;
    deliverySearchController.text = getDisplayString(address);
    _deliverySearchResults = [];
    notifyListeners();
  }
  
  void clearBillingSelection() {
    _selectedBillingAddress = null;
    billingSearchController.clear();
    notifyListeners();
  }

  void clearDeliverySelection() {
    _selectedDeliveryAddress = null;
    deliverySearchController.clear();
    notifyListeners();
  }

  // API Actions
  Future<void> searchBilling(String query) async {
    debugPrint("Searching Billing: $query");
    
    // Require at least 2 characters
    if (query.length < 2) {
      if (_billingSearchResults.isNotEmpty) {
          _billingSearchResults = [];
          notifyListeners();
      }
      return;
    }
    
    _isSearchingBilling = true;
    notifyListeners();

    try {
      final result = await _service.searchAddress(query);
      final list = (result['list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      
      // Sort List
      list.sort((a, b) => getDisplayString(a).toLowerCase().compareTo(getDisplayString(b).toLowerCase()));

      final message = result['message'] as String? ?? '';

      debugPrint("Billing Results: ${list.length}");
      _billingSearchResults = list;
      
      if (message.isNotEmpty) {
        Fluttertoast.showToast(msg: message, toastLength: Toast.LENGTH_SHORT);
      }

    } catch (e) {
      debugPrint("Billing Search Error: $e");
    }

    _isSearchingBilling = false;
    notifyListeners();
  }

  Future<void> searchDelivery(String query) async {
    debugPrint("Searching Delivery: $query");

    // Require at least 2 characters
    if (query.length < 2) {
      if (_deliverySearchResults.isNotEmpty) {
          _deliverySearchResults = [];
          notifyListeners();
      }
      return;
    }

    _isSearchingDelivery = true;
    notifyListeners();

    try {
      final result = await _service.searchAddress(query);
      final list = (result['list'] as List?)?.cast<Map<String, dynamic>>() ?? [];
      
      // Sort List
      list.sort((a, b) => getDisplayString(a).toLowerCase().compareTo(getDisplayString(b).toLowerCase()));

      final message = result['message'] as String? ?? '';

      debugPrint("Delivery Results: ${list.length}");
      _deliverySearchResults = list;

      if (message.isNotEmpty) {
        Fluttertoast.showToast(msg: message, toastLength: Toast.LENGTH_SHORT);
      }

    } catch (e) {
      debugPrint("Delivery Search Error: $e");
    }

    _isSearchingDelivery = false;
    notifyListeners();
  }

  // Helper
  String getDisplayString(Map<String, dynamic> item) {
    // Check for "Name" (capitalized) as per API response
    if (item['Name'] != null && item['Name'].toString().isNotEmpty) return item['Name'].toString();
    if (item['name'] != null && item['name'].toString().isNotEmpty) return item['name'].toString();
    if (item['label'] != null && item['label'].toString().isNotEmpty) return item['label'].toString();
    if (item['value'] != null && item['value'].toString().isNotEmpty) return item['value'].toString();
    // Fallback but prefer Name
    return item['address']?.toString() ?? '';
  }

  Future<bool> createRequirement() async {
    // Validation
    if (_selectedBillingAddress == null) {
      Fluttertoast.showToast(msg: "Please select Billing Address");
      return false;
    }
    if (_selectedDeliveryAddress == null) {
      Fluttertoast.showToast(msg: "Please select Delivery Address");
      return false;
    }
    if (nameController.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: "Please enter Project Name");
      return false;
    }
    if (shortNameController.text.trim().isEmpty || shortNameController.text.trim().length < 3 || shortNameController.text.trim().length > 12) {
      Fluttertoast.showToast(msg: "Short Name must be between 3 and 12 characters");
      // Continue anyway? Label says "between 3 to 12". "Project Short Name (between 3 to 12 Character ) *"
      return false;
    }
    if (aboutController.text.trim().isEmpty) {
      Fluttertoast.showToast(msg: "Please enter About Project");
      return false;
    }

    _isCreating = true;
    notifyListeners();

    try {
      final payload = {
        "name": nameController.text.trim(),
        "p_key": shortNameController.text.trim(),
        "details": aboutController.text.trim(),
        "billing_code": _selectedBillingAddress!['code'],
        "delivery_code": _selectedDeliveryAddress!['code'],
        "it_industry": _isITProject ? 1 : 0,
        "requirement": [],
        "intimation": [{}]
      };

      final response = await _service.createRequirement(payload);
      
      if (response['success'] == true) {
        final content = response['content'];
        // content format: { Result: bool, Message: String, ... }
        final result = content['Result'];
        final message = content['Message'];
        
        Fluttertoast.showToast(msg: message?.toString() ?? "Operation Complete");
        _isCreating = false;
        notifyListeners();
        
        return result == true;
      } else {
        Fluttertoast.showToast(msg: response['message'] ?? "Creation Failed");
        _isCreating = false;
        notifyListeners();
        return false;
      }
    } catch (e) {
      debugPrint("Create Error: $e");
      Fluttertoast.showToast(msg: "Error: $e");
      _isCreating = false;
      notifyListeners();
      return false;
    }
  }
  
  @override
  void dispose() {
    nameController.dispose();
    shortNameController.dispose();
    aboutController.dispose();
    super.dispose();
  }
}
