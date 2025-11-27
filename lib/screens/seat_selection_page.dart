import 'package:flutter/material.dart';
import 'package:bookmycar/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'payment_page.dart';
import 'passenger_details_page.dart';

class SeatSelectionPage extends StatefulWidget {
  final int routeId;
  final String from;
  final String to;
  final String date;
  final String time;
  final int passengers;
  final String seaterPrice;
  final String sleeperPrice;

  const SeatSelectionPage({
    super.key,
    required this.routeId,
    required this.from,
    required this.to,
    required this.date,
    required this.time,
    required this.passengers,
    required this.seaterPrice,
    required this.sleeperPrice,
  });

  @override
  State<SeatSelectionPage> createState() => _SeatSelectionPageState();
}

class _SeatSelectionPageState extends State<SeatSelectionPage> {
  List<String> selectedSeats = [];
  List<String> bookedSeats = [];
  bool isLoadingSeats = true;
  
  // Ladies seats (will be marked by admin or system)
  final List<String> ladiesSeats = [];

  @override
  void initState() {
    super.initState();
    _fetchBookedSeats();
  }

  Future<void> _fetchBookedSeats() async {
    try {
      // Parse date from DD/MM/YYYY to YYYY-MM-DD
      final dateParts = widget.date.split('/');
      final formattedDate = '${dateParts[2]}-${dateParts[1].padLeft(2, '0')}-${dateParts[0].padLeft(2, '0')}';

      // Fetch booked seats from database
      final seats = await DatabaseHelper.getBookedSeats(
        routeId: widget.routeId,
        travelDate: formattedDate,
        travelTime: widget.time,
      );

      setState(() {
        bookedSeats = seats;
        isLoadingSeats = false;
      });

      print('✅ Loaded ${bookedSeats.length} booked seats: $bookedSeats');
    } catch (e) {
      print('❌ Error fetching booked seats: $e');
      setState(() {
        isLoadingSeats = false;
      });
    }
  }

