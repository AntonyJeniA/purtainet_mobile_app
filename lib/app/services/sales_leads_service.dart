import 'dart:convert';
import 'package:purta_i_net/services/api_client.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:purta_i_net/constant.dart';

class SalesLeadsService {
  final ApiClient _apiClient = ApiClient();

  Future<Map<String, dynamic>> getSalesLeads({
    required int offset,
    required int limit,
    String? column,
    String? key,
  }) async {
    try {
      final payload = {
        "starting_record": offset,
        "no_of_records": limit,
        "column": column ?? "company_name",
        "key": key ?? "",
      };
      
      final response = await _apiClient.dio.post(
        'https://purtainet.com/k_ledgers_api/get_lists_sales_leads?format=json', 
        data: payload,
        options: Options(contentType: Headers.jsonContentType),
      );
      
      if (response.statusCode == 200) {
          var data = response.data;
          
          if (data is String) {
             try {
                data = jsonDecode(data);
             } catch (e) {
                debugPrint("SalesLeadsService: Failed to decode JSON string: $e");
             }
          }

          if (data is Map) {
             return Map<String, dynamic>.from(data);
          } else {
             debugPrint("SalesLeadsService: Response data is not a Map: ${data.runtimeType}");
          }
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      debugPrint("Error fetching sales leads: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getCustomerTypes() async {
    try {
      final response = await _apiClient.dio.post(
        'https://purtainet.com/k_ledgers_api/get_customer_types?format=json',
        data: {},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) {
           try {
             data = jsonDecode(data);
           } catch (e) {
             debugPrint("SalesLeadsService: Failed to decode JSON string: $e");
           }
        }
        if (data is Map) {
           return Map<String, dynamic>.from(data);
        }
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      debugPrint("Error fetching customer types: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> searchLeadSource(String query) async {
    try {
      final response = await _apiClient.dio.post(
        'https://purtainet.com/accounts_api/search_accmapper_lists?format=json',
        data: {'keys': query},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is Map) return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      debugPrint("Error searching lead source: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> searchCompany(String query) async {
    try {
      final response = await _apiClient.dio.post(
        'https://purtainet.com/ledgers_api/search_k_ledgers_byall?format=json',
        data: {'keys': query},
        options: Options(contentType: Headers.jsonContentType),
      );

      if (response.statusCode == 200) {
        var data = response.data;
        if (data is String) data = jsonDecode(data);
        if (data is Map) return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      debugPrint("Error searching company: $e");
      return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> getDesignations() async {
    try {
       // Using job_description_api/get_job_descriptions as per previous inference
       // Or is there a specific designations API? 
       // User prompt mentioned "https://purtainet.com/job_description_api/get_job_descriptions?format=json"
       final response = await _apiClient.dio.post(
         'https://purtainet.com/job_description_api/get_job_descriptions?format=json',
         data: {},
         options: Options(contentType: Headers.jsonContentType),
       );

       if (response.statusCode == 200) {
         var data = response.data;
         if (data is String) data = jsonDecode(data);
         if (data is Map) return Map<String, dynamic>.from(data);
       }
       return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
       debugPrint("Error fetching designations: $e");
       return {'success': false, 'message': e.toString()};
    }
  }

  Future<Map<String, dynamic>> sendCompanyProfile(String companyName, String emailId) async {
     try {
       final payload = {
          "company_name": companyName,
          "email_id": emailId
       };
       final response = await _apiClient.dio.post(
          'https://purtainet.com/k_ledgers_api/send_company_profile?format=json',
          data: payload,
          options: Options(contentType: Headers.jsonContentType),
       );
       
       if (response.statusCode == 200) {
           var data = response.data;
           if (data is String) data = jsonDecode(data);
           if (data is Map) return Map<String, dynamic>.from(data);
       }
       return {'success': false, 'message': 'HTTP ${response.statusCode}'};
     } catch (e) {
       return {'success': false, 'message': e.toString()};
     }
  }

  Future<Map<String, dynamic>> createSalesLead(Map<String, dynamic> leadData) async {
     try {
       final response = await _apiClient.dio.post(
          'https://purtainet.com/k_ledgers_api/create_sales_leads?format=json',
          data: leadData,
          options: Options(contentType: Headers.jsonContentType),
       );
       
       if (response.statusCode == 200) {
           var data = response.data;
           if (data is String) data = jsonDecode(data);
           if (data is Map) return Map<String, dynamic>.from(data);
       }
       return {'success': false, 'message': 'HTTP ${response.statusCode}'};
     } catch (e) {
       return {'success': false, 'message': e.toString()};
     }
  }
  
  Future<Map<String, dynamic>> getSalesLeadByCode(String code) async {
     try {
       final response = await _apiClient.dio.post(
          'https://purtainet.com/k_ledgers_api/get_lists_bycode_sales_leads?format=json',
          data: {"code": code},
          options: Options(contentType: Headers.jsonContentType),
       );
       if (response.statusCode == 200) {
           var data = response.data;
           if (data is String) data = jsonDecode(data);
           if (data is Map) return Map<String, dynamic>.from(data);
       }
       return {'success': false, 'message': 'HTTP ${response.statusCode}'};
     } catch (e) {
       return {'success': false, 'message': e.toString()};
     }
  }
  
  Future<Map<String, dynamic>> approveSalesLead(String code) async {
     try {
       final response = await _apiClient.dio.post(
          'https://purtainet.com/k_ledgers_api/update_sales_lead_toaddress?format=json',
          data: {"code": code, "is_lead": 0},
          options: Options(contentType: Headers.jsonContentType),
       );
       if (response.statusCode == 200) {
           var data = response.data;
           if (data is String) data = jsonDecode(data);
           if (data is Map) return Map<String, dynamic>.from(data);
       }
       return {'success': false, 'message': 'HTTP ${response.statusCode}'};
     } catch (e) {
       return {'success': false, 'message': e.toString()};
     }
  }
  
  // NEW SUMMARY APIs
  
  Future<Map<String, dynamic>> getSalesLeadSources() async {
    try {
      final response = await _apiClient.dio.post(
         'https://purtainet.com/bd_api/get_all_sales_leadsourcename?format=json',
         data: {},
         options: Options(contentType: Headers.jsonContentType),
      );
      if (response.statusCode == 200) {
         var data = response.data;
         if (data is String) data = jsonDecode(data);
         if (data is Map) return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
  
  Future<Map<String, dynamic>> getSalesLevelMatrix({
     required String startDate, 
     required String endDate, 
     dynamic leadCodes // List<String> or empty String
  }) async {
    try {
      final payload = {
        "sfy": startDate,
        "efy": endDate,
        "lead_codes": leadCodes ?? ""
      };
      
      final response = await _apiClient.dio.post(
         'https://purtainet.com/bd_dashboard_api/get_sales_level_matrix?format=json',
         data: payload,
         options: Options(contentType: Headers.jsonContentType),
      );
      if (response.statusCode == 200) {
         var data = response.data;
         if (data is String) data = jsonDecode(data);
         if (data is Map) return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
  Future<Map<String, dynamic>> getSalesLevelOneMatrix({
     required String startDate, 
     required String endDate, 
     required int level,
     dynamic leadCodes
  }) async {
    try {
      final payload = {
        "sfy": startDate,
        "efy": endDate,
        "lead_codes": leadCodes ?? [], // Ensure list for this API
        "level": level
      };
      
      final response = await _apiClient.dio.post(
         'https://purtainet.com/bd_dashboard_api/get_sales_level_one_matrix?format=json',
         data: payload,
         options: Options(contentType: Headers.jsonContentType),
      );
      if (response.statusCode == 200) {
         var data = response.data;
         if (data is String) data = jsonDecode(data);
         if (data is Map) return Map<String, dynamic>.from(data);
      }
      return {'success': false, 'message': 'HTTP ${response.statusCode}'};
    } catch (e) {
      return {'success': false, 'message': e.toString()};
    }
  }
}
