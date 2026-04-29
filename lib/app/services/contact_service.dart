import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';
import 'package:purta_i_net/services/api_client.dart';

class ContactService {
  static final ContactService _instance = ContactService._internal();
  final ApiClient _apiClient = ApiClient();

  factory ContactService() => _instance;

  ContactService._internal();

  Future<Map<String, dynamic>> getContacts({
    int startingRecord = 0,
    int noOfRecords = 25,
    String isDeleted = "no",
    List<Map<String, dynamic>>? search,
  }) async {
    try {
      debugPrint("========== GET CONTACTS API CALL ==========");
      final url = '${baseUrlWeb}contacts_api/get_details?format=json';

      final payload = {
        "starting_record": startingRecord,
        "no_of_records": noOfRecords,
        "is_deleted": isDeleted,
        "search": search,
      };

      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");
      // debugPrint("📥 Response Data: ${response.data}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content'],
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to fetch contacts',
      };
    } catch (e) {
      debugPrint("❌ Error getting contacts: $e");
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> createContact({
    required String name,
    required String phoneNo,
    required String email,
  }) async {
    try {
      final url = '${baseUrlWeb}contacts_api/create?format=json';
      final payload = {
        "name": name,
        "phone_no": phoneNo,
        "email": email,
      };

      debugPrint("========== CREATE CONTACT API CALL ==========");
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
         options: Options(contentType: Headers.jsonContentType),
      );

       debugPrint("✅ Response Status: ${response.statusCode}");
       
       if (response.statusCode == 200 && response.data['success'] == true) {
         return {
           'success': true,
           'message': response.data['content']?['Message'] ?? 'Contact added successfully',
         };
       }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to create contact', 
      };

    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to create contact: $e',
      };
    }
  }

  Future<Map<String, dynamic>> getContactById(String contactId) async {
    try {
      final url = '${baseUrlWeb}contacts_api/getbyid?format=json';
      final payload = {"contact_id": contactId};

      debugPrint("========== GET CONTACT BY ID API CALL ==========");
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'data': response.data['content'],
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to fetch contact details',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Error: $e',
      };
    }
  }

  Future<Map<String, dynamic>> updateContact({
    required String contactId,
    required String username,
    required String phoneNo,
    required String email,
  }) async {
    try {
      final url = '${baseUrlWeb}contacts_api/update?format=json';
      final payload = {
        "contact_id": contactId,
        "username": username,
        "phone_no": phoneNo,
        "email": email,
      };

      debugPrint("========== UPDATE CONTACT API CALL ==========");
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['content']?['Message'] ?? 'Contact updated successfully',
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to update contact',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to update contact: $e',
      };
    }
  }

  Future<Map<String, dynamic>> deleteContact(String code) async {
    try {
      final url = '${baseUrlWeb}contacts_api/delete?format=json';
      final payload = {"code": code};

      debugPrint("========== DELETE CONTACT API CALL ==========");
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload: $payload");

      final response = await _apiClient.dio.post(
        url,
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'message': response.data['content']?['Message'] ?? 'Contact deleted successfully',
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to delete contact',
      };
    } catch (e) {
      return {
        'success': false,
        'message': 'Failed to delete contact: $e',
      };
    }
  }

  Future<Map<String, dynamic>> bulkCreateContacts(List<Map<String, dynamic>> contacts) async {
    try {
      final url = '${baseUrlWeb}contacts_api/bulk_import?format=json';
      
      debugPrint("========== BULK CREATE CONTACTS API CALL ==========");
      debugPrint("📍 URL: $url");
      debugPrint("📦 Payload Count: ${contacts.length}");

      final response = await _apiClient.dio.post(
        url,
        data: {"contacts": contacts},
        options: Options(contentType: Headers.jsonContentType),
      );

      debugPrint("✅ Response Status: ${response.statusCode}");

      if (response.statusCode == 200 && response.data['success'] == true) {
        return {
          'success': true,
          'message': '${contacts.length} contacts imported successfully',
        };
      }

      return {
        'success': false,
        'message': response.data['message'] ?? 'Failed to import contacts',
      };
    } catch (e) {
      // If the API doesn't exist yet, we still return a mock success for demo 
      // if it's a 404, but for production it should fail.
      return {
        'success': false,
        'message': 'Server API not found (404). Jenny needs to build this endpoint.',
      };
    }
  }
}
