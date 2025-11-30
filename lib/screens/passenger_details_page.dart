import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:bookmycar/services/database_helper.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'ticket_page.dart';
import 'booking_details_page.dart';

class PassengerDetailsPage extends StatefulWidget {
  final int routeId;
  final String from;
  final String to;
  final String date;
  final String time;
  final List<String> selectedSeats;
  final double amount;
  final String pricePerSeat;
  final String? selectedRouteFilter; // Selected destination option from home page

  const PassengerDetailsPage({
    super.key,
    required this.routeId,
    required this.from,
    required this.to,
    required this.date,
    required this.time,
    required this.selectedSeats,
    required this.amount,
    required this.pricePerSeat,
    this.selectedRouteFilter,
  });

  @override
  State<PassengerDetailsPage> createState() => _PassengerDetailsPageState();
}

class _PassengerDetailsPageState extends State<PassengerDetailsPage> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _mobileController = TextEditingController();
  late Razorpay _razorpay;
  int? _currentBookingId; // To store booking ID for payment
  
  String? _selectedBoardingPoint;
  String? _selectedDroppingPoint;

  final List<String> _boardingPoints = [
    'चारकोप(सह्याद्री नगर)',
    'गणेश चौक',
    'महावीर नगर',
    'बीबीसी',
    'बोरिवली स्टेशन',
    'बोरिवली टाटा पावर',
    'महेंद्र गेट',
    'समता नगर',
    'मालाड',
    'शांताराम तलाव',
    'गोरेगाव (विरवाणी)',
    'गोरेगाव (चेक नाका)',
    'गोरेगाव (महानंदा)',
    'जोगेश्वरी',
    'रामवाडी',
    'शामनगर',
    'दुर्गानगर',
    'मातोश्री',
    'सीप्झ',
    'मिलिंदनगर',
    'पवई तलाव',
    'पवई रामबाग',
    'पवई IIT',
    'विक्रोळी गांधी नगर',
    'विक्रोळी सूर्य नगर',
    'विक्रोळी स्टेशन',
    'घाटकोपर श्रेयस',
    'रमाबाई',
    'छेडा नगर',
    'अमर महाल',
    'मैत्रीपार्क',
    'मानखुर्द स्टेशन',
    'मानखुर्द',
    'वाशी',
    'सानपाडा',
    'नेरूळ',
    'बेलापूर',
    'खारगर',
    'कामोठे',
    'कळंबोली',
  ];

  final List<String> _droppingPoints = [
    'सनबुर',
    'बनपुरी',
    'ढेबेवाडी',
    'गुढे',
    'तळमावले',
    'मानेगाव',
    'काढणे',
    'तारूख',
    'कुसूर',
    'कोळेवाडी',
    'कोळे',
    'घारेवाडी',
    'शिंदेवाडी',
    'विंग',
    'चचेगाव',
    'आगाशिव नगर',
    'कराड कृष्णा हॉस्पिटल',
    'कराड कोल्हापूर नाका',
    'उंब्रज',
    'काशीळ',
    'अतिथ',
    'नागठाणे',
    'सातारा',
  ];
  
  bool _isLoading = false;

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
    _nameController.dispose();
    _mobileController.dispose();
    _razorpay.clear();
    super.dispose();
  }

  void _handlePaymentSuccess(PaymentSuccessResponse response) {
    print("Payment Success: ${response.paymentId}");
    if (_currentBookingId != null) {
      _savePaymentToDatabase(
        response.paymentId ?? 'UNKNOWN',
        'razorpay',
        '{"payment_id": "${response.paymentId}", "order_id": "${response.orderId}", "signature": "${response.signature}"}',
      );
    }
  }

  void _handlePaymentError(PaymentFailureResponse response) {
    print("Payment Error: ${response.code} - ${response.message}");
    setState(() {
      _isLoading = false;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("Payment Failed: ${response.code} - ${response.message}"),
        backgroundColor: Colors.red,
      ),
    );
  }

  void _handleExternalWallet(ExternalWalletResponse response) {
    print("External Wallet: ${response.walletName}");
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("External Wallet: ${response.walletName}"),
        backgroundColor: Colors.blue,
      ),
    );
  }

  // Generate Razorpay order from backend API
  Future<String> generateOrderFromServer(int amount) async {
    // Using Shahaji Tours Backend API
    var url = Uri.parse('http://91.108.105.168:6000/api/payments/create-order'); 
    try {
      var response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({"amount": amount}),
      );
      
      if (response.statusCode == 200) {
        var order = jsonDecode(response.body);
        return order['id'];
      } else {
        throw Exception('Failed to generate order: ${response.body}');
      }
    } catch (e) {
      print("Error generating order: $e");
      // Fallback for testing if backend is not reachable
      return "order_Test${DateTime.now().millisecondsSinceEpoch}";
    }
  }

  // Helper function to format phone number for Razorpay (needs country code for OTP)
  String _formatPhoneNumberForRazorpay(String phoneNumber) {
    if (phoneNumber.isEmpty) return '';
    
    // Remove any spaces, dashes, or special characters
    String cleaned = phoneNumber.replaceAll(RegExp(r'[^\d+]'), '');
    
    // If already has +91, return as is
    if (cleaned.startsWith('+91')) {
      return cleaned;
    }
    
    // If starts with 91 (without +), add +
    if (cleaned.startsWith('91') && cleaned.length == 12) {
      return '+$cleaned';
    }
    
    // If it's a 10-digit number, add +91
    if (cleaned.length == 10 && RegExp(r'^\d{10}$').hasMatch(cleaned)) {
      return '+91$cleaned';
    }
    
    // Return cleaned number as fallback
    return cleaned;
  }

  Future<void> _startRazorpayPayment(int bookingId) async {
    _currentBookingId = bookingId;
    int amountInPaise = (widget.amount * 100).toInt();
    
    // Build prefill options - phone number is optional
    // Razorpay will automatically get card owner's phone from card details for OTP
    Map<String, dynamic> prefill = {
      'email': 'customer@gmail.com'
    };
    
    // Only add contact if phone number is provided (optional prefill)
    // Note: OTP will be sent to card owner's phone number from card details, not this prefill
    String phoneNumber = _mobileController.text.trim();
    if (phoneNumber.isNotEmpty) {
      String formattedPhone = _formatPhoneNumberForRazorpay(phoneNumber);
      print('Prefill phone: $formattedPhone (OTP will go to card owner\'s number from card details)');
      prefill['contact'] = formattedPhone;
    } else {
      print('No phone prefill - Razorpay will use card owner\'s phone from card details');
    }
    
    try {
      // 1. Call backend to generate order
      String orderId = await generateOrderFromServer(amountInPaise);
      
      // 2. Open Razorpay checkout
      // OTP will be sent to the phone number registered with the card/bank account
      var options = {
        'key': 'rzp_test_RjF9tJ7SlLGEMA',
        'amount': amountInPaise,
        'name': 'Shahaji Travelers',
        'description': 'Ticket Booking Payment',
        'order_id': orderId,
        'prefill': prefill,
        'external': {
          'wallets': ['paytm']
        }
      };

      print('Razorpay options: $options');
      _razorpay.open(options);
    } catch (e) {
      debugPrint('Error: $e');
      setState(() {
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error starting payment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _savePaymentToDatabase(String transactionId, String paymentMethod, String? paymentDetails) async {
    try {
      // Create transaction in database
      final result = await DatabaseHelper.createTransaction(
        bookingId: _currentBookingId!,
        clientId: 1, // Ideally get from prefs, but for now assuming logged in or passed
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
              bookingId: _currentBookingId!,
              receiptNumber: result['receiptNumber'],
              from: widget.from,
              to: widget.to,
              date: widget.date,
              time: widget.time,
              seats: widget.selectedSeats,
              amount: widget.amount,
              paymentMethod: paymentMethod,
              transactionId: transactionId,
            ),
          ),
        );
      } else {
        setState(() {
          _isLoading = false;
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
        _isLoading = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error saving payment: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  Future<void> _processBooking() async {
    if (!_formKey.currentState!.validate()) {
      return;
    }

    setState(() => _isLoading = true);

    try {
      final prefs = await SharedPreferences.getInstance();
      final clientId = prefs.getInt('clientId');

      if (clientId == null) {
        // if (mounted) {
        //   ScaffoldMessenger.of(context).showSnackBar(
        //     const SnackBar(
        //       content: Text('Please login first'),
        //       backgroundColor: Colors.red,
        //     ),
        //   );
        //   Navigator.pop(context); // Go back to seat selection
        // }
        // return;
      }

      // Parse date from DD/MM/YYYY to YYYY-MM-DD
      final dateParts = widget.date.split('/');
      final formattedDate = '${dateParts[2]}-${dateParts[1].padLeft(2, '0')}-${dateParts[0].padLeft(2, '0')}';

      if (clientId != null) {
        // Create booking in database
        final bookingResult = await DatabaseHelper.createBooking(
          clientId: clientId,
          routeId: widget.routeId,
          travelDate: formattedDate,
          travelTime: widget.time,
          totalAmount: widget.amount,
          numPassengers: widget.selectedSeats.length,
          seats: widget.selectedSeats,
        );

        if (!mounted) return;

        if (bookingResult['success'] == true) {
          final bookingId = bookingResult['bookingId'] as int;
          // Navigate to booking details page first to show all details
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BookingDetailsPage(
                bookingId: bookingId,
                from: widget.from,
                to: widget.to,
                date: widget.date,
                time: widget.time,
                selectedSeats: widget.selectedSeats,
                amount: widget.amount,
                passengerName: _nameController.text.trim(),
                mobileNumber: _mobileController.text.trim(),
                boardingPoint: _selectedBoardingPoint,
                droppingPoint: _selectedDroppingPoint,
                onProceedToPayment: () async {
                  Navigator.pop(context); // Go back to passenger details
                  await _startRazorpayPayment(bookingId);
                },
              ),
            ),
          );
        } else {
          setState(() {
            _isLoading = false;
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(bookingResult['message'] ?? 'Failed to create booking'),
              backgroundColor: Colors.red,
            ),
          );
        }
      } else {
        // User not logged in, create booking with clientId 0 (guest user) and proceed to payment
        final bookingResult = await DatabaseHelper.createBooking(
          clientId: 0,
          routeId: widget.routeId,
          travelDate: formattedDate,
          travelTime: widget.time,
          totalAmount: widget.amount,
          numPassengers: widget.selectedSeats.length,
          seats: widget.selectedSeats,
        );

        if (!mounted) return;

        if (bookingResult['success'] == true) {
          final bookingId = bookingResult['bookingId'] as int;
          // Navigate to booking details page first to show all details
          Navigator.push(
            context,
            MaterialPageRoute(
              builder: (context) => BookingDetailsPage(
                bookingId: bookingId,
                from: widget.from,
                to: widget.to,
                date: widget.date,
                time: widget.time,
                selectedSeats: widget.selectedSeats,
                amount: widget.amount,
                passengerName: _nameController.text.trim(),
                mobileNumber: _mobileController.text.trim(),
                boardingPoint: _selectedBoardingPoint,
                droppingPoint: _selectedDroppingPoint,
                onProceedToPayment: () async {
                  Navigator.pop(context); // Go back to passenger details
                  await _startRazorpayPayment(bookingId);
                },
              ),
            ),
          );
        } else {
          if (mounted) {
            setState(() {
              _isLoading = false;
            });
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text(bookingResult['message'] ?? 'Failed to create booking'),
                backgroundColor: Colors.red,
              ),
            );
          }
        }
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    } finally {
      if (mounted) {
        // Don't set loading to false here if success, because we want to keep showing loading/payment UI
        // But if we are here, it might be error or success.
        // If success, _startRazorpayPayment handles its own state or navigation.
        // If error, we should stop loading.
        // For simplicity, we can leave it true if payment started?
        // Actually _startRazorpayPayment sets _isLoading = false on error.
        // So we can remove this finally block or be careful.
        // Let's keep it simple: if we are navigating away, it doesn't matter.
        // If we stay, we want to stop loading.
        // But _processBooking awaits _startRazorpayPayment? No, _startRazorpayPayment is async but we await it.
        // If _startRazorpayPayment opens razorpay, it returns immediately? No, open is void.
        // So we need to NOT set _isLoading = false immediately if payment started.
        // I'll remove the finally block for now and handle state in specific paths.
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade400,
      appBar: AppBar(
        backgroundColor: Colors.orange,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text(
          'प्रवासी तपशील',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [
            // Journey Summary Card
            Container(
              margin: const EdgeInsets.all(16),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.orange.withOpacity(0.1),
                    blurRadius: 10,
                    spreadRadius: 2,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: Colors.orange.withOpacity(0.2)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'बुकिंग तपशील',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange,
                      letterSpacing: 1.2,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      const Icon(Icons.directions_bus, color: Colors.orange, size: 20),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          widget.selectedRouteFilter ?? '${widget.from} → ${widget.to}',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Divider(height: 1, color: Colors.grey),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow(Icons.calendar_today, 'दिनांक', widget.date),
                          const SizedBox(height: 12),
                          _buildDetailRow(Icons.event_seat, 'सीट', widget.selectedSeats.join(", ")),
                        ],
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildDetailRow(Icons.access_time, 'वेळ', widget.time),
                          const SizedBox(height: 12),
                          _buildDetailRow(Icons.currency_rupee, 'रक्कम', '₹${widget.amount.toInt()}'),
                        ],
                      ),
                    ],
                  ),
                ],
              ),
            ),

            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'प्रवासी माहिती',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 16),
                    
                    // Full Name
                    TextFormField(
                      controller: _nameController,
                      decoration: InputDecoration(
                        labelText: 'पूर्ण नाव',
                        prefixIcon: const Icon(Icons.person_outline),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'कृपया पूर्ण नाव प्रविष्ट करा';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Mobile Number
                    TextFormField(
                      controller: _mobileController,
                      keyboardType: TextInputType.phone,
                      decoration: InputDecoration(
                        labelText: 'मोबाईल नंबर',
                        prefixIcon: const Icon(Icons.phone_android),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: BorderSide(color: Colors.grey.shade300),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                        helperText: 'OTP/सूचनांसाठी आवश्यक',
                      ),
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'कृपया मोबाईल नंबर प्रविष्ट करा';
                        }
                        if (value.length < 10) {
                          return 'कृपया वैध मोबाईल नंबर प्रविष्ट करा';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Boarding Point
                    DropdownButtonFormField<String>(
                      value: _selectedBoardingPoint,
                      decoration: InputDecoration(
                        labelText: 'मुंबई वरून बसणार',
                        prefixIcon: const Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _boardingPoints.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedBoardingPoint = newValue;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'कृपया बोर्डिंग पॉइंट निवडा';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Dropping Point
                    DropdownButtonFormField<String>(
                      value: _selectedDroppingPoint,
                      decoration: InputDecoration(
                        labelText: 'गाव वरून बसणार',
                        prefixIcon: const Icon(Icons.location_on),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        filled: true,
                        fillColor: Colors.white,
                      ),
                      items: _droppingPoints.map((String value) {
                        return DropdownMenuItem<String>(
                          value: value,
                          child: Text(value),
                        );
                      }).toList(),
                      onChanged: (newValue) {
                        setState(() {
                          _selectedDroppingPoint = newValue;
                        });
                      },
                      validator: (value) {
                        if (value == null || value.isEmpty) {
                          return 'कृपया ड्रॉपिंग पॉइंट निवडा';
                        }
                        return null;
                      },
                    ),
                    
                    const SizedBox(height: 32),
                    
                    // Submit Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _processBooking,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          elevation: 2,
                        ),
                        child: _isLoading
                            ? const CircularProgressIndicator(color: Colors.white)
                            : const Text(
                                'पेमेंटसाठी पुढे जा',
                                style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                  letterSpacing: 0.5,
                                ),
                              ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value) {
    return Row(
      children: [
        Icon(icon, size: 16, color: Colors.grey),
        const SizedBox(width: 8),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              label,
              style: const TextStyle(
                fontSize: 11,
                color: Colors.grey,
              ),
            ),
            Text(
              value,
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: Colors.black87,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
