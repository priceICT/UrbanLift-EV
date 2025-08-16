import 'package:flutter/foundation.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';

class NavigationProvider extends ChangeNotifier {
  // Navigation State
  String _destination = '';
  bool _isNavigating = false;
  String _nextInstruction = 'Turn left in 50m';
  String _nextDistance = '100m';
  double _currentSpeed = 120.0; // km/h
  
  // Location Information
  double _latitude = 37.7749; // Default to San Francisco
  double _longitude = -122.4194;
  String _currentAddress = '';
  
  // Route Information
  List<LatLng> _routePoints = [];
  LatLng? _destinationLocation;
  String _destinationAddress = '';
  
  // Map State
  CameraPosition _cameraPosition = const CameraPosition(
    target: LatLng(37.7749, -122.4194), // San Francisco
    zoom: 12.0,
  );

  // Getters
  String get destination => _destination;
  bool get isNavigating => _isNavigating;
  String get nextInstruction => _nextInstruction;
  String get nextDistance => _nextDistance;
  double get currentSpeed => _currentSpeed;
  double get latitude => _latitude;
  double get longitude => _longitude;
  String get currentAddress => _currentAddress;
  List<LatLng> get routePoints => List.unmodifiable(_routePoints);
  LatLng? get destinationLocation => _destinationLocation;
  String get destinationAddress => _destinationAddress;
  CameraPosition get cameraPosition => _cameraPosition;

  // Setters
  void setDestination(String dest) {
    _destination = dest;
    notifyListeners();
  }

  void setNavigating(bool navigating) {
    _isNavigating = navigating;
    notifyListeners();
  }

  void setNextInstruction(String instruction) {
    _nextInstruction = instruction;
    notifyListeners();
  }

  void setNextDistance(String distance) {
    _nextDistance = distance;
    notifyListeners();
  }

  void setCurrentSpeed(double speed) {
    _currentSpeed = speed;
    notifyListeners();
  }

  void setCurrentLocation(double lat, double lng) {
    _latitude = lat;
    _longitude = lng;
    notifyListeners();
  }

  void setCurrentAddress(String address) {
    _currentAddress = address;
    notifyListeners();
  }

  void setRoutePoints(List<LatLng> points) {
    _routePoints = points;
    notifyListeners();
  }

  void setDestinationLocation(LatLng location) {
    _destinationLocation = location;
    notifyListeners();
  }

  void setDestinationAddress(String address) {
    _destinationAddress = address;
    notifyListeners();
  }

  void setCameraPosition(CameraPosition position) {
    _cameraPosition = position;
    notifyListeners();
  }

  void startNavigation() {
    _isNavigating = true;
    notifyListeners();
  }

  void stopNavigation() {
    _isNavigating = false;
    _nextInstruction = '';
    _nextDistance = '';
    notifyListeners();
  }

  void updateNavigationInfo({
    String? instruction,
    String? distance,
    double? speed,
  }) {
    if (instruction != null) _nextInstruction = instruction;
    if (distance != null) _nextDistance = distance;
    if (speed != null) _currentSpeed = speed;
    notifyListeners();
  }

  // Simulated location services (can be replaced with actual GPS later)
  Future<void> getCurrentLocation() async {
    // Simulate getting current location
    // In a real app, this would use GPS or network location
    setCurrentLocation(37.7749, -122.4194);
    setCurrentAddress('San Francisco, CA');
  }

  Future<void> startLocationUpdates() async {
    // Simulate location updates
    // In a real app, this would start GPS tracking
    setCurrentLocation(37.7749, -122.4194);
  }
} 