import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentService {
  final String backendBase = "http://91.108.105.168:6000/api"; // Shahaji Tours Backend API

  Future<Map<String,dynamic>> createOrder({required int amountPaise, String? receipt, Map<String,dynamic>? notes}) async {
    final url = Uri.parse('$backendBase/payments/create-order');
    final body = {
      "amount": amountPaise,
      "currency": "INR",
      "receipt": receipt,
      "notes": notes ?? {}
    };
    final res = await http.post(url, body: jsonEncode(body), headers: {'Content-Type': 'application/json'});
    if (res.statusCode == 200) {
      return jsonDecode(res.body);
    } else {
      throw Exception('Failed to create order: ${res.body}');
    }
  }
}
