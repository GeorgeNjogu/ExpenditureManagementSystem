import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart'; // Added to support debugPrint

class ApiService {
  // 1. Identify the backend endpoint
  // '10.0.2.2' points directly back to your laptop's local Python server.
  static const String baseUrl = 'http://10.0.2.2:5000'; 

  // 2. Create the function to send data to Python
  static Future<bool> addTransaction(String merchant, double amount, String category) async {
    try {
      final url = Uri.parse('$baseUrl/api/transactions');
      
      // Package the data into a clean JSON structure
      final response = await http.post(
        url,
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'merchant': merchant,
          'amount': amount,
          'category': category,
          'date': DateTime.now().toIso8601String(),
        }),
      );

      // Check if your Python backend accepted it successfully (HTTP 201 Created or 200 OK)
      if (response.statusCode == 201 || response.statusCode == 200) {
        debugPrint("Backend Success: Transaction recorded!");
        return true;
      } else {
        debugPrint("Backend Error code: ${response.statusCode}");
        return false;
      }
    } catch (e) {
      debugPrint("Network Connection Failed: $e");
      return false;
    }
  }
}