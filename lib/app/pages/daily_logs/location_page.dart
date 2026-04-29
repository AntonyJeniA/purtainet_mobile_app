import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:purta_i_net/app/providers/location_provider.dart';
import 'package:purta_i_net/app/core/helpers/fuctions/toast_helper.dart';
import 'package:purta_i_net/app/pages/tickets_page/feedback_page.dart';

class LocationPage extends StatefulWidget {
  final String logCode;

  const LocationPage({Key? key, required this.logCode}) : super(key: key);

  @override
  State<LocationPage> createState() => _LocationPageState();
}

class _LocationPageState extends State<LocationPage> {
  GoogleMapController? _mapController;
  final Set<Marker> _markers = {};
  final Set<Polyline> _polylines = {};
  
  MapType _currentMapType = MapType.normal;
  bool _showLabels = true;
  bool _showTerrain = false;
  String _activeMapMode = 'Map'; // Map, Satellite

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      context.read<LocationProvider>().fetchLocations(widget.logCode).then((_) {
        _updateMapElements();
      });
    });
  }

  void _updateMapType() {
    setState(() {
      if (_activeMapMode == 'Map') {
        _currentMapType = _showTerrain ? MapType.terrain : MapType.normal;
      } else if (_activeMapMode == 'Satellite') {
        _currentMapType = _showLabels ? MapType.hybrid : MapType.satellite;
      }
    });
  }

  void _updateMapElements() {
    final provider = context.read<LocationProvider>();
    if (!mounted) return;

    setState(() {
      _markers.clear();
      _polylines.clear();
      
      if (provider.startLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('start'),
            position: provider.startLocation!,
            infoWindow: const InfoWindow(title: 'Start Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
          ),
        );
      }
      if (provider.endLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('end'),
            position: provider.endLocation!,
            infoWindow: const InfoWindow(title: 'End Location'),
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
          ),
        );
      }

      if (provider.startLocation != null && provider.endLocation != null) {
        _polylines.add(
          Polyline(
            polylineId: const PolylineId('route'),
            points: [provider.startLocation!, provider.endLocation!],
            color: Colors.blue,
            width: 5,
          ),
        );
      }
    });

    // Auto-focus logic
    if (_mapController != null) {
       if (provider.startLocation != null && provider.endLocation != null) {
          _viewRoute();
       } else if (provider.startLocation != null) {
          _moveToStart();
       }
    }
  }

  void _moveToStart() {
    final provider = context.read<LocationProvider>();
    if (provider.startLocation != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(provider.startLocation!, 16),
      );
    } else {
      ToastHelper.showError(context, 'Start location not available');
    }
  }

  void _moveToEnd() {
    final provider = context.read<LocationProvider>();
    if (provider.endLocation != null) {
      _mapController?.animateCamera(
        CameraUpdate.newLatLngZoom(provider.endLocation!, 16),
      );
    } else {
      ToastHelper.showError(context, 'End location not available');
    }
  }

  void _viewRoute() {
    final provider = context.read<LocationProvider>();
    if (provider.startLocation != null && provider.endLocation != null) {
      LatLngBounds bounds;
      if (provider.startLocation!.latitude <= provider.endLocation!.latitude) {
        bounds = LatLngBounds(
          southwest: LatLng(provider.startLocation!.latitude,
              provider.startLocation!.longitude < provider.endLocation!.longitude ? provider.startLocation!.longitude : provider.endLocation!.longitude),
          northeast: LatLng(provider.endLocation!.latitude,
              provider.startLocation!.longitude > provider.endLocation!.longitude ? provider.startLocation!.longitude : provider.endLocation!.longitude),
        );
      } else {
        bounds = LatLngBounds(
          southwest: LatLng(provider.endLocation!.latitude,
              provider.startLocation!.longitude < provider.endLocation!.longitude ? provider.startLocation!.longitude : provider.endLocation!.longitude),
          northeast: LatLng(provider.startLocation!.latitude,
              provider.startLocation!.longitude > provider.endLocation!.longitude ? provider.startLocation!.longitude : provider.endLocation!.longitude),
        );
      }
      _mapController?.animateCamera(CameraUpdate.newLatLngBounds(bounds, 100));
    } else {
      ToastHelper.showError(context, 'Both locations required for route');
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<LocationProvider>();
    
    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          // CUSTOM COMPACT HEADER
          Container(
            height: 44,
            width: double.infinity,
            color: theme.primaryColor,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.arrow_back, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'DailyLogs Maps',
                    style: TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.bold),
                  ),
                ),
                PopupMenuButton<String>(
                  icon: const Icon(Icons.more_vert, color: Colors.white, size: 20),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  onSelected: (value) {
                    if (value == 'feedback') {
                      Navigator.push(
                        context,
                        MaterialPageRoute(builder: (context) => const FeedbackPage()),
                      );
                    }
                  },
                  itemBuilder: (context) => [
                    const PopupMenuItem(
                      value: 'feedback',
                      child: Row(
                        children: [
                          Icon(Icons.feedback_outlined, size: 20),
                          SizedBox(width: 8),
                          Text('Feedback'),
                        ],
                      ),
                    ),
                  ],
                ),
                IconButton(
                  constraints: const BoxConstraints(),
                  padding: const EdgeInsets.all(8),
                  icon: const Icon(Icons.close, color: Colors.white, size: 20),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),

          // Navigation Toolbar
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildIconButton(Icons.login_rounded, 'Start Loc', Colors.green, _moveToStart),
                _buildIconButton(Icons.logout_rounded, 'End Loc', Colors.red, _moveToEnd),
                _buildIconButton(Icons.alt_route_rounded, 'View Route', const Color(0xFF673AB7), _viewRoute),
              ],
            ),
          ),
          
          // Map Stack
          Expanded(
            child: Stack(
              children: [
                if (provider.isLoading)
                  const Center(child: CircularProgressIndicator())
                else
                  GoogleMap(
                    onMapCreated: (controller) {
                      _mapController = controller;
                      _updateMapElements(); // Center when map is ready
                    },
                    initialCameraPosition: CameraPosition(
                      target: provider.startLocation ?? const LatLng(0, 0),
                      zoom: provider.startLocation != null ? 16 : 2,
                    ),
                    markers: _markers,
                    polylines: _polylines,
                    myLocationEnabled: true,
                    myLocationButtonEnabled: true,
                    mapType: _currentMapType,
                    zoomControlsEnabled: true,
                    padding: const EdgeInsets.only(top: 100), // Avoid controls overlapping menu
                  ),

                // Map Control Overlay (Mirroring Web UI)
                Positioned(
                  top: 10,
                  left: 10,
                  child: Container(
                    padding: const EdgeInsets.all(2),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(2),
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 2)
                      ],
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                             _buildWebMapTypeButton('Map'),
                             Container(width: 1, height: 20, color: Colors.grey.shade300),
                             _buildWebMapTypeButton('Satellite'),
                          ],
                        ),
                        
                        // Checkbox Area
                        if (_activeMapMode == 'Map')
                          _buildWebCheckbox('Terrain', _showTerrain, (val) {
                            setState(() {
                              _showTerrain = val ?? false;
                              _updateMapType();
                            });
                          }),
                        if (_activeMapMode == 'Satellite')
                          _buildWebCheckbox('Labels', _showLabels, (val) {
                            setState(() {
                              _showLabels = val ?? true;
                              _updateMapType();
                            });
                          }),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWebMapTypeButton(String mode) {
    bool isActive = _activeMapMode == mode;
    return GestureDetector(
      onTap: () {
        setState(() {
          _activeMapMode = mode;
          _updateMapType();
        });
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        color: isActive ? Colors.grey.shade100 : Colors.white,
        child: Text(
          mode,
          style: TextStyle(
            fontSize: 13,
            fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            color: isActive ? Colors.black : Colors.black54,
          ),
        ),
      ),
    );
  }

  Widget _buildWebCheckbox(String label, bool value, Function(bool?) onChanged) {
    return Container(
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
      width: 120, // Match typical web selector width
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            height: 24,
            width: 24,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              activeColor: Colors.black87,
            ),
          ),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildIconButton(IconData icon, String label, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withOpacity(0.12),
              shape: BoxShape.circle,
              border: Border.all(color: color.withOpacity(0.5), width: 1.5),
            ),
            child: Icon(icon, color: color, size: 24),
          ),
          const SizedBox(height: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              color: color,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }
}
