import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class DailylogMapModal extends StatelessWidget {
  final String title;
  final String? locationString; // Format "lat, lng" or description

  const DailylogMapModal({
    super.key,
    required this.title,
    this.locationString,
  });

  @override
  Widget build(BuildContext context) {
    LatLng position = const LatLng(0, 0);
    bool hasValidPosition = false;

    if (locationString != null && locationString!.contains(',')) {
      try {
        final parts = locationString!.split(',');
        final lat = double.parse(parts[0].trim());
        final lng = double.parse(parts[1].trim());
        position = LatLng(lat, lng);
        hasValidPosition = true;
      } catch (e) {
        debugPrint("Error parsing coordinates: $e");
      }
    }

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: MediaQuery.of(context).size.width * 0.8,
        height: MediaQuery.of(context).size.height * 0.7,
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close),
                    onPressed: () => Navigator.pop(context),
                  ),
                ],
              ),
            ),
            
            // Map
            Expanded(
              child: hasValidPosition
                  ? GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: position,
                        zoom: 15,
                      ),
                      markers: {
                        Marker(
                          markerId: const MarkerId('location'),
                          position: position,
                          infoWindow: InfoWindow(title: title),
                        ),
                      },
                    )
                  : Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.map_outlined, size: 64, color: Colors.grey),
                          const SizedBox(height: 16),
                          Text(
                            locationString ?? 'No location data available',
                            style: const TextStyle(color: Colors.grey),
                          ),
                        ],
                      ),
                    ),
            ),
            
            // Info Footer
            if (locationString != null)
              Padding(
                padding: const EdgeInsets.all(16.0),
                child: Row(
                  children: [
                    const Icon(Icons.location_on_outlined, size: 16),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        locationString!,
                        style: const TextStyle(fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
