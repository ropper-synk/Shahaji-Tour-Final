import 'package:flutter/material.dart';
import '../services/database_helper.dart';

class RouteManagementPage extends StatefulWidget {
  const RouteManagementPage({super.key});

  @override
  State<RouteManagementPage> createState() => _RouteManagementPageState();
}

class _RouteManagementPageState extends State<RouteManagementPage> {
  List<Map<String, dynamic>> _routes = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _fetchRoutes();
  }

  Future<void> _fetchRoutes() async {
    try {
      // Force refresh from backend to get latest prices
      final routes = await DatabaseHelper.getAllRoutes(forceRefresh: true);
      setState(() {
        _routes = routes;
        _isLoading = false;
      });
    } catch (e) {
      print('Error fetching routes: $e');
      setState(() {
        _isLoading = false;
      });
    }
  }

  void _showEditDestinationDialog(Map<String, dynamic> route) {
    final fromController = TextEditingController(text: route['from']?.toString() ?? '');
    final toController = TextEditingController(text: route['to']?.toString() ?? '');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Destination: Route ID ${route['id']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: fromController,
              decoration: const InputDecoration(
                labelText: 'From Location',
                hintText: 'Enter origin location',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: toController,
              decoration: const InputDecoration(
                labelText: 'To Location',
                hintText: 'Enter destination location',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final from = fromController.text.trim();
              final to = toController.text.trim();

              if (from.isEmpty || to.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Please enter both from and to locations'),
                    backgroundColor: Colors.red,
                  ),
                );
                return;
              }

              // Show loading
              Navigator.pop(context);
              setState(() {
                _isLoading = true;
              });
              
              // Ensure route ID is an integer
              final routeId = route['id'] is int ? route['id'] : int.tryParse(route['id'].toString());
              
              if (routeId == null) {
                setState(() {
                  _isLoading = false;
                });
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Invalid route ID'),
                      backgroundColor: Colors.red,
                    ),
                  );
                }
                return;
              }
              
              print('🔄 Updating destination for route ID: $routeId, $from -> $to');
              
              // Update destination
              final success = await DatabaseHelper.updateRouteDestination(
                routeId,
                from,
                to,
              );
              
              print('✅ Update result: $success');
              
              // Update the UI immediately with local cache values
              setState(() {
                final routeIndex = _routes.indexWhere((r) {
                  final rId = r['id'];
                  return rId == routeId || rId.toString() == routeId.toString();
                });
                if (routeIndex != -1) {
                  _routes[routeIndex]['from'] = from;
                  _routes[routeIndex]['to'] = to;
                }
                _isLoading = false;
              });
              
              if (success) {
                // Try to refresh from backend
                _fetchRoutes().catchError((e) {
                  print('⚠️ Error refreshing from backend: $e');
                });
                
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Destination updated successfully'),
                      backgroundColor: Colors.green,
                      duration: Duration(seconds: 2),
                    ),
                  );
                }
              } else {
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Destination updated locally. Check backend connection.'),
                      backgroundColor: Colors.orange,
                      duration: Duration(seconds: 3),
                    ),
                  );
                }
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  void _showEditPriceDialog(Map<String, dynamic> route) {
    final seaterController =
        TextEditingController(text: route['seater_price']?.toString() ?? '500');
    final sleeperController =
        TextEditingController(text: route['sleeper_price']?.toString() ?? '800');

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Prices: ${route['from']} - ${route['to']}'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: seaterController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Seater Price (₹)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: sleeperController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: 'Sleeper Price (₹)',
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              final seaterPrice = double.tryParse(seaterController.text) ?? 0;
              final sleeperPrice = double.tryParse(sleeperController.text) ?? 0;

              if (seaterPrice > 0 && sleeperPrice > 0) {
                // Show loading
                Navigator.pop(context);
                setState(() {
                  _isLoading = true;
                });
                
                // Ensure route ID is an integer
                final routeId = route['id'] is int ? route['id'] : int.tryParse(route['id'].toString());
                
                if (routeId == null) {
                  setState(() {
                    _isLoading = false;
                  });
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Invalid route ID'),
                        backgroundColor: Colors.red,
                      ),
                    );
                  }
                  return;
                }
                
                print('🔄 Updating prices for route ID: $routeId, Seater: $seaterPrice, Sleeper: $sleeperPrice');
                
                // Update prices (this updates local cache immediately)
                final success = await DatabaseHelper.updateRoutePrices(
                  routeId,
                  seaterPrice,
                  sleeperPrice,
                );
                
                print('✅ Update result: $success');
                
                // Update the UI immediately with local cache values
                setState(() {
                  final routeIndex = _routes.indexWhere((r) {
                    final rId = r['id'];
                    return rId == routeId || rId.toString() == routeId.toString();
                  });
                  if (routeIndex != -1) {
                    _routes[routeIndex]['seater_price'] = seaterPrice.toString();
                    _routes[routeIndex]['sleeper_price'] = sleeperPrice.toString();
                  }
                  _isLoading = false;
                });
                
                if (success) {
                  // Try to refresh from backend, but don't wait too long
                  // The UI is already updated from local cache
                  _fetchRoutes().catchError((e) {
                    print('⚠️ Error refreshing from backend: $e');
                    // UI is already updated, so this is not critical
                  });
                  
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Prices updated successfully'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                  }
                } else {
                  if (mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Prices updated locally. Check backend connection.'),
                        backgroundColor: Colors.orange,
                        duration: Duration(seconds: 3),
                      ),
                    );
                  }
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter valid prices')),
                );
              }
            },
            child: const Text('Save'),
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
        title: const Text('Manage Routes'),
        backgroundColor: Colors.grey.shade400,
        foregroundColor: Colors.black,
        elevation: 1,
      ),
      body: RefreshIndicator(
        onRefresh: _fetchRoutes,
        color: Colors.orange,
        child: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Colors.orange))
            : _routes.isEmpty
                ? const Center(
                    child: Text(
                      'No routes found',
                      style: TextStyle(fontSize: 16, color: Colors.grey),
                    ),
                  )
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: _routes.length,
                    itemBuilder: (context, index) {
                      final route = _routes[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 16),
                        elevation: 2,
                        child: ListTile(
                          title: Text(
                            '${route['from']} → ${route['to']}',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          subtitle: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const SizedBox(height: 8),
                              Text(
                                'Seater: ₹${route['seater_price']?.toString() ?? 'N/A'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                              Text(
                                'Sleeper: ₹${route['sleeper_price']?.toString() ?? 'N/A'}',
                                style: const TextStyle(fontSize: 14),
                              ),
                            ],
                          ),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              IconButton(
                                icon: const Icon(Icons.location_on, color: Colors.blue),
                                tooltip: 'Edit Destination',
                                onPressed: () => _showEditDestinationDialog(route),
                              ),
                              IconButton(
                                icon: const Icon(Icons.edit, color: Colors.orange),
                                tooltip: 'Edit Prices',
                                onPressed: () => _showEditPriceDialog(route),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  ),
      ),
    );
  }
}
