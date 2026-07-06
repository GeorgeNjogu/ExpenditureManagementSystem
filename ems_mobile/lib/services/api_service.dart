import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static const String baseUrl = 'http://10.0.2.2:5000';

  // --- AUTHENTICATION ---
  static Future<Map<String, dynamic>> login(
    String email,
    String password,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/login'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'email': email, 'password': password}),
      );

      final data = jsonDecode(response.body);

      // If login is successful, save the user_id to the phone's memory
      if (response.statusCode == 200 && data['status'] == 'success') {
        final prefs = await SharedPreferences.getInstance();

        // Correctly extracting user_id based on your AuthManager structure
        final userData = data['user'];
        if (userData != null && userData['user_id'] != null) {
          int userId = userData['user_id'];
          await prefs.setInt('user_id', userId);
          debugPrint("Successfully saved user_id: $userId");
        } else {
          debugPrint("Error: Could not find user_id in response: $data");
        }
      }
      return data;
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  static Future<Map<String, dynamic>> register(
    String name,
    String email,
    String password,
    String role,
  ) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/api/register'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'name': name,
          'email': email,
          'password': password,
          'role': role,
        }),
      );
      return jsonDecode(response.body);
    } catch (e) {
      return {'status': 'error', 'message': 'Network error: $e'};
    }
  }

  static Future<void> logout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('user_id');
  }

  // --- TRANSACTIONS ---
  static Future<bool> addTransaction(
    String merchant,
    double amount,
    String category,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      if (userId == null) return false;

      int categoryId = 5;
      String cleanCategory = category.toLowerCase().trim();

      if (cleanCategory.contains('grocery') || cleanCategory.contains('food')) {
        categoryId = 1;
      } else if (cleanCategory.contains('utility') ||
          cleanCategory.contains('rent')) {
        categoryId = 2;
      } else if (cleanCategory.contains('transport') ||
          cleanCategory.contains('travel')) {
        categoryId = 3;
      } else if (cleanCategory.contains('entertainment')) {
        categoryId = 4;
      } else if (cleanCategory.contains('health') ||
          cleanCategory.contains('medical')) {
        categoryId = 6;
      }

      final payload = {
        'user_id': userId,
        'category_id': categoryId,
        'amount': amount,
        'description': merchant,
        'expense_date': DateTime.now().toIso8601String().split('T')[0],
      };

      final response = await http.post(
        Uri.parse('$baseUrl/api/transactions'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(payload),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  static Future<List<dynamic>> getTransactions() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      if (userId == null) return [];

      final url = Uri.parse('$baseUrl/api/transactions?user_id=$userId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        return jsonDecode(response.body)['data'] ?? [];
      }
      return [];
    } catch (e) {
      return [];
    }
  }

  static Future<bool> parseMpesaSms(String smsText) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      if (userId == null) return false;

      final response = await http.post(
        Uri.parse('$baseUrl/api/parse-sms'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'user_id': userId, 'sms_text': smsText}),
      );
      return response.statusCode == 201 || response.statusCode == 200;
    } catch (e) {
      return false;
    }
  }

  // --- BUDGET SUMMARY ---
  static Future<Map<String, dynamic>> getBudgetSummary() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getInt('user_id');
      if (userId == null) return {};

      final url = Uri.parse('$baseUrl/api/budget-summary?user_id=$userId');
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data['status'] == 'success') {
          return data['data'] ?? {};
        }
      }
      return {};
    } catch (e) {
      debugPrint("Budget Fetch Error: $e");
      return {};
    }
  }
}
