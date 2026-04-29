import 'package:flutter/services.dart';
import 'package:permission_handler/permission_handler.dart';

class AccountService {
  static const _channel = MethodChannel('com.mnsp.purtainetapp/account');

  /// Creates a Purtainet storage account on the device.
  /// This makes Purtainet appear in the "Save contact to..." list.
  static Future<bool> createPurtaAccount(String userName) async {
    try {
      // 1. Request necessary permissions first
      // Without these, Android may hide the account in the dialer selection.
      await [
        Permission.contacts,
      ].request();

      // 2. Call native side to create account
      final bool result = await _channel.invokeMethod('createAccount', {'name': userName});
      return result;
    } catch (e) {
      // ignore: avoid_print
      print('Error creating Purtainet account: $e');
      return false;
    }
  }
}
