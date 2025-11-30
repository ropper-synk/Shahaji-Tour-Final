import 'package:flutter/material.dart';
import 'package:bookmycar/services/database_helper.dart';
import 'package:shared_preferences/shared_preferences.dart';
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
  final String? selectedRouteFilter; // Selected destination option from home page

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
    this.selectedRouteFilter,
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
  
  // Dynamic prices fetched from backend
  String seaterPrice = '500';
  String sleeperPrice = '800';
  bool isLoadingPrices = true;

  @override
  void initState() {
    super.initState();
    // Initialize with widget prices as fallback
    seaterPrice = widget.seaterPrice;
    sleeperPrice = widget.sleeperPrice;
    _fetchRoutePrices();
    _fetchBookedSeats();
  }
  
  Future<void> _fetchRoutePrices() async {
    try {
      final route = await DatabaseHelper.getRouteById(widget.routeId);
      if (route != null && mounted) {
        setState(() {
          seaterPrice = route['seater_price']?.toString() ?? widget.seaterPrice;
          sleeperPrice = route['sleeper_price']?.toString() ?? widget.sleeperPrice;
          isLoadingPrices = false;
        });
        print('✅ Updated prices from backend - Seater: ₹$seaterPrice, Sleeper: ₹$sleeperPrice');
      } else {
        setState(() {
          isLoadingPrices = false;
        });
      }
    } catch (e) {
      print('⚠️ Error fetching route prices: $e');
      setState(() {
        isLoadingPrices = false;
      });
    }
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
    // Prevent selection of booked seats
    if (bookedSeats.contains(seatNumber)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('ही सीट आधीच बुक आहे'),
          duration: Duration(seconds: 2),
          backgroundColor: Colors.red,
        ),
      );
      return;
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
      return Colors.red; // Booked (red after payment)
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
           totalPrice += double.parse(seaterPrice);
         } else {
           totalPrice += double.parse(sleeperPrice);
         }
      } else {
         // Default fallback logic if naming is ambiguous, but based on layout:
         // Seater: V1, 1, 2...
         // Sleeper: A1, A, B...
         if (seat.startsWith('V') || int.tryParse(seat) != null) {
           totalPrice += double.parse(seaterPrice);
         } else {
           totalPrice += double.parse(sleeperPrice);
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
    
    double seatSize = isMobile ? calculatedSeatSize.clamp(16.0, 28.0) : 40.0;
    double sleeperWidth = isMobile ? 28.0 : 40.0;
    double sleeperHeight = isMobile ? 44.0 : 60.0;

    return Scaffold(
      backgroundColor: Colors.grey.shade400,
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
              widget.selectedRouteFilter ?? '${widget.from} ते ${widget.to}',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            Text(
              widget.date,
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
            
            // Price Buttons - Spanning both sections
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  // Seat Price Button
                  SizedBox(
                    height: 26,
                    child: ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        disabledBackgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                        elevation: 2,
                        minimumSize: const Size(0, 26),
                      ),
                      child: Text(
                        '₹$seaterPrice',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Sleeper Price Button
                  SizedBox(
                    height: 26,
                    child: ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        disabledBackgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 0),
                        elevation: 2,
                        minimumSize: const Size(0, 26),
                      ),
                      child: Text(
                        '₹$sleeperPrice',
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                  // Add Button
                  SizedBox(
                    height: 26,
                    child: ElevatedButton(
                      onPressed: null,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.orange,
                        disabledBackgroundColor: Colors.orange,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(6),
                        ),
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 0),
                        elevation: 2,
                        minimumSize: const Size(0, 26),
                      ),
                      child: const Text(
                        'Add',
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            
            // Seats Layout
            Padding(
              padding: EdgeInsets.symmetric(horizontal: horizontalPadding),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Seating Section (V1-V12, 1-24)
                  Expanded(
                    flex: 1,
                    child: Column(
                      children: [
                        Container(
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
                            border: Border.all(color: Colors.black, width: 3.0),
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
                              
                              return Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  // Driver seat text above seats 1 and 2
                                  if (index == 0)
                                    Padding(
                                      padding: const EdgeInsets.only(bottom: 4),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const SizedBox(width: 17), // Align with V seat gap
                                          const SizedBox(width: 17), // V seat width space
                                          Text(
                                            'Driver Seat',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: Colors.grey.shade700,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  Row(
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
                                  ),
                                ],
                              );
                            },
                          ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(width: sectionSpacing),

                  // Sleeper Section (U1-U10)
                  Expanded(
                    flex: 1,
                    child: Column(
                      children: [
                        Container(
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
                            border: Border.all(color: Colors.black, width: 3.0),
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
                      ],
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
              // Amenities and Cancellation Policy Buttons
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: OutlinedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Amenities: AC, WiFi, Charging Points, Reading Light'),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Colors.black87, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        ),
                        child: const Text(
                          'Amenities',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 40,
                      child: OutlinedButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('Cancellation Policy: Free cancellation up to 24 hours before departure'),
                              duration: Duration(seconds: 3),
                            ),
                          );
                        },
                        style: OutlinedButton.styleFrom(
                          backgroundColor: Colors.white,
                          side: BorderSide(color: Colors.black87, width: 1.5),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(8),
                          ),
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 0),
                        ),
                        child: const Text(
                          'Cancellation Policy',
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              // Next Page Button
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
                                pricePerSeat: seaterPrice, // Passing seater price as base, but amount is correct
                                selectedRouteFilter: widget.selectedRouteFilter, // Pass the selected destination option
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
                  child: const Text(
                    'पुढे जा',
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
    );
  }

  Widget _buildSeat(String seatNumber, double size) {
    final isSelected = selectedSeats.contains(seatNumber);
    final isBooked = bookedSeats.contains(seatNumber);
    final isLadies = ladiesSeats.contains(seatNumber);
    
    return GestureDetector(
      onTap: isBooked ? null : () => toggleSeat(seatNumber),
      child: Container(
        width: size,
        height: size,
        margin: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          color: isBooked 
              ? Colors.red.shade600 
              : (isSelected ? Colors.green : null),
          border: isBooked 
              ? Border.all(color: Colors.red.shade800, width: 2.0)
              : (isSelected ? Border.all(color: Colors.green, width: 2.0) : null),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isBooked)
              Image.asset(
                'assets/seat_icon.png',
                width: size,
                height: size,
                color: isLadies ? getSeatColor(seatNumber) : null,
                colorBlendMode: isLadies ? BlendMode.modulate : null,
              ),
            Text(
              seatNumber,
              style: TextStyle(
                fontSize: size * 0.35, // Responsive font size
                fontWeight: FontWeight.bold,
                color: isSelected || isBooked ? Colors.white : Colors.black87,
              ),
            ),
            if (isBooked)
              Icon(
                Icons.block,
                size: size * 0.4,
                color: Colors.white,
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
      onTap: isBooked ? null : () => toggleSeat(seatNumber),
      child: Container(
        width: width,
        height: height,
        margin: const EdgeInsets.all(0),
        decoration: BoxDecoration(
          color: isBooked 
              ? Colors.red.shade600 
              : (isSelected ? Colors.green : null),
          border: isBooked 
              ? Border.all(color: Colors.red.shade800, width: 2.0)
              : (isSelected ? Border.all(color: Colors.green, width: 2.0) : null),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Stack(
          alignment: Alignment.center,
          children: [
            if (!isBooked)
              Image.asset(
                'assets/sleeper_icon.png',
                width: width,
                height: height,
                color: isLadies ? getSeatColor(seatNumber) : null,
                colorBlendMode: isLadies ? BlendMode.modulate : null,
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
            if (isBooked)
              Icon(
                Icons.block,
                size: width * 0.35,
                color: Colors.white,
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
