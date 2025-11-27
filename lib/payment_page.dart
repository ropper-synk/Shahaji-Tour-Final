import 'package:flutter/material.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';

class PaymentPage extends StatefulWidget {
  final double amount;
  
  const PaymentPage({Key? key, required this.amount}) : super(key: key);

  @override
  _PaymentPageState createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  late Razorpay razorpay;

  @override
  void initState() {
    super.initState();
    razorpay = Razorpay();

    razorpay.on(Razorpay.EVENT_PAYMENT_SUCCESS, _handlePaymentSuccess);
    razorpay.on(Razorpay.EVENT_PAYMENT_ERROR, _handlePaymentError);
    razorpay.on(Razorpay.EVENT_EXTERNAL_WALLET, _handleExternalWallet);
  }

  void openCheckout() {
    print(">>> Button Clicked, Starting Razorpay Checkout...");
     print("...............................................");
     
     print("...............................................");
     
     print("...............................................");
     
     print("...............................................");

    var options = {
      "key": "rzp_test_RjF9tJ7SlLGEMA",  // <-- YOUR TEST KEY ID
      "amount": (widget.amount * 100).toInt(),
      "name": "App Payment",
      "description": "Test Payment",
      "timeout": 300,
      "prefill": {
        "contact": "9876543210",
        "email": "test@example.com",
      }
    };

    try {
      print(">>> Opening Razorpay Window...");
      razorpay.open(options);
    } catch (e) {
      print(">>> ERROR OPENING RAZORPAY: $e");
    }
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print(">>> PAYMENT SUCCESS: ${response.paymentId}");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Success! ${response.paymentId}")),
    );
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print(">>> PAYMENT FAILED: ${response.code} | ${response.message}");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Payment Failed!")),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print(">>> EXTERNAL WALLET: ${response.walletName}");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("External Wallet: ${response.walletName}")),
    );
  }

  @override
  void dispose() {
    razorpay.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Razorpay Payment")),
      body: Center(
        child: ElevatedButton(
          onPressed: openCheckout,
          child: Text("Pay ₹${widget.amount}"),
        ),
      ),
    );
  }
}
