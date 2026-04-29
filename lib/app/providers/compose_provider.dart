// // Paste this code into lib/app/providers/compose_provider.dart

// // 🐦 Flutter imports:
// import 'package:flutter/material.dart';

// class ComposeProvider with ChangeNotifier {
//   bool _isDialogVisible = false;
//   bool get isDialogVisible => _isDialogVisible;

//   void showDialog() {
//     _isDialogVisible = true;
//     notifyListeners();
//   }

//   void hideDialog() {
//     _isDialogVisible = false;
//     notifyListeners();
//   }
// }

import 'package:flutter/material.dart';

// This provider will simply tell the rest of the UI
// whether the mobile compose screen should be open.
class ComposeProvider with ChangeNotifier {
  bool _isComposing = false;
  bool get isComposing => _isComposing;

  void startComposing() {
    if (_isComposing) return; // No need to notify if already composing
    _isComposing = true;
    notifyListeners();
  }

  void stopComposing() {
    if (!_isComposing) return; // No need to notify if not composing
    _isComposing = false;
    notifyListeners();
  }
}
