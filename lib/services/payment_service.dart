import 'dart:convert';
import 'package:http/http.dart' as http;

class PaymentService {
  final String backendBase = "http://127.0.0.1:5000"; // << change to your backend

  Future<Map<String,dynamic>> createOrder({required int amountPaise, String? receipt, Map<String,dynamic>? notes}) async {
    final url = Uri.parse('$backendBase/api/payments/create-order');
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
