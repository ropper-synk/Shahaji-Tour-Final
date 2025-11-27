import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:url_launcher/url_launcher.dart';
import 'package:bookmycar/services/database_helper.dart';
import 'ticket_page.dart';

class PaymentPage extends StatefulWidget {
  final int bookingId;
  final int clientId;
  final String from;
  final String to;
  final String date;
  final String time;
  final List<String> seats;
  final double amount;

  const PaymentPage({
    super.key,
    required this.bookingId,
    required this.clientId,
    required this.from,
    required this.to,
    required this.date,
    required this.time,
    required this.seats,
    required this.amount,
  });

  @override
  State<PaymentPage> createState() => _PaymentPageState();
}

class _PaymentPageState extends State<PaymentPage> {
  String selectedPaymentMethod = 'upi';
  String selectedUpiApp = 'gpay';
  bool isProcessing = false;

  Future<void> _savePaymentToDatabase(String transactionId, String paymentMethod, String? paymentDetails) async {
    try {
      // Create transaction in database
      final result = await DatabaseHelper.createTransaction(
        bookingId: widget.bookingId,
        clientId: widget.clientId,
        amount: widget.amount,
        paymentMethod: paymentMethod,
        paymentDetails: paymentDetails,
        transactionId: transactionId,
        description: 'Booking payment for ${widget.from} to ${widget.to}',
      );

      if (result['success'] == true) {
        // Payment successful - show ticket
        Navigator.pushReplacement(
          context,
          MaterialPageRoute(
            builder: (context) => TicketPage(
              bookingId: widget.bookingId,
              receiptNumber: result['receiptNumber'],
              from: widget.from,
              to: widget.to,
              date: widget.date,
              time: widget.time,
              seats: widget.seats,
              amount: widget.amount,
              paymentMethod: paymentMethod,
              transactionId: transactionId,
            ),
          ),
        );
      } else {
        setState(() {
          isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Failed to save payment'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving payment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processPayment() async {
    setState(() {
      isProcessing = true;
    });

    try {
      if (selectedPaymentMethod == 'upi' && !kIsWeb) {
        // Use UPI deep link for real UPI payment on mobile
        await _initiateUpiPayment();
      } else if (selectedPaymentMethod == 'cash') {
        // Cash payment - confirm booking
        await _processCashPayment();
      } else {
        // Demo payment for web testing
        await _processDemoPayment();
      }
    } catch (e) {
      setState(() {
        isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Payment error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _initiateUpiPayment() async {
    try {
      // Your UPI ID - Update this with your actual UPI ID
      const String upiId = 'shindesaurabh0321-4@okhdfcbank'; // Your UPI ID
      const String name = 'Shahaji Tour and Travels';
      final String amount = widget.amount.toString();
      final String note = 'Booking ${widget.from} to ${widget.to}';
      final String transactionRef = 'BMC${widget.bookingId}${DateTime.now().millisecondsSinceEpoch}';

      // Build UPI URL based on selected app
      String upiUrl;
      
      switch (selectedUpiApp) {
        case 'gpay':
          upiUrl = 'gpay://upi/pay?pa=$upiId&pn=$name&am=$amount&tn=$note&tr=$transactionRef';
          break;
        case 'phonepe':
          upiUrl = 'phonepe://pay?pa=$upiId&pn=$name&am=$amount&tn=$note&tr=$transactionRef';
          break;
        case 'paytm':
          upiUrl = 'paytmmp://pay?pa=$upiId&pn=$name&am=$amount&tn=$note&tr=$transactionRef';
          break;
        default:
          upiUrl = 'upi://pay?pa=$upiId&pn=$name&am=$amount&tn=$note&tr=$transactionRef';
      }

      final uri = Uri.parse(upiUrl);
      
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
        
        // Show dialog to confirm payment manually
        _showPaymentConfirmationDialog(transactionRef);
      } else {
        setState(() {
          isProcessing = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${_getAppDisplayName(selectedUpiApp)} not installed. Please install it or select another UPI app.'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } catch (e) {
      setState(() {
        isProcessing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('UPI Error: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  void _showPaymentConfirmationDialog(String transactionRef) {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.payment, color: Colors.orange),
            const SizedBox(width: 12),
            const Text('Confirm Payment'),
          ],
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Have you completed the payment in your UPI app?',
              style: TextStyle(fontSize: 14),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.orange.withOpacity(0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Transaction Ref:',
                    style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                  ),
                  Text(
                    transactionRef,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              setState(() {
                isProcessing = false;
              });
              Navigator.pop(context); // Close dialog
            },
            child: const Text('CANCEL', style: TextStyle(color: Colors.red)),
          ),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(context); // Close dialog
              setState(() {
                isProcessing = true;
              });
              // Payment confirmed - save to database
              await _savePaymentToDatabase(
                transactionRef,
                'upi',
                '{"upi_app": "$selectedUpiApp", "transaction_ref": "$transactionRef"}',
              );
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
            child: const Text('YES, PAYMENT DONE'),
          ),
        ],
      ),
    );
  }

  String _getAppDisplayName(String app) {
    switch (app) {
      case 'gpay':
        return 'Google Pay';
      case 'phonepe':
        return 'PhonePe';
      case 'paytm':
        return 'Paytm';
      default:
        return 'UPI App';
    }
  }

  Future<void> _processCashPayment() async {
    // Cash payment - mark as paid but note it's cash
    final transactionId = 'CASH${DateTime.now().millisecondsSinceEpoch}';
    
    await _savePaymentToDatabase(
      transactionId,
      'cash',
      '{"payment_type": "cash_on_arrival"}',
    );
  }

  Future<void> _processDemoPayment() async {
    // Demo payment for web testing
    final transactionId = 'DEMO${DateTime.now().millisecondsSinceEpoch}';
    
    await _savePaymentToDatabase(
      transactionId,
      selectedPaymentMethod,
      '{"demo_payment": true}',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade50,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'Payment',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Booking Summary Card
            Container(
              width: double.infinity,
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Booking Summary',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  _buildSummaryRow(Icons.route, 'Route', '${widget.from} → ${widget.to}'),
                  _buildSummaryRow(Icons.calendar_today, 'Date', widget.date),
                  _buildSummaryRow(Icons.access_time, 'Time', widget.time),
                  _buildSummaryRow(Icons.event_seat, 'Seats', widget.seats.join(', ')),
                  const Divider(height: 24),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text(
                        'Total Amount',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        '₹${widget.amount.toInt()}',
                        style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                          color: Colors.orange,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),

            // Payment Method Selection
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.2),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Select Payment Method',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // UPI Payment (Real - Mobile Only)
                  if (!kIsWeb)
                    _buildPaymentMethodTile(
                      'upi',
                      'UPI Payment',
                      Icons.account_balance_wallet,
                      'Google Pay, PhonePe, Paytm',
                      isRecommended: true,
                    ),
                  
                  // Cash
                  _buildPaymentMethodTile(
                    'cash',
                    'Pay Cash to Driver',
                    Icons.money,
                    'Pay when you board the bus',
                  ),

                  // Demo for web
                  if (kIsWeb)
                    _buildPaymentMethodTile(
                      'demo',
                      'Demo Payment (Web Only)',
                      Icons.credit_card,
                      'For testing on web browser',
                    ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // UPI App Selection (Mobile Only)
            if (selectedPaymentMethod == 'upi' && !kIsWeb)
              _buildUPIAppSelection(),

            const SizedBox(height: 80),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.2),
              blurRadius: 10,
              offset: const Offset(0, -2),
            ),
          ],
        ),
        child: SafeArea(
          child: ElevatedButton(
            onPressed: isProcessing ? null : _processPayment,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              elevation: 2,
            ),
            child: isProcessing
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(
                      color: Colors.white,
                      strokeWidth: 2,
                    ),
                  )
                : Text(
                    'PAY ₹${widget.amount.toInt()}',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                      letterSpacing: 0.8,
                    ),
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryRow(IconData icon, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Icon(icon, size: 18, color: Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 13,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPaymentMethodTile(String value, String title, IconData icon, String subtitle, {bool isRecommended = false}) {
    final isSelected = selectedPaymentMethod == value;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedPaymentMethod = value;
        });
      },
      child: Stack(
        children: [
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: isSelected ? Colors.orange.withOpacity(0.1) : Colors.grey.shade50,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected ? Colors.orange : Colors.grey.shade300,
                width: isSelected ? 2 : 1,
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected ? Colors.orange : Colors.grey.shade200,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Icon(
                    icon,
                    color: isSelected ? Colors.white : Colors.grey.shade600,
                    size: 24,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.bold,
                          color: isSelected ? Colors.orange : Colors.black87,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          fontSize: 11,
                          color: Colors.grey.shade600,
                        ),
                      ),
                    ],
                  ),
                ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: Colors.orange, size: 24),
              ],
            ),
          ),
          if (isRecommended)
            Positioned(
              top: 0,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Text(
                  'RECOMMENDED',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUPIAppSelection() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.2),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Select UPI App',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              _buildUpiAppCard('gpay', 'Google Pay', Icons.g_mobiledata),
              _buildUpiAppCard('phonepe', 'PhonePe', Icons.phone_android),
              _buildUpiAppCard('paytm', 'Paytm', Icons.wallet),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildUpiAppCard(String appId, String appName, IconData icon) {
    final isSelected = selectedUpiApp == appId;
    return GestureDetector(
      onTap: () {
        setState(() {
          selectedUpiApp = appId;
        });
      },
      child: Container(
        width: 100,
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isSelected ? Colors.orange.withOpacity(0.1) : Colors.grey.shade100,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? Colors.orange : Colors.grey.shade300,
            width: isSelected ? 2 : 1,
          ),
        ),
        child: Column(
          children: [
            Icon(
              icon,
              size: 32,
              color: isSelected ? Colors.orange : Colors.grey.shade600,
            ),
            const SizedBox(height: 8),
            Text(
              appName,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w600,
                color: isSelected ? Colors.orange : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            if (isSelected)
              Container(
                margin: const EdgeInsets.only(top: 4),
                child: const Icon(Icons.check_circle, size: 16, color: Colors.orange),
              ),
          ],
        ),
      ),
    );
  }
}

