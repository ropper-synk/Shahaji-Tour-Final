import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'seat_selection_page.dart';
import 'settings_page.dart';
import 'payment_history_page.dart';
import 'admin_login_page.dart';
import '../services/database_helper.dart';

class ClientHomePage extends StatefulWidget {
  final String username;
  final String userRole;

  const ClientHomePage({
    super.key,
    required this.username,
    required this.userRole,
  });

  @override
  State<ClientHomePage> createState() => _ClientHomePageState();
}

class _ClientHomePageState extends State<ClientHomePage> {
  late PageController _sliderController;
  int _currentSlide = 0;
  List<Map<String, dynamic>> routes = [];
  bool isLoadingRoutes = true;
  String _selectedRouteFilter = '( सणबुर ) ढेबेवाडी कराड ते मुंबई (खाडिपुल मार्गे) बोरिवली'; // Default selection
  DateTime _selectedDate = DateTime.now();
  bool _showRoutes = false;

  @override
  void initState() {
    super.initState();
    _sliderController = PageController();
    // Auto-scroll slider every 4 seconds
    Future.delayed(const Duration(seconds: 4), _autoScrollSlider);
    _loadRoutes();
  }
  
  Future<void> _loadRoutes() async {
    try {
      // Force refresh to get latest prices from database
      final loadedRoutes = await DatabaseHelper.getAllRoutes(forceRefresh: true);
      print('✅ Loaded ${loadedRoutes.length} routes from database');
      if (loadedRoutes.isNotEmpty) {
        print('📋 Routes:');
        for (var route in loadedRoutes) {
          print('  - ${route['from']} → ${route['to']} (ID: ${route['id']})');
        }
      }
      setState(() {
        routes = loadedRoutes;
        isLoadingRoutes = false;
      });
    } catch (e) {
      print('❌ Error loading routes: $e');
      setState(() {
        isLoadingRoutes = false;
      });
    }
  }
  
