import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class PickedLocation {
  final String address;
  final double latitude;
  final double longitude;

  const PickedLocation({
    required this.address,
    required this.latitude,
    required this.longitude,
  });
}

/// Exercise 07: Interactive Map Address Selector using flutter_map & OpenStreetMap.
class MapPickerScreen extends StatefulWidget {
  final double? initialLat;
  final double? initialLng;
  final String? initialAddress;

  const MapPickerScreen({
    super.key,
    this.initialLat,
    this.initialLng,
    this.initialAddress,
  });

  @override
  State<MapPickerScreen> createState() => _MapPickerScreenState();
}

class _MapPickerScreenState extends State<MapPickerScreen> {
  final MapController _mapController = MapController();
  late LatLng _selectedPoint;
  late TextEditingController _addressController;

  static const _presets = <Map<String, dynamic>>[
    {
      'label': 'Constantine 2 Univ.',
      'address': 'Constantine 2 University - Abdelhamid Mehri, Ali Mendjeli',
      'lat': 36.2461,
      'lng': 6.5701,
    },
    {
      'label': 'Ali Mendjeli Center',
      'address': 'Nouvelle Ville Ali Mendjeli, Constantine',
      'lat': 36.2489,
      'lng': 6.5642,
    },
    {
      'label': 'Constantine Center',
      'address': 'Place 1er Novembre, Constantine',
      'lat': 36.3650,
      'lng': 6.6147,
    },
  ];

  @override
  void initState() {
    super.initState();
    _selectedPoint = LatLng(
      widget.initialLat ?? 36.2461,
      widget.initialLng ?? 6.5701,
    );
    _addressController = TextEditingController(
      text: (widget.initialAddress != null && widget.initialAddress!.isNotEmpty)
          ? widget.initialAddress
          : 'Constantine 2 University, Ali Mendjeli',
    );
  }

  @override
  void dispose() {
    _addressController.dispose();
    super.dispose();
  }

  void _selectPoint(LatLng point, {String? presetAddress}) {
    setState(() {
      _selectedPoint = point;
      if (presetAddress != null) {
        _addressController.text = presetAddress;
      } else {
        _addressController.text =
            'Selected Pin (${point.latitude.toStringAsFixed(4)}, ${point.longitude.toStringAsFixed(4)})';
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'Select Address on Map',
          style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800),
        ),
        actions: [
          TextButton.icon(
            onPressed: () {
              Navigator.pop(
                context,
                PickedLocation(
                  address: _addressController.text.trim(),
                  latitude: _selectedPoint.latitude,
                  longitude: _selectedPoint.longitude,
                ),
              );
            },
            icon: const Icon(Icons.check),
            label: const Text('Confirm'),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 6),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _presets.map((preset) {
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ActionChip(
                      avatar: const Icon(Icons.location_on, size: 16),
                      label: Text(preset['label'] as String),
                      onPressed: () {
                        final pt = LatLng(
                          preset['lat'] as double,
                          preset['lng'] as double,
                        );
                        _mapController.move(pt, 15);
                        _selectPoint(pt, presetAddress: preset['address'] as String);
                      },
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _selectedPoint,
                    initialZoom: 14.5,
                    onTap: (tapPosition, latLng) => _selectPoint(latLng),
                  ),
                  children: [
                    TileLayer(
                      urlTemplate: Theme.of(context).brightness == Brightness.dark
                          ? 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}.png'
                          : 'https://{s}.basemaps.cartocdn.com/rastertiles/voyager/{z}/{x}/{y}.png',
                      subdomains: const ['a', 'b', 'c', 'd'],
                      userAgentPackageName: 'dz.univconstantine2.pharmastore',
                    ),
                    MarkerLayer(
                      markers: [
                        Marker(
                          point: _selectedPoint,
                          width: 48,
                          height: 48,
                          child: const Icon(
                            Icons.location_pin,
                            size: 46,
                            color: Color(0xFFDC2626),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Positioned(
                  top: 12,
                  left: 12,
                  right: 12,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      'Tap anywhere on the map to move pin • ${_selectedPoint.latitude.toStringAsFixed(5)}, ${_selectedPoint.longitude.toStringAsFixed(5)}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            top: false,
            child: Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Theme.of(context).cardColor,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.08),
                    blurRadius: 12,
                    offset: const Offset(0, -4),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  TextField(
                    controller: _addressController,
                    decoration: InputDecoration(
                      labelText: 'Delivery / Pharmacy Address',
                      prefixIcon: const Icon(Icons.home_outlined),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton.icon(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF0D9488),
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      icon: const Icon(Icons.check_circle_outline),
                      label: const Text(
                        'Use Selected Location',
                        style: TextStyle(fontWeight: FontWeight.w700),
                      ),
                      onPressed: () {
                        Navigator.pop(
                          context,
                          PickedLocation(
                            address: _addressController.text.trim(),
                            latitude: _selectedPoint.latitude,
                            longitude: _selectedPoint.longitude,
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
