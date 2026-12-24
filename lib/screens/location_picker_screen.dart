import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../services/location_service.dart';

/// Full-screen map. Tap to drop a pin or use GPS, then confirm.
/// Returns a [DeliveryLocation] through Navigator.pop.
class LocationPickerScreen extends StatefulWidget {
  final LatLng? initialPoint;

  const LocationPickerScreen({super.key, this.initialPoint});

  @override
  State<LocationPickerScreen> createState() => _LocationPickerScreenState();
}

class _LocationPickerScreenState extends State<LocationPickerScreen> {
  static const _defaultCenter = LatLng(31.4180, 73.0791); // Faisalabad
  final _map = MapController();
  LatLng? _picked;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _picked = widget.initialPoint;
  }

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  Future<void> _useMyLocation() async {
    setState(() => _busy = true);
    try {
      final point = await LocationService.currentPosition();
      if (!mounted) return;
      setState(() => _picked = point);
      _map.move(point, 16);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('$e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirm() async {
    final point = _picked;
    if (point == null) return;
    setState(() => _busy = true);
    final location = await LocationService.addressFor(point);
    // Do nothing if the user already left this screen.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    Navigator.pop(context, location);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Choose location')),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _map,
            options: MapOptions(
              initialCenter: _picked ?? _defaultCenter,
              initialZoom: _picked == null ? 12 : 16,
              onTap: (_, point) {
                if (!_busy) setState(() => _picked = point);
              },
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.assignment1',
              ),
              if (_picked != null)
                MarkerLayer(markers: [
                  Marker(
                    point: _picked!,
                    width: 48,
                    height: 48,
                    alignment: Alignment.topCenter, // pin tip sits on the point
                    child: const Icon(Icons.location_pin, size: 48, color: Colors.red),
                  ),
                ]),
              const RichAttributionWidget(
                alignment: AttributionAlignment.bottomLeft,
                attributions: [TextSourceAttribution('OpenStreetMap contributors')],
              ),
            ],
          ),
          if (_busy) const Center(child: CircularProgressIndicator()),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _busy ? null : _useMyLocation,
        tooltip: 'My current location',
        child: const Icon(Icons.my_location),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: SizedBox(
            height: 48,
            child: ElevatedButton(
              onPressed: _picked == null || _busy ? null : _confirm,
              child: Text(_picked == null ? 'TAP ON THE MAP' : 'CONFIRM LOCATION'),
            ),
          ),
        ),
      ),
    );
  }
}
