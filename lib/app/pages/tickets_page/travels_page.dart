import 'package:flutter/material.dart';
import 'package:purta_i_net/ticket_service.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';

class TravelsPage extends StatefulWidget {
  final String ticketId;
  final String ticketCode;

  const TravelsPage({
    super.key,
    required this.ticketId,
    required this.ticketCode,
  });

  @override
  State<TravelsPage> createState() => _TravelsPageState();
}

class _TravelsPageState extends State<TravelsPage> {
  final TicketService _ticketService = TicketService();
  final TextEditingController _particularsController = TextEditingController();

  bool _isLoading = true;
  String? _errorMessage;

  // Data
  List<Map<String, dynamic>> _vehicleTypes = [];
  String? _selectedVehicleId;
  Map<String, dynamic>? _travelDefaults;

  // Map
  GoogleMapController? _mapController;
  LatLng _currentPosition = const LatLng(12.8866, 77.6743); // Bangalore default
  LatLng? _startLocation;
  LatLng? _stopLocation;
  final Set<Marker> _markers = {};
  bool _isMapView = true;

  @override
  void initState() {
    super.initState();
    _loadInitialData();
    _getCurrentLocation();
  }

  @override
  void dispose() {
    _particularsController.dispose();
    _mapController?.dispose();
    super.dispose();
  }

  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) return;

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) return;
      }

      Position position = await Geolocator.getCurrentPosition();
      if (mounted) {
        setState(() {
          _currentPosition = LatLng(position.latitude, position.longitude);
        });
        _updateMarkers();
        _mapController?.animateCamera(
          CameraUpdate.newLatLng(_currentPosition),
        );
      }
    } catch (e) {
      debugPrint('Error getting location: $e');
    }
  }

  Future<void> _loadInitialData() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final results = await Future.wait([
        _ticketService.getVehicleTypes(),
        _ticketService.getTravelDefaults(),
      ]);

      final vehicleTypesResult = results[0];
      final travelDefaultsResult = results[1];

      if (vehicleTypesResult['success'] == true) {
        final content = vehicleTypesResult['content'];
        if (content != null && content['Result'] == true) {
          _vehicleTypes =
              List<Map<String, dynamic>>.from(content['Data']?['list'] ?? []);
        }
      }

      if (travelDefaultsResult['success'] == true) {
        final content = travelDefaultsResult['content'];
        if (content != null && content['Result'] == true) {
          _travelDefaults = content['Data'];
        }
      }

      if (mounted) {
        setState(() => _isLoading = false);
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error loading data: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _updateMarkers() {
    setState(() {
      _markers.clear();
      
      // Always show current position as a blue dot/marker
      _markers.add(
        Marker(
          markerId: const MarkerId('current'),
          position: _currentPosition,
          icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueCyan),
          infoWindow: const InfoWindow(title: 'Your Current Location'),
        ),
      );

      if (_startLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('start'),
            position: _startLocation!,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueGreen),
            infoWindow: const InfoWindow(title: 'Start Location'),
          ),
        );
      }

      if (_stopLocation != null) {
        _markers.add(
          Marker(
            markerId: const MarkerId('stop'),
            position: _stopLocation!,
            icon: BitmapDescriptor.defaultMarkerWithHue(BitmapDescriptor.hueRed),
            infoWindow: const InfoWindow(title: 'Stop Location'),
          ),
        );
      }
    });
  }

  void _setStartLocation() {
    setState(() {
      _startLocation = _currentPosition;
      _updateMarkers();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Start location set successfully'),
        backgroundColor: Colors.green,
        duration: Duration(seconds: 1),
      ),
    );
  }

  void _setStopLocation() {
    setState(() {
      _stopLocation = _currentPosition;
      _updateMarkers();
    });
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Stop location set successfully'),
        backgroundColor: Colors.blue,
        duration: Duration(seconds: 1),
      ),
    );
  }

  Future<void> _saveTravel() async {
    if (_selectedVehicleId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a vehicle'), backgroundColor: Colors.orange),
      );
      return;
    }

    if (_startLocation == null || _stopLocation == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please set both start and stop locations'), backgroundColor: Colors.orange),
      );
      return;
    }

    // Show loading
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final String? dLog = _travelDefaults?['d_log']?.toString();
      
      final result = await _ticketService.saveTravelEntry(
        vehicleId: _selectedVehicleId,
        particulars: _particularsController.text,
        startLat: _startLocation?.latitude,
        startLng: _startLocation?.longitude,
        stopLat: _stopLocation?.latitude,
        stopLng: _stopLocation?.longitude,
        dLog: dLog,
      );

      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // Close loading
        
        if (result['success'] == true || 
           (result['content'] != null && result['content']['Result'] == true)) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Travel entry saved successfully'), backgroundColor: Colors.green),
          );
          Navigator.of(context).pop(); // Close travels page
        } else {
          final message = result['content']?['Message'] ?? result['message'] ?? 'Failed to save travel entry';
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $message'), backgroundColor: Colors.red),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context, rootNavigator: true).pop(); // Close loading
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving travel: $e'), backgroundColor: Colors.red),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final primaryColor = theme.primaryColor;

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Column(
              children: [
                // CUSTOM COMPACT HEADER
                Container(
                  height: 44, 
                  width: double.infinity,
                  color: primaryColor,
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
                          'Travelling Entries',
                          style: TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.bold),
                        ),
                      ),
                      IconButton(
                        constraints: const BoxConstraints(),
                        padding: const EdgeInsets.all(8),
                        icon: const Icon(Icons.check, color: Colors.white, size: 20),
                        onPressed: _saveTravel,
                        tooltip: 'Save',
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
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Vehicle Dropdown (Simple Dropdown with Purple Prefix)
                        _buildLabel('Select Vehicle', isRequired: true),
                        Container(
                          height: 48,
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primaryContainer,
                            borderRadius: BorderRadius.circular(4),
                            border: Border.all(color: theme.colorScheme.outline),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 44,
                                height: 48,
                                decoration: BoxDecoration(
                                  color: theme.primaryColor,
                                  borderRadius: const BorderRadius.only(
                                    topLeft: Radius.circular(4),
                                    bottomLeft: Radius.circular(4),
                                  ),
                                ),
                                child: const Icon(Icons.directions_car_outlined,
                                    color: Colors.white, size: 18),
                              ),
                              Expanded(
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 12),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _selectedVehicleId,
                                      isExpanded: true,
                                      hint: const Text('Select Vehicle',
                                          style: TextStyle(
                                              fontSize: 14, color: Colors.grey)),
                                      icon: const Icon(Icons.arrow_drop_down),
                                      items: _vehicleTypes.map((v) => DropdownMenuItem(
                                            value: v['id']?.toString(),
                                            child: Text(v['name'] ?? '',
                                                style: const TextStyle(fontSize: 14)),
                                          )).toList(),
                                      onChanged: (v) =>
                                          setState(() => _selectedVehicleId = v),
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 16),

                  // Particulars (No prefix icon)
                  _buildLabel('Particulars', isRequired: true),
                  Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.primaryContainer,
                      borderRadius: BorderRadius.circular(4),
                      border: Border.all(color: theme.colorScheme.outline),
                    ),
                    child: TextFormField(
                      controller: _particularsController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        hintText: 'Enter Particulars',
                        hintStyle: TextStyle(color: Colors.grey, fontSize: 14),
                        contentPadding: EdgeInsets.all(12),
                        border: InputBorder.none,
                      ),
                      style: TextStyle(fontSize: 14, color: theme.textTheme.bodyMedium?.color),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Start/Stop Icons
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      _buildCircularButton(
                        icon: Icons.play_arrow_rounded,
                        color: Colors.green,
                        label: 'Start',
                        onPressed: _setStartLocation,
                      ),
                      _buildCircularButton(
                        icon: Icons.stop_rounded,
                        color: Colors.red,
                        label: 'Stop',
                        onPressed: _setStopLocation,
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),

                  // Map Container
                  Container(
                    height: 350,
                    decoration: BoxDecoration(
                      color: Colors.grey[100],
                      border: Border.all(color: Colors.grey[300]!, width: 1.5),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Stack(
                      children: [
                        const Center(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.map_outlined,
                                  size: 48, color: Colors.grey),
                              SizedBox(height: 8),
                              Text('Map View loading...',
                                  style: TextStyle(color: Colors.grey, fontSize: 13)),
                              Text('(API Key Configuration Required)',
                                  style: TextStyle(color: Colors.grey, fontSize: 10)),
                            ],
                          ),
                        ),
                        // Note: To enable GoogleMap, ensure API key is added to AndroidManifest.xml
                        ClipRRect(
                          borderRadius: BorderRadius.circular(6),
                          child: GoogleMap(
                            initialCameraPosition: CameraPosition(target: _currentPosition, zoom: 14),
                            onMapCreated: (controller) => _mapController = controller,
                            markers: _markers,
                            myLocationEnabled: true,
                            myLocationButtonEnabled: true,
                            zoomControlsEnabled: true,
                          ),
                        )
                        ],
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

  Widget _buildLabel(String label, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6.0),
      child: RichText(
        text: TextSpan(
          text: label,
          style: TextStyle(
              fontSize: 13,
              color: Theme.of(context).primaryColor,
              fontWeight: FontWeight.w600),
          children: [
            if (isRequired)
              const TextSpan(
                  text: ' *', style: TextStyle(color: Colors.red, fontSize: 13)),
          ],
        ),
      ),
    );
  }

  Widget _buildCircularButton({
    required IconData icon,
    required Color color,
    required String label,
    required VoidCallback onPressed,
  }) {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
            boxShadow: [
              BoxShadow(
                color: color.withValues(alpha: 0.3),
                blurRadius: 8,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: IconButton(
            onPressed: onPressed,
            icon: Icon(icon, color: Colors.white, size: 28),
            padding: const EdgeInsets.all(12),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                color: Colors.grey[700],
                fontSize: 12,
                fontWeight: FontWeight.bold)),
      ],
    );
  }
}

