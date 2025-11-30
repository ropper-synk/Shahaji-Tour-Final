import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

class DatabaseHelper {
  // API Base URL - Using Remote Server Backend (Hostinger)
  static const String baseUrl = 'http://91.108.105.168:6000/api';

  // ... (existing code) ...

  // Mock Data Store
  static List<Map<String, dynamic>> _mockRoutes = [
    {
      'id': 1,
      'from': 'सनबुर',
      'to': 'मुंबई',
      'price': '800',
      'seater_price': '500',
      'sleeper_price': '800',
      'duration': '6h 30m',
      'times': ['06:00 AM', '09:00 PM'],
      'stops': ['Karad', 'Satara', 'Pune'],
    },
    {
      'id': 2,
      'from': 'मुंबई',
      'to': 'सनबुर',
      'price': '800',
      'seater_price': '500',
      'sleeper_price': '800',
      'duration': '6h 30m',
      'times': ['07:00 AM', '10:00 PM'],
      'stops': ['Pune', 'Satara', 'Karad'],
    },
  ];

  static bool _routesLoaded = false;

  // Method to force refresh routes from backend
  static void resetRoutesCache() {
    _routesLoaded = false;
    _mockRoutes = []; // Clear the cache completely
  }

  static Future<void> _loadRoutesFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? routesJson = prefs.getString('routes_data');
      if (routesJson != null) {
        final List<dynamic> decoded = json.decode(routesJson);
        _mockRoutes = decoded.map((e) => Map<String, dynamic>.from(e)).toList();
        print('✅ Loaded routes from SharedPreferences');
      } else {
        // First time load, save default mock data
        await _saveRoutesToPrefs();
      }
    } catch (e) {
      print('❌ Error loading routes from prefs: $e');
    }
  }

  static Future<void> _saveRoutesToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String routesJson = json.encode(_mockRoutes);
      await prefs.setString('routes_data', routesJson);
      print('✅ Saved routes to SharedPreferences');
    } catch (e) {
      print('❌ Error saving routes to prefs: $e');
    }
  }

  static Future<List<Map<String, dynamic>>> getAllRoutes({bool forceRefresh = false}) async {
    // If forceRefresh is true or cache is not loaded, try backend first
    if (forceRefresh || !_routesLoaded) {
      try {
        // Try to fetch from backend API first
        final response = await _makeRequest('GET', '/routes');
        if (response['success'] == true && response['routes'] != null) {
          final routes = List<Map<String, dynamic>>.from(response['routes']);
          // Update local cache
          _mockRoutes = routes.map<Map<String, dynamic>>((route) => Map<String, dynamic>.from({
            'id': route['id'],
            'from': route['from'],
            'to': route['to'],
            'price': route['price']?.toString().replaceAll('₹', '') ?? '800',
            'seater_price': route['seater_price']?.toString() ?? '500',
            'sleeper_price': route['sleeper_price']?.toString() ?? '800',
            'duration': route['duration'] ?? '6h 30m',
            'times': route['times'] ?? [],
            'stops': route['stops'] ?? [],
          })).toList();
          // Save to SharedPreferences as backup
          await _saveRoutesToPrefs();
          _routesLoaded = true;
          print('✅ Loaded routes from backend API');
          return _mockRoutes;
        }
      } catch (e) {
        print('⚠️ Error fetching routes from API, using local cache: $e');
      }
    }
    
    // Fallback to local cache if API fails or if already loaded and not forcing refresh
    if (!_routesLoaded) {
      await _loadRoutesFromPrefs();
      _routesLoaded = true;
    }
    return _mockRoutes;
  }

  static Future<bool> updateRoutePrices(int id, double seaterPrice, double sleeperPrice) async {
    try {
      // First, update local cache immediately for UI feedback
      final index = _mockRoutes.indexWhere((route) {
        final routeId = route['id'];
        return routeId == id || routeId.toString() == id.toString();
      });
      
      bool localUpdateSuccess = false;
      if (index != -1) {
        _mockRoutes[index]['seater_price'] = seaterPrice.toString();
        _mockRoutes[index]['sleeper_price'] = sleeperPrice.toString();
        await _saveRoutesToPrefs(); // Save to prefs as backup
        localUpdateSuccess = true;
        print('✅ Route prices updated locally: ID $id, Seater: $seaterPrice, Sleeper: $sleeperPrice');
      } else {
        print('⚠️ Route not found in local cache: ID $id');
      }
      
      // Then, try to update on the backend database
      bool backendSuccess = false;
      try {
        print('🔄 Attempting to update backend: PUT /routes/$id/prices');
        print('🔄 Payload: seater_price=$seaterPrice, sleeper_price=$sleeperPrice');
        
        final response = await _makeRequest('PUT', '/routes/$id/prices', body: {
          'seater_price': seaterPrice,
          'sleeper_price': sleeperPrice,
        });
        
        if (response['success'] == true) {
          print('✅ Route prices updated on backend: ID $id, Seater: $seaterPrice, Sleeper: $sleeperPrice');
          backendSuccess = true;
          
          // Reset cache to force reload from backend on next getAllRoutes call
          resetRoutesCache();
          
          // Small delay to ensure backend has processed the update
          await Future.delayed(const Duration(milliseconds: 300));
        } else {
          print('⚠️ Backend returned success=false: ${response['message']}');
        }
      } catch (e) {
        print('⚠️ Backend update failed: $e');
        print('⚠️ Error type: ${e.runtimeType}');
        print('⚠️ Error details: ${e.toString()}');
        print('⚠️ This might mean:');
        print('   1. Database columns (seater_price, sleeper_price) don\'t exist - run migration');
        print('   2. Backend server is not running');
        print('   3. Route ID $id doesn\'t exist in database');
      }
      
      // Return true if either update succeeded
      return backendSuccess || localUpdateSuccess;
    } catch (e) {
      print('❌ Error updating route prices: $e');
      print('❌ Stack trace: ${StackTrace.current}');
      return false;
    }
  }

  static Future<bool> updateRouteDestination(int id, String from, String to) async {
    try {
      // First, update local cache immediately for UI feedback
      final index = _mockRoutes.indexWhere((route) {
        final routeId = route['id'];
        return routeId == id || routeId.toString() == id.toString();
      });
      
      bool localUpdateSuccess = false;
      if (index != -1) {
        _mockRoutes[index]['from'] = from;
        _mockRoutes[index]['to'] = to;
        await _saveRoutesToPrefs(); // Save to prefs as backup
        localUpdateSuccess = true;
        print('✅ Route destination updated locally: ID $id, $from -> $to');
      } else {
        print('⚠️ Route not found in local cache: ID $id');
      }
      
      // Then, try to update on the backend database
      bool backendSuccess = false;
      try {
        print('🔄 Attempting to update backend: PUT /routes/$id/destination');
        print('🔄 Payload: from=$from, to=$to');
        
        final response = await _makeRequest('PUT', '/routes/$id/destination', body: {
          'from': from,
          'to': to,
        });
        
        if (response['success'] == true) {
          print('✅ Route destination updated on backend: ID $id, $from -> $to');
          backendSuccess = true;
          
          // Reset cache to force reload from backend on next getAllRoutes call
          resetRoutesCache();
          
          // Small delay to ensure backend has processed the update
          await Future.delayed(const Duration(milliseconds: 300));
        } else {
          print('⚠️ Backend returned success=false: ${response['message']}');
        }
      } catch (e) {
        print('⚠️ Backend update failed: $e');
        print('⚠️ Error type: ${e.runtimeType}');
        print('⚠️ Error details: ${e.toString()}');
      }
      
      // Return true if either update succeeded
      return backendSuccess || localUpdateSuccess;
    } catch (e) {
      print('❌ Error updating route destination: $e');
      return false;
    }
  }

  static Future<bool> updateRoute(int id, String from, String to, double price, String duration, List<String> timings, {List<String>? stops}) async {
    try {
      // Find the route in the mock list and update it
      final index = _mockRoutes.indexWhere((route) => route['id'] == id);
      if (index != -1) {
        _mockRoutes[index]['from'] = from;
        _mockRoutes[index]['to'] = to;
        _mockRoutes[index]['price'] = price.toString();
        _mockRoutes[index]['duration'] = duration;
        _mockRoutes[index]['times'] = timings;
        if (stops != null) {
          _mockRoutes[index]['stops'] = stops;
        }
        await _saveRoutesToPrefs(); // Save to prefs
        print('✅ Route updated: ID $id');
        return true;
      }
      
      // Also try to update on server if possible (keeping original logic as fallback/parallel)
      try {
        await _makeRequest('PUT', '/routes/$id', body: {
          'from': from,
          'to': to,
          'price': price,
          'duration': duration,
          'timings': timings,
          'stops': stops ?? [],
        });
      } catch (e) {
        // Ignore server error if we are in mock mode
        print('⚠️ Server update failed, but local mock updated: $e');
      }
      
      return true;
    } catch (e) {
      print('❌ Error updating route: $e');
      return false;
    }
  }
  static Future<Map<String, dynamic>> _makeRequest(
    String method,
    String endpoint, {
    Map<String, dynamic>? body,
    Map<String, String>? queryParams,
  }) async {
    try {
      Uri uri = Uri.parse('$baseUrl$endpoint');
      
      if (queryParams != null) {
        uri = uri.replace(queryParameters: queryParams);
      }

      http.Response response;
      final headers = {'Content-Type': 'application/json'};

      switch (method.toUpperCase()) {
        case 'GET':
          response = await http.get(uri, headers: headers);
          break;
        case 'POST':
          response = await http.post(
            uri,
            headers: headers,
            body: json.encode(body),
          );
          break;
        case 'PUT':
          response = await http.put(
            uri,
            headers: headers,
            body: json.encode(body),
          );
          break;
        case 'DELETE':
          response = await http.delete(uri, headers: headers);
          break;
        default:
          throw Exception('Unsupported HTTP method: $method');
      }

      if (response.statusCode >= 200 && response.statusCode < 300) {
        return json.decode(response.body);
      } else {
        final errorData = json.decode(response.body);
        throw Exception(errorData['message'] ?? 'Request failed');
      }
    } catch (e) {
      print('❌ API Request Error: $e');
      rethrow;
    }
  }

  // Initialize database - test API connection
  static Future<void> initDatabase() async {
    try {
      final response = await _makeRequest('GET', '/../health');
      print('✅ API Server connection successful: ${response['message']}');
    } catch (e) {
      print('❌ Error connecting to API server: $e');
      print('Make sure the Node.js backend server is running on port 3000');
      rethrow;
    }
  }

  // Client Operations
  static Future<Map<String, String>> registerClient(String name, String email, String phone, String address, String password) async {
    try {
      final response = await _makeRequest('POST', '/clients/register', body: {
        'name': name,
        'email': email,
        'phone': phone,
        'address': address,
        'password': password,
      });
      
      print('✅ Client registered successfully: $email');
      return {
        'success': response['success'].toString(),
        'message': response['message'],
      };
    } catch (e) {
      print('❌ Registration error: $e');
      return {
        'success': 'false',
        'message': 'Registration failed: ${e.toString()}',
      };
    }
  }

  static Future<Map<String, dynamic>?> loginClient(String email, String password) async {
    try {
      final response = await _makeRequest('POST', '/clients/login', body: {
        'email': email,
        'password': password,
      });
      
      if (response['success'] == true) {
        print('✅ Login successful for: $email');
        return response['client'];
      }
      
      return null;
    } catch (e) {
      print('❌ Login error: $e');
      return null;
    }
  }

  static Future<int> getTotalClients() async {
    try {
      final response = await _makeRequest('GET', '/clients/total');
      return response['total'] ?? 0;
    } catch (e) {
      print('❌ Error getting total clients: $e');
      return 0;
    }
  }

  // Route Operations
  static Future<bool> addRoute(String from, String to, double price, String duration, List<String> timings, List<String>? stops) async {
    try {
      await _makeRequest('POST', '/routes', body: {
        'from': from,
        'to': to,
        'price': price,
        'duration': duration,
        'timings': timings,
        'stops': stops ?? [],
      });
      
      print('✅ Route added: $from -> $to');
      return true;
    } catch (e) {
      print('❌ Error adding route: $e');
      return false;
    }
  }



  static Future<bool> deleteRoute(int id) async {
    try {
      await _makeRequest('DELETE', '/routes/$id');
      print('✅ Route deleted: ID $id');
      return true;
    } catch (e) {
      print('❌ Error deleting route: $e');
      return false;
    }
  }

  static Future<Map<String, dynamic>?> getRouteById(int routeId) async {
    try {
      // Try to fetch from backend API first
      final response = await _makeRequest('GET', '/routes/$routeId');
      if (response['success'] == true && response['route'] != null) {
        final route = Map<String, dynamic>.from(response['route']);
        return {
          'id': route['id'],
          'from': route['from'],
          'to': route['to'],
          'price': route['price']?.toString().replaceAll('₹', '') ?? '800',
          'seater_price': route['seater_price']?.toString() ?? '500',
          'sleeper_price': route['sleeper_price']?.toString() ?? '800',
          'duration': route['duration'] ?? '6h 30m',
          'times': route['times'] ?? [],
          'stops': route['stops'] ?? [],
        };
      }
    } catch (e) {
      print('⚠️ Error fetching route by ID from API: $e');
      // Fallback to local cache
      final route = _mockRoutes.firstWhere(
        (r) => r['id'] == routeId || r['id'].toString() == routeId.toString(),
        orElse: () => <String, dynamic>{},
      );
      if (route.isNotEmpty) {
        return Map<String, dynamic>.from(route);
      }
    }
    return null;
  }

  static Future<Map<String, dynamic>?> getRouteByLocations(String from, String to) async {
    try {
      final response = await _makeRequest('GET', '/routes/search', queryParams: {
        'from': from,
        'to': to,
      });
      
      if (response['success'] == true && response['route'] != null) {
        final route = response['route'];
        return {
          'id': route['id'],
          'from': route['from'],
          'to': route['to'],
          'price': route['price'],
          'duration': route['duration'],
          'times': (route['times'] as List?)?.map((e) => e.toString()).toList() ?? [],
          'stops': (route['stops'] as List?)?.map((e) => e.toString()).toList() ?? [],
        };
      }
      return null;
    } catch (e) {
      print('❌ Error getting route: $e');
      return null;
    }
  }

  // ============================================
  // ADMIN OPERATIONS
  // ============================================

  static Future<Map<String, dynamic>?> loginAdmin(String email, String password) async {
    try {
      final response = await _makeRequest('POST', '/admin/login', body: {
        'email': email,
        'password': password,
      });
      
      if (response['success'] == true) {
        print('✅ Admin login successful: $email');
        return response['admin'];
      }
      return null;
    } catch (e) {
      print('❌ Admin login error: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getAllClients() async {
    try {
      final response = await _makeRequest('GET', '/admin/clients');
      return List<Map<String, dynamic>>.from(response['clients'] ?? []);
    } catch (e) {
      print('❌ Error getting all clients: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getAllBookings({String? status, String? fromDate, String? toDate}) async {
    try {
      Map<String, String> queryParams = {};
      if (status != null) queryParams['status'] = status;
      if (fromDate != null) queryParams['from_date'] = fromDate;
      if (toDate != null) queryParams['to_date'] = toDate;

      final response = await _makeRequest('GET', '/admin/bookings', queryParams: queryParams.isNotEmpty ? queryParams : null);
      final bookingsList = response['bookings'] as List? ?? [];
      
      return bookingsList.map<Map<String, dynamic>>((booking) {
        return Map<String, dynamic>.from(booking);
      }).toList();
    } catch (e) {
      print('❌ Error getting all bookings: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>> getDashboardStats() async {
    try {
      final response = await _makeRequest('GET', '/admin/dashboard/stats');
      if (response['success'] == true) {
        return response['stats'];
      }
      return {};
    } catch (e) {
      print('❌ Error getting dashboard stats: $e');
      return {};
    }
  }

  // ============================================
  // BOOKING OPERATIONS
  // ============================================

  static Future<Map<String, dynamic>> createBooking({
    required int clientId,
    required int routeId,
    required String travelDate,
    required String travelTime,
    required double totalAmount,
    int numPassengers = 1,
    List<String>? seats,
  }) async {
    try {
      final response = await _makeRequest('POST', '/bookings', body: {
        'client_id': clientId,
        'route_id': routeId,
        'travel_date': travelDate,
        'travel_time': travelTime,
        'num_passengers': numPassengers,
        'seats': seats ?? [],
        'total_amount': totalAmount,
      });

      print('✅ Booking created: ${response['bookingId']}');
      return {
        'success': true,
        'bookingId': response['bookingId'],
        'message': response['message'],
      };
    } catch (e) {
      print('❌ Error creating booking: $e');
      return {
        'success': false,
        'message': 'Failed to create booking: ${e.toString()}',
      };
    }
  }

  static Future<List<String>> getBookedSeats({
    required int routeId,
    required String travelDate,
    required String travelTime,
  }) async {
    try {
      final response = await _makeRequest(
        'GET', 
        '/bookings/booked-seats/$routeId/$travelDate/$travelTime'
      );
      
      if (response['success'] == true) {
        final bookedSeats = response['bookedSeats'] as List? ?? [];
        return bookedSeats.map((seat) => seat.toString()).toList();
      }
      return [];
    } catch (e) {
      print('❌ Error getting booked seats: $e');
      return [];
    }
  }

  static Future<List<Map<String, dynamic>>> getClientBookings(int clientId) async {
    try {
      final response = await _makeRequest('GET', '/bookings/client/$clientId');
      return List<Map<String, dynamic>>.from(response['bookings'] ?? []);
    } catch (e) {
      print('❌ Error getting client bookings: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getBookingById(int bookingId) async {
    try {
      final response = await _makeRequest('GET', '/bookings/$bookingId');
      if (response['success'] == true) {
        return response['booking'];
      }
      return null;
    } catch (e) {
      print('❌ Error getting booking: $e');
      return null;
    }
  }

  static Future<bool> updateBookingStatus(int bookingId, String status) async {
    try {
      await _makeRequest('PUT', '/bookings/$bookingId/status', body: {
        'status': status,
      });
      print('✅ Booking status updated: $bookingId -> $status');
      return true;
    } catch (e) {
      print('❌ Error updating booking status: $e');
      return false;
    }
  }

  static Future<bool> cancelBooking(int bookingId) async {
    try {
      await _makeRequest('DELETE', '/bookings/$bookingId');
      print('✅ Booking cancelled: $bookingId');
      return true;
    } catch (e) {
      print('❌ Error cancelling booking: $e');
      return false;
    }
  }

  // ============================================
  // TRANSACTION / PAYMENT OPERATIONS
  // ============================================

  static Future<Map<String, dynamic>> createTransaction({
    required int bookingId,
    required int clientId,
    required double amount,
    required String paymentMethod,
    String? paymentDetails,
    String? transactionId,
    String? description,
  }) async {
    try {
      final response = await _makeRequest('POST', '/transactions', body: {
        'booking_id': bookingId,
        'client_id': clientId,
        'amount': amount,
        'payment_method': paymentMethod,
        'payment_details': paymentDetails,
        'transaction_id': transactionId,
        'description': description,
      });

      print('✅ Transaction created: ${response['transactionId']}');
      return {
        'success': true,
        'transactionId': response['transactionId'],
        'receiptNumber': response['receiptNumber'],
        'message': response['message'],
      };
    } catch (e) {
      print('❌ Error creating transaction: $e');
      return {
        'success': false,
        'message': 'Failed to process payment: ${e.toString()}',
      };
    }
  }

  static Future<List<Map<String, dynamic>>> getAllTransactions({
    int? clientId,
    String? status,
    String? fromDate,
    String? toDate,
  }) async {
    try {
      Map<String, String> queryParams = {};
      if (clientId != null) queryParams['client_id'] = clientId.toString();
      if (status != null) queryParams['status'] = status;
      if (fromDate != null) queryParams['from_date'] = fromDate;
      if (toDate != null) queryParams['to_date'] = toDate;

      final response = await _makeRequest('GET', '/transactions', queryParams: queryParams.isNotEmpty ? queryParams : null);
      return List<Map<String, dynamic>>.from(response['transactions'] ?? []);
    } catch (e) {
      print('❌ Error getting transactions: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getTransactionById(int transactionId) async {
    try {
      final response = await _makeRequest('GET', '/transactions/$transactionId');
      if (response['success'] == true) {
        return response['transaction'];
      }
      return null;
    } catch (e) {
      print('❌ Error getting transaction: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getClientTransactions(int clientId) async {
    try {
      final response = await _makeRequest('GET', '/transactions/client/$clientId');
      return List<Map<String, dynamic>>.from(response['transactions'] ?? []);
    } catch (e) {
      print('❌ Error getting client transactions: $e');
      return [];
    }
  }

  // ============================================
  // PAYMENT HISTORY OPERATIONS
  // ============================================

  static Future<List<Map<String, dynamic>>> getAllPayments({
    int? clientId,
    String? fromDate,
    String? toDate,
  }) async {
    try {
      Map<String, String> queryParams = {};
      if (clientId != null) queryParams['client_id'] = clientId.toString();
      if (fromDate != null) queryParams['from_date'] = fromDate;
      if (toDate != null) queryParams['to_date'] = toDate;

      final response = await _makeRequest('GET', '/payments', queryParams: queryParams.isNotEmpty ? queryParams : null);
      return List<Map<String, dynamic>>.from(response['payments'] ?? []);
    } catch (e) {
      print('❌ Error getting payment history: $e');
      return [];
    }
  }

  static Future<Map<String, dynamic>?> getPaymentByReceipt(String receiptNumber) async {
    try {
      final response = await _makeRequest('GET', '/payments/receipt/$receiptNumber');
      if (response['success'] == true) {
        return response['payment'];
      }
      return null;
    } catch (e) {
      print('❌ Error getting payment by receipt: $e');
      return null;
    }
  }

  static Future<List<Map<String, dynamic>>> getClientPayments(int clientId) async {
    try {
      final response = await _makeRequest('GET', '/payments/client/$clientId');
      return List<Map<String, dynamic>>.from(response['payments'] ?? []);
    } catch (e) {
      print('❌ Error getting client payments: $e');
      return [];
    }
  }

  // ============================================
  // REPORTS & ANALYTICS (Admin)
  // ============================================

  static Future<Map<String, dynamic>> getRevenueReport({String? fromDate, String? toDate}) async {
    try {
      Map<String, String> queryParams = {};
      if (fromDate != null) queryParams['from_date'] = fromDate;
      if (toDate != null) queryParams['to_date'] = toDate;

      final response = await _makeRequest('GET', '/admin/reports/revenue', queryParams: queryParams.isNotEmpty ? queryParams : null);
      if (response['success'] == true) {
        return {
          'report': response['report'],
          'summary': response['summary'],
        };
      }
      return {'report': [], 'summary': {}};
    } catch (e) {
      print('❌ Error getting revenue report: $e');
      return {'report': [], 'summary': {}};
    }
  }

  static Future<List<Map<String, dynamic>>> getPopularRoutes() async {
    try {
      final response = await _makeRequest('GET', '/admin/reports/popular-routes');
      return List<Map<String, dynamic>>.from(response['routes'] ?? []);
    } catch (e) {
      print('❌ Error getting popular routes: $e');
      return [];
    }
  }
}