  void toggleSeat(String seatNumber) {
    if (bookedSeats.contains(seatNumber)) {
      return; // Can't select booked seats
    }
    
    setState(() {
      if (selectedSeats.contains(seatNumber)) {
        selectedSeats.remove(seatNumber);
      } else {
        if (selectedSeats.length < 6) { // Allow up to 6 seats
          selectedSeats.add(seatNumber);
        } else {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('तुम्ही फक्त 6 सीट निवडू शकता'),
              duration: Duration(seconds: 2),
            ),
          );
        }
      }
    });
  }

  Color getSeatColor(String seatNumber) {
    if (selectedSeats.contains(seatNumber)) {
      return Colors.green; // Selected
    } else if (bookedSeats.contains(seatNumber)) {
      return Colors.grey; // Booked
    } else if (ladiesSeats.contains(seatNumber)) {
      return Colors.pink.shade300; // Ladies
    } else {
      return Colors.grey.shade400; // Available (default tint for modulate)
    }
  }

  @override
  Widget build(BuildContext context) {
    double totalPrice = 0;
    for (var seat in selectedSeats) {
      // Check if seat is sleeper (starts with A, e.g., A1, A2...) or is a single letter
      // In our layout: Sleeper seats are A1, A2... or just A, B, C...
      // Seater seats are V1, V2... or numbers 1, 2, 3...
      
      if (seat.startsWith('A') || seat.length == 1 && RegExp(r'[A-Z]').hasMatch(seat)) {
         // It's likely a sleeper based on our layout naming (A1, A, B...)
         // However, let's be more specific based on the layout code:
         // Sleepers: A1..A6, A, B, C...
         // Seaters: V1..V12, 1..24
         
         // If it starts with 'V' or is a number, it's a seater.
         if (seat.startsWith('V') || int.tryParse(seat) != null) {
           totalPrice += double.parse(widget.seaterPrice);
         } else {
           totalPrice += double.parse(widget.sleeperPrice);
         }
      } else {
         // Default fallback logic if naming is ambiguous, but based on layout:
         // Seater: V1, 1, 2...
         // Sleeper: A1, A, B...
         if (seat.startsWith('V') || int.tryParse(seat) != null) {
           totalPrice += double.parse(widget.seaterPrice);
         } else {
           totalPrice += double.parse(widget.sleeperPrice);
         }
      }
    }

    double screenWidth = MediaQuery.of(context).size.width;
    bool isMobile = screenWidth < 600;
    
    // Responsive dimensions
    // Responsive dimensions
    double horizontalPadding = isMobile ? 8.0 : 16.0;
    double sectionSpacing = isMobile ? 8.0 : 16.0;
    double seatGap = isMobile ? 4.0 : 8.0;

    // Calculate available width for the seating column content
    // Screen - Outer Padding (2x) - Section Spacing - Container Padding (2x)
    double availableWidth = (screenWidth - (horizontalPadding * 2) - sectionSpacing) / 2 - (horizontalPadding * 2);
    
    // Calculate max seat size to fit 3 seats + gaps
    // We need to fit: 3 * (seatSize + 8) + 5 (aisle gap) + 0 (seat gap)
    // 3 * seatSize + 24 + 5 <= availableWidth
    double calculatedSeatSize = (availableWidth - 17) / 3;
    
    double seatSize = isMobile ? calculatedSeatSize.clamp(20.0, 35.0) : 50.0;
    double sleeperWidth = isMobile ? 35.0 : 50.0;
    double sleeperHeight = isMobile ? 55.0 : 75.0;

    return Scaffold(
      backgroundColor: Colors.grey.shade100,
      appBar: AppBar(
        backgroundColor: const Color(0xFF263238),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Colors.white),
          onPressed: () => Navigator.pop(context),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              '${widget.from} ते ${widget.to}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '${widget.date} | ${widget.time}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
      body: isLoadingSeats
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  CircularProgressIndicator(color: Colors.orange),
                  SizedBox(height: 16),
                  Text(
                    'सीट उपलब्धता लोड करत आहे...',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey,
                    ),
                  ),
                ],
              ),
            )
          : SingleChildScrollView(
        child: Column(
          children: [
            const SizedBox(height: 16),
            
            // Booked Seats Count (if any)
            if (bookedSeats.isNotEmpty)
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: Colors.red.shade200),
                ),
                child: Row(
                  children: [
                    Icon(Icons.info_outline, color: Colors.red.shade700, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      '${bookedSeats.length} सीट आधीच बुक आहेत',
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.red.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            
            // Legend
            Container(
              margin: const EdgeInsets.symmetric(horizontal: 16),
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.withOpacity(0.1),
                    blurRadius: 8,
                    spreadRadius: 1,
                  ),
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildLegendItem(Colors.white, 'उपलब्ध', Colors.grey.shade700),
                  _buildLegendItem(Colors.green, 'निवडलेले', Colors.white),
                  _buildLegendItem(Colors.red.shade400, 'बुक केलेले', Colors.white),
                  _buildLegendItem(Colors.pink.shade100, 'महिला', Colors.grey.shade700),
                ],
              ),
            ),
            
            const SizedBox(height: 20),
            
            // Seats Layout
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Seating Section (V1-V12, 1-24)
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: EdgeInsets.all(horizontalPadding),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                        border: Border.all(color: Colors.orange.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'बैठक व्यवस्था',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 12, // 12 rows
                            separatorBuilder: (context, index) => const SizedBox(height: 1), // Vertical gap 1px
                            itemBuilder: (context, index) {
                              int rowNum = index + 1;
                              int seat1 = index * 2 + 1;
                              int seat2 = index * 2 + 2;
                              
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  // V Seat
                                  _buildSeat('V$rowNum', seatSize),
                                  
                                  // Gap between V-column and Numbered block
                                  const SizedBox(width: 17), // 17px gap
                                  
                                  // Numbered Seats
                                  Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      _buildSeat('$seat1', seatSize),
                                      const SizedBox(width: 0), // Horizontal gap 0px
                                      _buildSeat('$seat2', seatSize),
                                    ],
                                  ),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                  
                  SizedBox(width: sectionSpacing),

                  // Sleeper Section (U1-U10)
                  Expanded(
                    flex: 1,
                    child: Container(
                      padding: EdgeInsets.all(horizontalPadding),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.orange.withOpacity(0.1),
                            blurRadius: 10,
                            spreadRadius: 2,
                          ),
                        ],
                        border: Border.all(color: Colors.orange.withOpacity(0.2)),
                      ),
                      child: Column(
                        children: [
                          const Text(
                            'स्लीपर',
                            style: TextStyle(
                              color: Colors.grey,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 2,
                            ),
                          ),
                          const SizedBox(height: 16),
                          ListView.separated(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            itemCount: 6, // 6 rows
                            separatorBuilder: (context, index) => const SizedBox(height: 1),
                            itemBuilder: (context, index) {
                              int rowNum = index + 1;
                              String seat1 = String.fromCharCode(65 + index * 2); // A, C, E...
                              String seat2 = String.fromCharCode(66 + index * 2); // B, D, F...
                              return Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  _buildSleeper('A$rowNum', sleeperWidth, sleeperHeight),
                                  const SizedBox(width: 15), // Gap between A1 and A
                                  _buildSleeper(seat1, sleeperWidth, sleeperHeight),
                                  const SizedBox(width: 1), // Gap between A and B
                                  _buildSleeper(seat2, sleeperWidth, sleeperHeight),
                                ],
                              );
                            },
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
            
            const SizedBox(height: 100),
          ],
        ),
      ),
      bottomNavigationBar: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.only(
            topLeft: Radius.circular(25),
            topRight: Radius.circular(25),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.grey.withOpacity(0.3),
              blurRadius: 15,
              offset: const Offset(0, -5),
            ),
          ],
        ),
        child: SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // Selected Seats Info
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'निवडलेले सीट',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          selectedSeats.isEmpty ? "काहीही नाही" : selectedSeats.join(", "),
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '${selectedSeats.length} सीट निवडले',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        const Text(
                          'एकूण किंमत',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Colors.grey,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          totalPrice > 0 ? '₹${totalPrice.toStringAsFixed(0)}' : '₹0',
                          style: const TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: Colors.orange,
                          ),
                        ),
                        if (selectedSeats.isNotEmpty)
                        if (selectedSeats.isNotEmpty)
                          Text(
                            'Seater: ₹${widget.seaterPrice} | Sleeper: ₹${widget.sleeperPrice}',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: selectedSeats.isNotEmpty
                      ? () async {
                          // Navigate to Passenger Details Page
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => PassengerDetailsPage(
                                routeId: widget.routeId,
                                from: widget.from,
                                to: widget.to,
                                date: widget.date,
                                time: widget.time,
                                selectedSeats: selectedSeats,
                                amount: totalPrice.toDouble(),
                                pricePerSeat: widget.seaterPrice, // Passing seater price as base, but amount is correct
                              ),
                            ),
                          );
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.orange,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 2,
                  ),
                  child: Text(
                    selectedSeats.isNotEmpty
                        ? 'पुढे जा - ₹${totalPrice.toStringAsFixed(0)}'
                        : 'सीट निवडा',
                    style: const TextStyle(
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
    );
  }

  Widget _buildSeat(String seatNumber, double size) {
    final isSelected = selectedSeats.contains(seatNumber);
    final isBooked = bookedSeats.contains(seatNumber);
    final isLadies = ladiesSeats.contains(seatNumber);
    
    return GestureDetector(
      onTap: () => toggleSeat(seatNumber),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : null,
          border: isSelected ? Border.all(color: Colors.green, width: 2.0) : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              'assets/seat_icon.png',
              width: size,
              height: size,
              color: (isBooked || isLadies) ? getSeatColor(seatNumber) : null,
              colorBlendMode: (isBooked || isLadies) ? BlendMode.modulate : null,
            ),
            Text(
              seatNumber,
              style: TextStyle(
                fontSize: size * 0.35, // Responsive font size
                fontWeight: FontWeight.bold,
                color: isSelected || isBooked ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSleeper(String seatNumber, double width, double height) {
    final isSelected = selectedSeats.contains(seatNumber);
    final isBooked = bookedSeats.contains(seatNumber);
    final isLadies = ladiesSeats.contains(seatNumber);
    
    return GestureDetector(
      onTap: () => toggleSeat(seatNumber),
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          color: isSelected ? Colors.green : null,
          border: isSelected ? Border.all(color: Colors.green, width: 2.0) : null,
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            Image.asset(
              'assets/sleeper_icon.png',
              width: width,
              height: height,
              color: (isBooked || isLadies) ? getSeatColor(seatNumber) : null,
              colorBlendMode: (isBooked || isLadies) ? BlendMode.modulate : null,
              fit: BoxFit.fill,
            ),
            Text(
              seatNumber,
              style: TextStyle(
                fontSize: width * 0.3, // Responsive font size
                fontWeight: FontWeight.bold,
                color: isSelected || isBooked ? Colors.white : Colors.black87,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLegendItem(Color color, String label, Color textColor) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 16,
          height: 16,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(4),
            border: Border.all(color: Colors.grey.shade400),
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

}