  void _autoScrollSlider() {
    if (!mounted) return;
    
    _currentSlide = (_currentSlide + 1) % 3; // 3 slides
    _sliderController.animateToPage(
      _currentSlide,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
    
    // Schedule next auto-scroll
    Future.delayed(const Duration(seconds: 4), _autoScrollSlider);
  }

  void _showBookingBottomSheet(BuildContext context, Map<String, dynamic> route, DateTime travelDate) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => BookingBottomSheet(
        route: route,
        travelDate: travelDate,
        selectedRouteFilter: _selectedRouteFilter,
      ),
    );
  }

  @override
  void dispose() {
    _sliderController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey.shade400,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: AppBar(
          backgroundColor: Colors.white,
          elevation: 3,
          shadowColor: Colors.grey.withOpacity(0.4),
          leading: Padding(
            padding: const EdgeInsets.all(8.0),
            child: Image.asset(
              'public/applogo.png',
              fit: BoxFit.contain,
            ),
          ),
          title: const Text(
            'Shahaji Tour and Travel',
            style: TextStyle(
              color: Colors.black87,
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          centerTitle: false,
          actions: [
            Builder(
              builder: (context) => IconButton(
                icon: const Icon(Icons.menu, color: Colors.black87, size: 28),
                onPressed: () {
                  Scaffold.of(context).openEndDrawer();
                },
              ),
            ),
          ],
        ),
      ),
      endDrawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: [
            Container(
              height: 140,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [
                    Colors.orange.shade400,
                    Colors.deepOrange.shade600,
                  ],
                ),
              ),
              padding: const EdgeInsets.fromLTRB(16, 40, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
              children: [
                  Image.asset(
                    'public/applogo.png',
                    height: 40,
                    fit: BoxFit.contain,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'Shahaji Tour and Travel',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    widget.username,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 12,
                    ),
            ),
          ],
        ),
            ),
            _buildDrawerItem(Icons.home, 'Home', () {
              Navigator.pop(context);
            }),
            _buildDrawerItem(Icons.photo_library, 'Gallery', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Gallery clicked')),
              );
            }),
            _buildDrawerItem(Icons.feedback, 'Feedback', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Feedback clicked')),
              );
            }),
            _buildDrawerItem(Icons.info, 'About Us', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('About Us clicked')),
              );
            }),
            _buildDrawerItem(Icons.contact_phone, 'Contact Us', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Contact Us clicked')),
              );
            }),
            _buildDrawerItem(Icons.description, 'Terms and Condition', () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Terms and Condition clicked')),
              );
            }),
            const Divider(),
            _buildDrawerItem(Icons.admin_panel_settings, 'Admin Section', () {
              Navigator.pop(context);
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const AdminLoginPage()),
              ).then((_) => _loadRoutes());
            }),

          ],
        ),
      ),
      body: _buildHomePage(),
    );
  }

  // Home Page
  Widget _buildHomePage() {
    return Container(
      color: Colors.grey.shade400,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 8),
          
          // Image Slider - Advertise Card
          Container(
            height: 140,
            margin: const EdgeInsets.symmetric(horizontal: 16),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              boxShadow: [
                BoxShadow(
                  color: Colors.orange.withOpacity(0.3),
                  blurRadius: 15,
                  spreadRadius: 3,
                  offset: const Offset(0, 6),
                ),
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 10,
                  spreadRadius: 1,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: PageView(
                controller: _sliderController,
                children: [
                  _buildSliderImage('public/slider1.png', 'Premium Tours Available'),
                  _buildSliderImage('public/slider2.png', 'Special Offers This Week'),
                  _buildSliderImage('public/slider3.png', 'Book Your Dream Tour'),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),

          // Destination Filter Radio Buttons
          _buildDestinationFilter(),
          const SizedBox(height: 8),

          // Calendar - Made more compact
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: CustomCalendar(
              selectedDate: _selectedDate,
              onDateSelected: (date) {
                setState(() {
                  _selectedDate = date;
                  _showRoutes = false; // Hide routes when date changes until search is clicked
                });
              },
            ),
          ),
          const SizedBox(height: 12),

          // Search Button
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: () {
                  final filteredRoutes = _getFilteredRoutes();
                  // If filtered routes are empty, try to use all routes
                  final routesToUse = filteredRoutes.isNotEmpty ? filteredRoutes : routes;
                  
                  if (routesToUse.isNotEmpty) {
                    final route = routesToUse.first;
                    // Check if route has times
                    if (route['times'] == null || (route['times'] as List).isEmpty) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('This route has no available timings'),
                          backgroundColor: Colors.orange,
                        ),
                      );
                      return;
                    }
                    
                    Navigator.push(
                      context,
                      MaterialPageRoute(
                        builder: (context) => SeatSelectionPage(
                          routeId: route['id'],
                          from: route['from'],
                          to: route['to'],
                          date: '${_selectedDate.day}/${_selectedDate.month}/${_selectedDate.year}',
                          time: route['times'][0], // Default to first time
                          passengers: 6, // Default max passengers
                          seaterPrice: route['seater_price']?.toString() ?? route['price'].toString().replaceAll('₹', '').replaceAll(',', ''),
                          sleeperPrice: route['sleeper_price']?.toString() ?? route['price'].toString().replaceAll('₹', '').replaceAll(',', ''),
                          selectedRouteFilter: _selectedRouteFilter, // Pass the selected destination option
                        ),
                      ),
                    );
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('No buses found. Please check back later.'),
                        backgroundColor: Colors.orange,
                      ),
                    );
                  }
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 2,
                  padding: EdgeInsets.zero,
                  alignment: Alignment.center,
                ),
                child: const Center(
                  child: Text(
                    'Confirm',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRoutesSection() {
    if (!_showRoutes) return const SizedBox.shrink();
    
    return Expanded(
      child: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
                  const Text(
                    'Book Tickets',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    'Daily Routes',
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.grey.shade600,
                    ),
                  ),
                  const SizedBox(height: 16),
                  
                  // Routes dynamically loaded from database
                  isLoadingRoutes
                      ? const Center(
                          child: Padding(
                            padding: EdgeInsets.all(20),
                            child: CircularProgressIndicator(color: Colors.orange),
                          ),
                        )
                      : routes.isEmpty
                          ? Center(
                              child: Padding(
                                padding: const EdgeInsets.all(20),
                                child: Column(
                                  children: [
                                    Icon(Icons.route_outlined, size: 60, color: Colors.grey.shade400),
                                    const SizedBox(height: 12),
                                    Text(
                                      'No routes available',
                                      style: TextStyle(
                                        fontSize: 16,
                                        color: Colors.grey.shade600,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          : Column(
                              children: [
                                for (int i = 0; i < _getFilteredRoutes().length; i += 2)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 12),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: _buildRouteCard(
                                            _getFilteredRoutes()[i]['from'],
                                            _getFilteredRoutes()[i]['to'],
                                            _getFilteredRoutes()[i]['price'],
                                            _getFilteredRoutes()[i]['duration'] ?? '45 min',
                                            () => _showBookingBottomSheet(context, _getFilteredRoutes()[i], _selectedDate),
                                          ),
                                        ),
                                        if (i + 1 < _getFilteredRoutes().length) ...[
                                          const SizedBox(width: 12),
                                          Expanded(
                                            child: _buildRouteCard(
                                              _getFilteredRoutes()[i + 1]['from'],
                                              _getFilteredRoutes()[i + 1]['to'],
                                              _getFilteredRoutes()[i + 1]['price'],
                                              _getFilteredRoutes()[i + 1]['duration'] ?? '45 min',
                                              () => _showBookingBottomSheet(context, _getFilteredRoutes()[i + 1], _selectedDate),
                                            ),
                                          ),
                                        ] else
                                          const Expanded(child: SizedBox()),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                      ],
                    ),
                  ),
                ),
              );
  }

  List<Map<String, dynamic>> _getFilteredRoutes() {
    print('🔍 Filtering routes with filter: $_selectedRouteFilter');
    print('🔍 Total routes available: ${routes.length}');
    
    if (_selectedRouteFilter == '( सणबुर ) ढेबेवाडी कराड ते मुंबई (खाडिपुल मार्गे) बोरिवली') {
      // Filter for routes from Sunbur to Mumbai (or any route starting from Sunbur)
      final filtered = routes.where((route) {
        final from = route['from'].toString().toLowerCase();
        final to = route['to'].toString().toLowerCase();
        return (from.contains('sunbur') || from.contains('सनबुर') || from.contains('सणबुर')) && 
               (to.contains('mumbai') || to.contains('मुंबई') || to.contains('borivali') || to.contains('बोरिवली') || to.contains('kalamboli') || to.contains('satara'));
      }).toList();
      print('🔍 Filtered routes (Sunbur → Mumbai): ${filtered.length}');
      
      // If no exact match, return routes starting from Sunbur
      if (filtered.isEmpty) {
        final fallback = routes.where((route) {
          final from = route['from'].toString().toLowerCase();
          return from.contains('sunbur') || from.contains('सनबुर') || from.contains('सणबुर');
        }).toList();
        print('🔍 Fallback routes (from Sunbur): ${fallback.length}');
        return fallback;
      }
      return filtered;
    } else {
      // Filter for routes from Mumbai to Sunbur (or any route starting from Mumbai)
      final filtered = routes.where((route) {
        final from = route['from'].toString().toLowerCase();
        final to = route['to'].toString().toLowerCase();
        return (from.contains('mumbai') || from.contains('मुंबई') || from.contains('borivali') || from.contains('बोरिवली') || from.contains('charakop') || from.contains('चारकोप')) && 
               (to.contains('sunbur') || to.contains('सनबुर') || to.contains('सणबुर') || to.contains('kalamboli') || to.contains('satara') || to.contains('karad') || to.contains('कराड'));
      }).toList();
      print('🔍 Filtered routes (Mumbai → Sunbur): ${filtered.length}');
      
      // If no exact match, return routes starting from Mumbai
      if (filtered.isEmpty) {
        final fallback = routes.where((route) {
          final from = route['from'].toString().toLowerCase();
          return from.contains('mumbai') || from.contains('मुंबई') || from.contains('borivali') || from.contains('बोरिवली');
        }).toList();
        print('🔍 Fallback routes (from Mumbai): ${fallback.length}');
        return fallback;
      }
      return filtered;
    }
  }

  Widget _buildDestinationFilter() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Select Destination',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 6),
          Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 5,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Column(
              children: [
                RadioListTile<String>(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  title: const Text(
                    '( सणबुर ) ढेबेवाडी कराड ते मुंबई (खाडिपुल मार्गे) बोरिवली',
                    style: TextStyle(fontSize: 16),
                  ),
                  value: '( सणबुर ) ढेबेवाडी कराड ते मुंबई (खाडिपुल मार्गे) बोरिवली',
                  groupValue: _selectedRouteFilter,
                  activeColor: Colors.orange,
                  onChanged: (value) {
                    setState(() {
                      _selectedRouteFilter = value!;
                    });
                  },
                ),
                const Divider(height: 1),
                RadioListTile<String>(
                  dense: true,
                  contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 0),
                  title: const Text(
                    '(मुंबई ) चारकोप बोरिवली (खाडिपुल मार्गे) कराड ढेबेवाडी (सणबुर )',
                    style: TextStyle(fontSize: 16),
                  ),
                  value: '(मुंबई ) चारकोप बोरिवली (खाडिपुल मार्गे) कराड ढेबेवाडी (सणबुर )',
                  groupValue: _selectedRouteFilter,
                  activeColor: Colors.orange,
                  onChanged: (value) {
                    setState(() {
                      _selectedRouteFilter = value!;
                    });
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSliderImage(String imagePath, String text) {
    return Stack(
          fit: StackFit.expand,
          children: [
        Image.asset(
                  imagePath,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.orange.shade400,
                    Colors.deepOrange.shade600,
                  ],
                ),
              ),
              child: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.tour, size: 60, color: Colors.white),
                    const SizedBox(height: 12),
                    Text(
                      text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
                    );
                  },
                ),
        // Gradient overlay
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [
                Colors.transparent,
                Colors.black.withOpacity(0.7),
              ],
            ),
          ),
        ),
        // Text
            Positioned(
          bottom: 16,
          left: 16,
          right: 16,
          child: Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.bold,
              shadows: [
                Shadow(
                  offset: Offset(0, 2),
                  blurRadius: 4,
                  color: Colors.black54,
            ),
          ],
        ),
            textAlign: TextAlign.center,
      ),
        ),
      ],
    );
  }

  Widget _buildDrawerItem(IconData icon, String title, VoidCallback onTap, {bool isLogout = false}) {
    return ListTile(
      dense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 2),
      leading: Icon(
        icon,
        color: isLogout ? Colors.red : Colors.orange,
        size: 20,
      ),
      title: Text(
        title,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w500,
          color: isLogout ? Colors.red : Colors.black87,
        ),
      ),
      onTap: onTap,
      trailing: Icon(
        Icons.chevron_right,
        color: Colors.grey.shade400,
        size: 18,
      ),
    );
  }

  Widget _buildRouteCard(String from, String to, String price, String duration, VoidCallback onTap) {
    final now = DateTime.now();
    final monthNames = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    // Use selected date if available, otherwise today
    final displayDate = _selectedDate;
    final dateStr = '${displayDate.day} ${monthNames[displayDate.month - 1]} ${displayDate.year}';

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Colors.white,
              Colors.orange.shade50,
            ],
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: Colors.orange.withOpacity(0.3),
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.orange.withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 3,
              offset: const Offset(0, 8),
            ),
            BoxShadow(
              color: Colors.black.withOpacity(0.1),
              blurRadius: 10,
              spreadRadius: 1,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: const EdgeInsets.all(36),
          child: Column(
            children: [
              // Route Header with gradient accent
              Container(
                padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 20),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [Colors.orange.shade400, Colors.deepOrange.shade600],
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.directions_bus, color: Colors.white, size: 24),
                    const SizedBox(width: 12),
                    const Text(
                      'Available Route',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              
              // From and To Cities
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // From City
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.orange.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.trip_origin, color: Colors.orange, size: 32),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          from,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            letterSpacing: 0.3,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 16),
                  // Arrow with container
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [Colors.orange.shade400, Colors.deepOrange.shade600],
                      ),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: Colors.orange.withOpacity(0.4),
                          blurRadius: 8,
                          spreadRadius: 1,
                        ),
                      ],
                    ),
                    child: const Icon(Icons.arrow_forward, color: Colors.white, size: 24),
                  ),
                  const SizedBox(width: 16),
                  // To City
                  Expanded(
                    child: Column(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(18),
                          decoration: BoxDecoration(
                            color: Colors.deepOrange.withOpacity(0.15),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.location_on, color: Colors.deepOrange, size: 32),
                        ),
                        const SizedBox(height: 18),
                        Text(
                          to,
                          style: const TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.black87,
                            letterSpacing: 0.3,
                          ),
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              
              // Divider with gradient effect
              Container(
                height: 1,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      Colors.transparent,
                      Colors.orange.withOpacity(0.5),
                      Colors.transparent,
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 24),
              
              // Date Display with enhanced styling
              Container(
                padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 20),
                decoration: BoxDecoration(
                  color: Colors.grey.shade100,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: Colors.grey.shade300,
                    width: 1,
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(8),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(Icons.calendar_today, color: Colors.orange, size: 20),
                    ),
                    const SizedBox(width: 12),
                    Text(
                      dateStr,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Colors.grey.shade800,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BookingBottomSheet extends StatefulWidget {
  final Map<String, dynamic> route;
  final DateTime travelDate;
  final String? selectedRouteFilter;

  const BookingBottomSheet({
    super.key,
    required this.route,
    required this.travelDate,
    this.selectedRouteFilter,
  });

  @override
  State<BookingBottomSheet> createState() => _BookingBottomSheetState();
}

class _BookingBottomSheetState extends State<BookingBottomSheet> {
  late DateTime selectedDate;
  late DateTime focusedMonth;
  String? selectedTime;
  int passengers = 1;

  @override
  void initState() {
    super.initState();
    selectedDate = widget.travelDate;
    focusedMonth = widget.travelDate;
  }

  @override
  Widget build(BuildContext context) {
    final availableTimes = List<String>.from(widget.route['times']);

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.only(
          topLeft: Radius.circular(25),
          topRight: Radius.circular(25),
        ),
      ),
      child: Column(
        children: [
          // Handle bar
          Center(
            child: Container(
              margin: const EdgeInsets.only(top: 12, bottom: 8),
              width: 50,
              height: 5,
              decoration: BoxDecoration(
                color: Colors.grey.shade300,
                borderRadius: BorderRadius.circular(10),
              ),
            ),
          ),
          
          // Header
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '${widget.route['from']} → ${widget.route['to']}',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.black87,
                      ),
                    ),
                    Text(
                      widget.route['duration'] ?? '45 min',
                      style: TextStyle(
                        fontSize: 13,
                        color: Colors.grey.shade600,
                      ),
                    ),
                  ],
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: Colors.orange.shade50,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: Colors.orange.shade200),
                  ),
                  child: Text(
                    widget.route['price'],
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.orange.shade800,
                    ),
                  ),
                ),
              ],
            ),
          ),
          
          const Divider(),
          
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Custom Calendar
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.grey.withOpacity(0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Column(
                      children: [
                        // Month Header
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          decoration: const BoxDecoration(
                            color: Color(0xFF263238), // Dark Blue/Grey
                            borderRadius: BorderRadius.only(
                              topLeft: Radius.circular(16),
                              topRight: Radius.circular(16),
                            ),
                          ),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceBetween,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.chevron_left, color: Colors.white),
                                onPressed: () {
                                  setState(() {
                                    focusedMonth = DateTime(focusedMonth.year, focusedMonth.month - 1);
                                  });
                                },
                              ),
                              Text(
                                '${_getMonthName(focusedMonth.month).toUpperCase()} ${focusedMonth.year}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 1.2,
                                ),
                              ),
                              IconButton(
                                icon: const Icon(Icons.chevron_right, color: Colors.white),
                                onPressed: () {
                                  setState(() {
                                    focusedMonth = DateTime(focusedMonth.year, focusedMonth.month + 1);
                                  });
                                },
                              ),
                            ],
                          ),
                        ),
                        // Days Header
                        Container(
                          padding: const EdgeInsets.symmetric(vertical: 12),
                          color: Colors.deepOrange, // Orange
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.spaceAround,
                            children: ['S', 'M', 'T', 'W', 'Th', 'F', 'S']
                                .map((day) => SizedBox(
                                      width: 30,
                                      child: Text(
                                        day,
                                        textAlign: TextAlign.center,
                                        style: const TextStyle(
                                          color: Colors.white,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ))
                                .toList(),
                          ),
                        ),
                        // Days Grid
                        Padding(
                          padding: const EdgeInsets.all(8.0),
                          child: _buildCalendarGrid(),
                        ),
                      ],
                    ),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Time Selection
                  const Text(
                    'Select Time',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: availableTimes.map((time) {
                      final isSelected = selectedTime == time;
                      return GestureDetector(
                        onTap: () => setState(() => selectedTime = time),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                          decoration: BoxDecoration(
                            color: isSelected ? Colors.orange : Colors.white,
                            borderRadius: BorderRadius.circular(10),
                            border: Border.all(
                              color: isSelected ? Colors.orange : Colors.grey.shade300,
                            ),
                          ),
                          child: Text(
                            time,
                            style: TextStyle(
                              fontWeight: FontWeight.w500,
                              color: isSelected ? Colors.white : Colors.black87,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  
                  const SizedBox(height: 24),
                  
                  // Passengers
                  const Text(
                    'Passengers',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: Colors.black87,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.grey.shade200),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Number of seats',
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.black87,
                          ),
                        ),
                        Row(
                          children: [
                            IconButton(
                              onPressed: passengers > 1
                                  ? () => setState(() => passengers--)
                                  : null,
                              icon: const Icon(Icons.remove_circle_outline),
                              color: Colors.orange,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(8),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Text(
                                '$passengers',
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            IconButton(
                              onPressed: passengers < 10
                                  ? () => setState(() => passengers++)
                                  : null,
                              icon: const Icon(Icons.add_circle_outline),
                              color: Colors.orange,
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          
          // Bottom Action
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.1),
                  blurRadius: 10,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (selectedTime != null)
                    ? () {
                        Navigator.pop(context); // Close bottom sheet
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => SeatSelectionPage(
                              routeId: widget.route['id'],
                              from: widget.route['from'],
                              to: widget.route['to'],
                              date: '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                              time: selectedTime!,
                              passengers: passengers,
                              seaterPrice: widget.route['seater_price']?.toString() ?? widget.route['price'].replaceAll('₹', ''),
                              sleeperPrice: widget.route['sleeper_price']?.toString() ?? widget.route['price'].replaceAll('₹', ''),
                              selectedRouteFilter: widget.selectedRouteFilter,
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
                  elevation: 0,
                ),
                child: const Text(
                  'SELECT SEATS',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final daysInMonth = DateUtils.getDaysInMonth(focusedMonth.year, focusedMonth.month);
    final firstDayOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final firstWeekday = firstDayOfMonth.weekday;
    
    final List<Widget> dayWidgets = [];
    
    // Empty slots for days before the first day of the month
    for (int i = 0; i < (firstWeekday % 7); i++) {
      dayWidgets.add(const SizedBox());
    }
    
    for (int i = 1; i <= daysInMonth; i++) {
      final date = DateTime(focusedMonth.year, focusedMonth.month, i);
      final isSelected = DateUtils.isSameDay(date, selectedDate);
      final isToday = DateUtils.isSameDay(date, DateTime.now());
      
      dayWidgets.add(
        GestureDetector(
          onTap: () {
            setState(() {
              selectedDate = date;
            });
          },
          child: Container(
            margin: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: isSelected ? Colors.orange : (isToday ? Colors.orange.shade100 : Colors.transparent),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$i',
                style: TextStyle(
                  color: isSelected ? Colors.white : Colors.black87,
                  fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      );
    }
    
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      children: dayWidgets,
    );
  }

  String _getMonthName(int month) {
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return monthNames[month - 1];
  }
}

class CustomCalendar extends StatefulWidget {
  final DateTime selectedDate;
  final Function(DateTime) onDateSelected;

  const CustomCalendar({
    super.key,
    required this.selectedDate,
    required this.onDateSelected,
  });

  @override
  State<CustomCalendar> createState() => _CustomCalendarState();
}

class _CustomCalendarState extends State<CustomCalendar> {
  late DateTime focusedMonth;

  @override
  void initState() {
    super.initState();
    focusedMonth = widget.selectedDate;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Month Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 4),
            decoration: const BoxDecoration(
              color: Color(0xFF263238), // Dark Blue/Grey
              borderRadius: BorderRadius.only(
                topLeft: Radius.circular(16),
                topRight: Radius.circular(16),
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton(
                  icon: const Icon(Icons.chevron_left, color: Colors.white, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      focusedMonth = DateTime(focusedMonth.year, focusedMonth.month - 1);
                    });
                  },
                ),
                Text(
                  '${_getMonthName(focusedMonth.month).toUpperCase()} ${focusedMonth.year}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.8,
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.chevron_right, color: Colors.white, size: 16),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onPressed: () {
                    setState(() {
                      focusedMonth = DateTime(focusedMonth.year, focusedMonth.month + 1);
                    });
                  },
                ),
              ],
            ),
          ),
          // Days Header
          Container(
            padding: const EdgeInsets.symmetric(vertical: 3),
            color: Colors.deepOrange, // Orange
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: ['S', 'M', 'T', 'W', 'Th', 'F', 'S']
                  .map((day) => SizedBox(
                        width: 25,
                        child: Text(
                          day,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ))
                  .toList(),
            ),
          ),
          // Days Grid
          Padding(
            padding: const EdgeInsets.all(3.0),
            child: _buildCalendarGrid(),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendarGrid() {
    final daysInMonth = DateUtils.getDaysInMonth(focusedMonth.year, focusedMonth.month);
    final firstDayOfMonth = DateTime(focusedMonth.year, focusedMonth.month, 1);
    final firstWeekday = firstDayOfMonth.weekday;
    
    final List<Widget> dayWidgets = [];
    
    // Empty slots for days before the first day of the month
    for (int i = 0; i < (firstWeekday % 7); i++) {
      dayWidgets.add(const SizedBox());
    }
    
    for (int i = 1; i <= daysInMonth; i++) {
      final date = DateTime(focusedMonth.year, focusedMonth.month, i);
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final isPast = date.isBefore(today);
      final isSelected = DateUtils.isSameDay(date, widget.selectedDate);
      final isToday = DateUtils.isSameDay(date, now);
      
      dayWidgets.add(
        GestureDetector(
          onTap: isPast ? null : () {
            widget.onDateSelected(date);
          },
          child: Container(
            margin: const EdgeInsets.all(0.5),
            decoration: BoxDecoration(
              color: isSelected ? Colors.orange : (isToday ? Colors.orange.shade100 : Colors.transparent),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$i',
                style: TextStyle(
                  fontSize: 11,
                  color: isPast 
                      ? Colors.grey.shade300 
                      : (isSelected ? Colors.white : Colors.black87),
                  fontWeight: isSelected || isToday ? FontWeight.bold : FontWeight.normal,
                ),
              ),
            ),
          ),
        ),
      );
    }
    
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 7,
      childAspectRatio: 1.8, // Make cells smaller
      children: dayWidgets,
    );
  }

  String _getMonthName(int month) {
    const monthNames = [
      'January', 'February', 'March', 'April', 'May', 'June',
      'July', 'August', 'September', 'October', 'November', 'December'
    ];
    return monthNames[month - 1];
  }
}
