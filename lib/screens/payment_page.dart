import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../services/payment_service.dart';

class PaymentPage extends StatefulWidget {
  final int amountPaise; // e.g., 10000 for ₹100
  final String userName;
  final String userEmail;
  const PaymentPage({super.key, required this.amountPaise, required this.userName, required this.userEmail});

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Razorpay _razorpay;
  final PaymentService _ps = PaymentService();

  @override
  void initState() {
    super.initState();
    _razorpay = Razorpay();
    _razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    _razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    _razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  @override
  void dispose() {
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    // paymentId, orderId, signature
    showDialog(context: context, builder: (_) => AlertDialog(content: Text("Payment successful: ${response.paymentId}")));
    // Optionally call backend to confirm (or rely on webhook)
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    showDialog(context: context, builder: (_) => AlertDialog(content: Text("Payment failed: ${response.message}")));
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    showDialog(context: context, builder: (_) => AlertDialog(content: Text("External wallet: ${response.walletName}")));
  }

  Future<void> startPayment() async {
    try {
      final order = await _ps.createOrder(amountPaise: widget.amountPaise, notes: {"user": widget.userName});
      final options = {
        'key': 'YOUR_PUBLIC_KEY_HERE', // Razorpay key id (test/live). You can put client-side key_id here.
        'amount': order['amount'],
        'currency': order['currency'],
        'name': 'Shahaji Tours',
        'description': 'Booking payment',
        'order_id': order['id'],
        'prefill': {'contact': '', 'email': widget.userEmail},
      };

      _razorpay.open(options);
    } catch (e) {
      showDialog(context: context, builder: (_) => AlertDialog(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Pay')),
      body: Center(
        child: ElevatedButton(
          onPressed: startPayment,
          child: Text('Pay ₹${(widget.amountPaise / 100).toStringAsFixed(2)}')
        )
      ),
    );
  }
}
