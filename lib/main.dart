import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher/url_launcher.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Evide Bus Stops',
      debugShowCheckedModeBanner: false, // ✅ removes DEBUG banner
      theme: ThemeData(primarySwatch: Colors.blue),
      home: const StopsMapScreen(),
    );
  }
}

class Stop {
  final String name;
  final double latitude;
  final double longitude;
  final int timeDifference;

  Stop({
    required this.name,
    required this.latitude,
    required this.longitude,
    required this.timeDifference,
  });

  factory Stop.fromJson(Map<String, dynamic> json) {
    return Stop(
      name: json['stopname'] as String? ?? 'Unknown',
      latitude: (json['latitude'] as num?)?.toDouble() ?? 0.0,
      longitude: (json['longitude'] as num?)?.toDouble() ?? 0.0,
      timeDifference: (json['timedifference'] as num?)?.toInt() ?? 0,
    );
  }

  LatLng get latLng => LatLng(latitude, longitude);
}

class StopsMapScreen extends StatefulWidget {
  const StopsMapScreen({super.key});
  @override
  State<StopsMapScreen> createState() => _StopsMapScreenState();
}

class _StopsMapScreenState extends State<StopsMapScreen> {
  List<Stop> _allStops = [];
  List<Stop> _filteredStops = [];
  Set<String> _favorites = {};
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();

  Stop? _selectedStop;

  @override
  void initState() {
    super.initState();
    _loadStops();
    _loadFavorites();
    _searchController.addListener(_filterStops);
  }

  Future<void> _loadStops() async {
    final String response = await rootBundle.loadString('assets/mock/stops.json');
    final List<dynamic> data = json.decode(response);
    setState(() {
      _allStops = data.map((json) => Stop.fromJson(json)).toList();
      _filteredStops = [];
    });
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _favorites = prefs.getStringList('favorites')?.toSet() ?? {};
    });
  }

  Future<void> _toggleFavorite(String stopName) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      if (_favorites.contains(stopName)) {
        _favorites.remove(stopName);
      } else {
        _favorites.add(stopName);
      }
    });
    prefs.setStringList('favorites', _favorites.toList());
  }

  void _filterStops() {
    final query = _searchController.text.toLowerCase().trim();
    setState(() {
      if (query.isEmpty) {
        _filteredStops = [];
      } else {
        _filteredStops = _allStops
            .where((stop) => stop.name.toLowerCase().contains(query))
            .toList();
      }
    });
  }

  void _selectStop(Stop stop) {
    setState(() {
      _selectedStop = stop;
      _filteredStops = [];
    });
    _mapController.move(stop.latLng, 16); // Center map on stop
  }

  Future<void> _navigateToStop(Stop stop) async {
    final url = Uri.parse(
        "https://www.google.com/maps/dir/?api=1&destination=${stop.latitude},${stop.longitude}&travelmode=driving");
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Could not launch Google Maps")),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: LatLng(10.918188, 75.9248477),
              initialZoom: 13.0,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.bus_track',
              ),
              MarkerLayer(
                markers: _allStops.map((stop) {
                  final isFavorite = _favorites.contains(stop.name);
                  return Marker(
                    point: stop.latLng,
                    width: 60,
                    height: 60,
                    child: GestureDetector(
                      onTap: () => _selectStop(stop),
                      child: Icon(
                        Icons.location_pin,
                        color: isFavorite ? Colors.yellow : Colors.red,
                        size: 40,
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),

          // ✅ Solid Search Bar (no blur)
          Positioned(
            top: 40,
            left: 16,
            right: 16,
            child: Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(30),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black26,
                    blurRadius: 6,
                    offset: Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: TextField(
                controller: _searchController,
                decoration: const InputDecoration(
                  hintText: "Search bus stop...",
                  border: InputBorder.none,
                  icon: Icon(Icons.search, color: Colors.black),
                ),
              ),
            ),
          ),

          // Search results dropdown
          if (_filteredStops.isNotEmpty)
            Positioned(
              top: 100,
              left: 16,
              right: 16,
              child: Container(
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  boxShadow: const [
                    BoxShadow(color: Colors.black26, blurRadius: 6),
                  ],
                ),
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: _filteredStops.length,
                  itemBuilder: (context, index) {
                    final stop = _filteredStops[index];
                    return ListTile(
                      title: Text(stop.name),
                      onTap: () => _selectStop(stop),
                    );
                  },
                ),
              ),
            ),

          // Floating card when stop is selected
          if (_selectedStop != null)
            Positioned(
              bottom: 50,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                        color: Colors.black26,
                        blurRadius: 10,
                        offset: Offset(0, 5))
                  ],
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            _selectedStop!.name,
                            style: const TextStyle(
                                fontSize: 18, fontWeight: FontWeight.bold),
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: Colors.blue.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text("${_selectedStop!.timeDifference} min",
                              style: const TextStyle(color: Colors.blue)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        ElevatedButton.icon(
                          icon: Icon(
                            _favorites.contains(_selectedStop!.name)
                                ? Icons.star
                                : Icons.star_border,
                            color: Colors.yellow[700],
                          ),
                          label: const Text("Favorite"),
                          onPressed: () =>
                              _toggleFavorite(_selectedStop!.name),
                        ),
                        ElevatedButton.icon(
                          icon: const Icon(Icons.navigation,
                              color: Colors.blueAccent),
                          label: const Text("Navigate"),
                          onPressed: () => _navigateToStop(_selectedStop!),
                        ),
                      ],
                    )
                  ],
                ),
              ),
            ),

          // Floating action button for "my location"
          Positioned(
            bottom: 20,
            right: 20,
            child: FloatingActionButton(
              backgroundColor: Colors.blueAccent,
              child: const Icon(Icons.my_location, color: Colors.white),
              onPressed: () {
                if (_allStops.isNotEmpty) {
                  _mapController.move(_allStops.first.latLng, 14);
                }
              },
            ),
          ),
        ],
      ),
    );
  }
}
