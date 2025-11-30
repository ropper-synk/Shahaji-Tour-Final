import 'package:flutter/material.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:bookmycar/services/database_helper.dart';

class BookingDetailsPage extends StatefulWidget {
  final int bookingId;
  final String from;
  final String to;
  final String date;
  final String time;
  final List<String> selectedSeats;
  final double amount;
  final String passengerName;
  final String mobileNumber;
  final String? boardingPoint;
  final String? droppingPoint;
  final VoidCallback? onProceedToPayment;

  const BookingDetailsPage({
    super.key,
    required this.bookingId,
    required this.from,
    required this.to,
    required this.date,
    required this.time,
    required this.selectedSeats,
    required this.amount,
    required this.passengerName,
    required this.mobileNumber,
    this.boardingPoint,
    this.droppingPoint,
    this.onProceedToPayment,
  });

  @override
  State<BookingDetailsPage> createState() => _BookingDetailsPageState();
}

class _BookingDetailsPageState extends State<BookingDetailsPage> {
  Map<String, dynamic>? _bookingDetails;
  Map<String, dynamic>? _paymentDetails;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchBookingDetails();
  }

  Future<void> _fetchBookingDetails() async {
    setState(() {
      _isLoading = true;
    });

    try {
      // Fetch booking details
      final booking = await DatabaseHelper.getBookingById(widget.bookingId);
      
      // Fetch payment details if available
      Map<String, dynamic>? payment;
      try {
        final transactions = await DatabaseHelper.getAllTransactions();
        final bookingTransactions = transactions.where((t) => t['booking_id'] == widget.bookingId).toList();
        if (bookingTransactions.isNotEmpty) {
          payment = bookingTransactions[0];
        }
      } catch (e) {
        print('Error fetching payment: $e');
      }

      setState(() {
        _bookingDetails = booking;
        _paymentDetails = payment;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching booking details: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _generatePDF() async {
    final pdf = pw.Document();

    // Use fonts that support Unicode
    final font = await PdfGoogleFonts.notoSansRegular();
    final fontBold = await PdfGoogleFonts.notoSansBold();

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        theme: pw.ThemeData.withFont(
          base: font,
          bold: fontBold,
        ),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.all(20),
                decoration: pw.BoxDecoration(
                  color: PdfColors.orange,
                  borderRadius: pw.BorderRadius.circular(10),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'Shahaji Travelers',
                          style: pw.TextStyle(
                            fontSize: 24,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                        pw.SizedBox(height: 4),
                        pw.Text(
                          'Booking Details',
                          style: const pw.TextStyle(
                            fontSize: 12,
                            color: PdfColors.white,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Text(
                          'BOOKING #${widget.bookingId}',
                          style: pw.TextStyle(
                            fontSize: 16,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.white,
                          ),
                        ),
                        if (_paymentDetails != null)
                          pw.Text(
                            'Receipt: ${_paymentDetails!['receipt_number'] ?? 'N/A'}',
                            style: const pw.TextStyle(
                              fontSize: 10,
                              color: PdfColors.white,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              
              pw.SizedBox(height: 30),
              
              // Passenger Details
              pw.Text(
                'Passenger Details',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(thickness: 2),
              pw.SizedBox(height: 10),
              
              _buildPdfRow('Full Name', widget.passengerName),
              _buildPdfRow('Mobile Number', widget.mobileNumber),
              if (widget.boardingPoint != null && widget.boardingPoint!.isNotEmpty)
                _buildPdfRow('Boarding Point', widget.boardingPoint!),
              if (widget.droppingPoint != null && widget.droppingPoint!.isNotEmpty)
                _buildPdfRow('Dropping Point', widget.droppingPoint!),
              
              pw.SizedBox(height: 20),
              
              // Journey Details
              pw.Text(
                'Journey Details',
                style: pw.TextStyle(
                  fontSize: 18,
                  fontWeight: pw.FontWeight.bold,
                ),
              ),
              pw.Divider(thickness: 2),
              pw.SizedBox(height: 10),
              
              _buildPdfRow('From', widget.from),
              _buildPdfRow('To', widget.to),
              _buildPdfRow('Date', widget.date),
              _buildPdfRow('Time', widget.time),
              _buildPdfRow('Seats', widget.selectedSeats.join(', ')),
              _buildPdfRow('Number of Passengers', '${widget.selectedSeats.length}'),
              
              pw.SizedBox(height: 20),
              
              // Payment Details
              if (_paymentDetails != null) ...[
                pw.Text(
                  'Payment Details',
                  style: pw.TextStyle(
                    fontSize: 18,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
                pw.Divider(thickness: 2),
                pw.SizedBox(height: 10),
                
                _buildPdfRow('Receipt Number', _paymentDetails!['receipt_number']?.toString() ?? 'N/A'),
                _buildPdfRow('Transaction ID', _paymentDetails!['transaction_id']?.toString() ?? 'N/A'),
                _buildPdfRow('Payment Method', _paymentDetails!['payment_method']?.toString().toUpperCase() ?? 'N/A'),
                _buildPdfRow('Payment Status', 'SUCCESS'),
              ],
              
              pw.SizedBox(height: 20),
              
              // Total
              pw.Container(
                padding: const pw.EdgeInsets.all(15),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey200,
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(
                      'TOTAL AMOUNT',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                    pw.Text(
                      '₹${widget.amount.toInt()}',
                      style: pw.TextStyle(
                        fontSize: 22,
                        fontWeight: pw.FontWeight.bold,
                        color: PdfColors.orange,
                      ),
                    ),
                  ],
                ),
              ),
              
              pw.Spacer(),
              
              // Footer
              pw.Divider(),
              pw.SizedBox(height: 10),
              pw.Text(
                'Thank you for choosing Shahaji Travelers!',
                style: pw.TextStyle(
                  fontSize: 12,
                  fontStyle: pw.FontStyle.italic,
                ),
                textAlign: pw.TextAlign.center,
              ),
              pw.SizedBox(height: 5),
              pw.Text(
                'For queries, contact: support@shahajitravelers.com',
                style: const pw.TextStyle(
                  fontSize: 10,
                  color: PdfColors.grey700,
                ),
                textAlign: pw.TextAlign.center,
              ),
            ],
          );
        },
      ),
    );

    // Show print preview or save
    await Printing.layoutPdf(
      onLayout: (PdfPageFormat format) async => pdf.save(),
    );
  }

  pw.Widget _buildPdfRow(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: const pw.TextStyle(
              fontSize: 12,
              color: PdfColors.grey700,
            ),
          ),
          pw.Text(
            value,
            style: pw.TextStyle(
              fontSize: 12,
              fontWeight: pw.FontWeight.bold,
            ),
          ),
        ],
      ),
    );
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
          'Booking Details',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_as_pdf, color: Colors.white),
            onPressed: _isLoading ? null : _generatePDF,
            tooltip: 'Generate PDF',
          ),
        ],
      ),
      body: _isLoading
          ? const Center(
              child: CircularProgressIndicator(color: Colors.orange),
            )
          : SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Booking ID Card
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.orange,
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Booking ID',
                            style: TextStyle(
                              color: Colors.white70,
                              fontSize: 14,
                            ),
                          ),
                          Text(
                            '#${widget.bookingId}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 20),
                    
                    // Passenger Details Card
                    _buildDetailsCard(
                      'Passenger Details',
                      [
                        _buildDetailRow(Icons.person, 'Full Name', widget.passengerName),
                        _buildDetailRow(Icons.phone, 'Mobile Number', widget.mobileNumber),
                        if (widget.boardingPoint != null && widget.boardingPoint!.isNotEmpty)
                          _buildDetailRow(Icons.location_on, 'Boarding Point', widget.boardingPoint!),
                        if (widget.droppingPoint != null && widget.droppingPoint!.isNotEmpty)
                          _buildDetailRow(Icons.location_on, 'Dropping Point', widget.droppingPoint!),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Journey Details Card
                    _buildDetailsCard(
                      'Journey Details',
                      [
                        _buildDetailRow(Icons.directions_bus, 'From', widget.from),
                        _buildDetailRow(Icons.directions_bus, 'To', widget.to),
                        _buildDetailRow(Icons.calendar_today, 'Date', widget.date),
                        _buildDetailRow(Icons.access_time, 'Time', widget.time),
                        _buildDetailRow(Icons.event_seat, 'Seats', widget.selectedSeats.join(', ')),
                        _buildDetailRow(Icons.people, 'Passengers', '${widget.selectedSeats.length}'),
                      ],
                    ),
                    
                    const SizedBox(height: 16),
                    
                    // Payment Details Card
                    if (_paymentDetails != null)
                      _buildDetailsCard(
                        'Payment Details',
                        [
                          _buildDetailRow(Icons.receipt, 'Receipt Number', _paymentDetails!['receipt_number']?.toString() ?? 'N/A'),
                          _buildDetailRow(Icons.tag, 'Transaction ID', _paymentDetails!['transaction_id']?.toString() ?? 'N/A'),
                          _buildDetailRow(Icons.payment, 'Payment Method', _paymentDetails!['payment_method']?.toString().toUpperCase() ?? 'N/A'),
                          _buildDetailRow(Icons.check_circle, 'Status', 'SUCCESS', isSuccess: true),
                        ],
                      ),
                    
                    const SizedBox(height: 16),
                    
                    // Total Amount Card
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: Colors.orange, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text(
                            'Total Amount',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.black87,
                            ),
                          ),
                          Text(
                            '₹${widget.amount.toInt()}',
                            style: const TextStyle(
                              fontSize: 28,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange,
                            ),
                          ),
                        ],
                      ),
                    ),
                    
                    const SizedBox(height: 24),
                    
                    // Generate PDF Button
                    SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: _generatePDF,
                        icon: const Icon(Icons.picture_as_pdf),
                        label: const Text(
                          'Generate & Download PDF',
                          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ),
                    ),
                    
                    const SizedBox(height: 12),
                    
                    // Proceed to Payment Button (if payment not completed)
                    if (_paymentDetails == null && widget.onProceedToPayment != null)
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton.icon(
                          onPressed: widget.onProceedToPayment,
                          icon: const Icon(Icons.payment),
                          label: const Text(
                            'Proceed to Payment',
                            style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                          ),
                        ),
                      ),
                    
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildDetailsCard(String title, List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            spreadRadius: 2,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const Divider(height: 20),
          ...children,
        ],
      ),
    );
  }

  Widget _buildDetailRow(IconData icon, String label, String value, {bool isSuccess = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Icon(icon, size: 20, color: isSuccess ? Colors.green : Colors.orange),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey.shade600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: isSuccess ? Colors.green : Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

