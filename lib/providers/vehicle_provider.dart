import 'package:flutter/foundation.dart';

class VehicleProvider extends ChangeNotifier {
  // Vehicle Status
  double _currentSpeed = 0.0; // km/h
  double _batteryLevel = 75.0; // percentage
  bool _isConnected = false;
  String _currentMode = 'Autonomous'; // Autonomous, Manual
  
  // Sensor Data
  double _gpsAccuracy = 98.0;
  double _imuStability = 95.0;
  String _gpsStatus = 'High accuracy';
  String _imuStatus = 'Stable';
  String _speedStatus = 'Optimal';
  String _batteryStatus = 'Sufficient';
  
  // Manual Control
  double _throttle = 50.0;
  String _lastDirection = '';
  
  // Command Log
  List<String> _commandLog = [
    'Navigate to destination',
    'Adjust speed to 25 mph',
    'Initiate self-driving mode',
  ];

  // Getters
  double get currentSpeed => _currentSpeed;
  double get batteryLevel => _batteryLevel;
  bool get isConnected => _isConnected;
  String get currentMode => _currentMode;
  double get gpsAccuracy => _gpsAccuracy;
  double get imuStability => _imuStability;
  String get gpsStatus => _gpsStatus;
  String get imuStatus => _imuStatus;
  String get speedStatus => _speedStatus;
  String get batteryStatus => _batteryStatus;
  double get throttle => _throttle;
  String get lastDirection => _lastDirection;
  List<String> get commandLog => List.unmodifiable(_commandLog);

  // Setters
  void setSpeed(double speed) {
    _currentSpeed = speed;
    notifyListeners();
  }

  void setBatteryLevel(double level) {
    _batteryLevel = level;
    notifyListeners();
  }

  void setConnectionStatus(bool connected) {
    _isConnected = connected;
    notifyListeners();
  }

  void setMode(String mode) {
    _currentMode = mode;
    addToCommandLog('Switched to $mode mode');
    notifyListeners();
  }

  void setThrottle(double value) {
    _throttle = value.clamp(0.0, 100.0);
    notifyListeners();
  }

  void setDirection(String direction) {
    _lastDirection = direction;
    addToCommandLog('Direction: $direction');
    notifyListeners();
  }

  void addToCommandLog(String command) {
    _commandLog.insert(0, command);
    if (_commandLog.length > 10) {
      _commandLog.removeLast();
    }
    notifyListeners();
  }

  void updateSensorData({
    double? gpsAccuracy,
    double? imuStability,
    String? gpsStatus,
    String? imuStatus,
    String? speedStatus,
    String? batteryStatus,
  }) {
    if (gpsAccuracy != null) _gpsAccuracy = gpsAccuracy;
    if (imuStability != null) _imuStability = imuStability;
    if (gpsStatus != null) _gpsStatus = gpsStatus;
    if (imuStatus != null) _imuStatus = imuStatus;
    if (speedStatus != null) _speedStatus = speedStatus;
    if (batteryStatus != null) _batteryStatus = batteryStatus;
    notifyListeners();
  }
} 