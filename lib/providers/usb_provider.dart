import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/foundation.dart';
import 'package:usb_serial/usb_serial.dart';
import 'package:usb_serial/transaction.dart';

class USBProvider with ChangeNotifier {
  // USB Communication
  UsbPort? _usbPort;
  StreamSubscription<Uint8List>? _usbSubscription;
  List<UsbDevice> _availableDevices = [];
  
  // Connection Status
  bool _isConnected = false;
  String _connectionStatus = 'Disconnected';
  String _deviceInfo = '';
  bool _hasPermissions = false;
  bool _isCommunicating = false;
  bool _isScanning = false;
  
  // Data Storage
  List<String> _receivedData = [];
  List<String> _sentCommands = [];
  
  // Heartbeat monitoring
  Timer? _heartbeatTimer;
  Timer? _connectionCheckTimer;
  int _missedHeartbeats = 0;
  static const int maxMissedHeartbeats = 3;

  // Getters
  bool get isConnected => _isConnected;
  String get connectionStatus => _connectionStatus;
  String get deviceInfo => _deviceInfo;
  bool get hasPermissions => _hasPermissions;
  bool get isCommunicating => _isCommunicating;
  bool get isScanning => _isScanning;
  List<String> get receivedData => List.unmodifiable(_receivedData);
  List<String> get sentCommands => List.unmodifiable(_sentCommands);
  List<UsbDevice> get availableDevices => List.unmodifiable(_availableDevices);

  // Setters
  void setConnectionStatus(bool connected) {
    _isConnected = connected;
    _connectionStatus = connected ? 'Connected' : 'Disconnected';
    print('Connection status changed: $_connectionStatus'); // Debug log
    notifyListeners();
  }

  void setPermissions(bool granted) {
    _hasPermissions = granted;
    notifyListeners();
  }

  void setDeviceInfo(String info) {
    _deviceInfo = info;
    print('Device info set: $info'); // Debug log
    notifyListeners();
  }

  void setCommunicating(bool communicating) {
    _isCommunicating = communicating;
    notifyListeners();
  }

  void setScanning(bool scanning) {
    _isScanning = scanning;
    notifyListeners();
  }

  void addReceivedData(String data) {
    _receivedData.insert(0, data);
    if (_receivedData.length > 50) {
      _receivedData.removeLast();
    }
    print('Received data: $data'); // Debug log
    notifyListeners();
  }

  void addSentCommand(String command) {
    _sentCommands.insert(0, command);
    if (_sentCommands.length > 50) {
      _sentCommands.removeLast();
    }
    notifyListeners();
  }

  // Device Scanning
  Future<List<UsbDevice>> scanDevices() async {
    try {
      setScanning(true);
      addReceivedData('Starting device scan...');
      
      // Get available USB devices
      List<UsbDevice> devices = await UsbSerial.listDevices();
      _availableDevices = devices;
      
      addReceivedData('Found ${devices.length} USB device(s)');
      
      // Log device information
      for (int i = 0; i < devices.length; i++) {
        UsbDevice device = devices[i];
        String deviceInfo = 'Device $i: VID=${device.vid}, PID=${device.pid}';
        addReceivedData(deviceInfo);
      }
      
      setScanning(false);
      notifyListeners(); // Ensure UI updates
      return devices;
      
    } catch (e) {
      addReceivedData('ERROR: Device scan failed - ${e.toString()}');
      setScanning(false);
      return [];
    }
  }

  // USB Communication Methods - Simplified working version
  Future<bool> connect() async {
    try {
      setCommunicating(true);
      
      // If no devices scanned, scan first
      if (_availableDevices.isEmpty) {
        await scanDevices();
      }
      
      if (_availableDevices.isEmpty) {
        addReceivedData('ERROR: No USB devices found. Please scan for devices first.');
        setCommunicating(false);
        return false;
      }

      // Try to connect to the first available device
      UsbDevice device = _availableDevices.first;
      addReceivedData('Attempting to connect to device: VID=${device.vid}, PID=${device.pid}');
      
      // Create USB port
      _usbPort = await device.create();
      if (_usbPort == null) {
        addReceivedData('ERROR: Failed to create USB port');
        setCommunicating(false);
        return false;
      }
      
      addReceivedData('USB port opened successfully');

      // Configure port parameters
      await _usbPort!.setPortParameters(
        9600, // baudRate
        8,    // dataBits
        0,    // parity (0 = none)
        1,    // stopBits
      );
      addReceivedData('Port parameters configured: 9600 baud, 8N1');

      // Set up stream listener
      _usbSubscription = _usbPort!.inputStream?.listen(
        (Uint8List data) {
          String received = String.fromCharCodes(data);
          addReceivedData('From Arduino: $received');
          
          // Handle specific responses
          if (received.contains('CONNECTED') || received.contains('ALREADY_CONNECTED')) {
            print('🎯 CONNECTION DETECTED! Received: $received');
            setConnectionStatus(true);
            setDeviceInfo('Arduino Vehicle Controller');
          } else if (received.contains('DISCONNECTED')) {
            setConnectionStatus(false);
          } else if (received.contains('PONG')) {
            _missedHeartbeats = 0; // Reset missed heartbeats
          } else if (received.contains('HEARTBEAT')) {
            _missedHeartbeats = 0; // Reset missed heartbeats
          }
        },
        onError: (error) {
          print('❌ USB Stream Error: $error');
          addReceivedData('USB Stream Error: $error');
        },
        onDone: () {
          print('✅ USB Stream closed');
          addReceivedData('USB Stream closed');
        },
      );

      addReceivedData('Listening for Arduino data...');

      // Send initial CONNECT command
      await _sendCommand('CONNECT');
      await Future.delayed(const Duration(seconds: 2));

      // Check if we received a connection response
      if (_receivedData.any((data) => 
          data.contains('CONNECTED') || 
          data.contains('ALREADY_CONNECTED'))) {
        setConnectionStatus(true);
        setDeviceInfo('Arduino Vehicle Controller');
        
        // Start heartbeat monitoring
        _startHeartbeatMonitoring();
        
        // Start connection check timer
        _startConnectionCheck();
        
        addReceivedData('Connection established successfully!');
        setCommunicating(false);
        notifyListeners();
        return true;
      } else {
        addReceivedData('WARNING: No connection response received');
        addReceivedData('But USB communication is working - port kept open for testing');
        setCommunicating(false);
        notifyListeners();
        return false;
      }
      
    } catch (e) {
      addReceivedData('ERROR: Connection failed - ${e.toString()}');
      setCommunicating(false);
      return false;
    }
  }

  Future<void> disconnect() async {
    try {
      // Send disconnect command
      await _sendCommand('DISCONNECT');
      
      // Stop timers
      _heartbeatTimer?.cancel();
      _connectionCheckTimer?.cancel();
      
      // Close USB port
      _usbSubscription?.cancel();
      await _usbPort?.close();
      
      _usbPort = null;
      _usbSubscription = null;
      
      setConnectionStatus(false);
      setDeviceInfo('');
      _missedHeartbeats = 0;
      
      addReceivedData('Disconnected from Arduino');
      notifyListeners(); // Ensure UI updates
    } catch (e) {
      addReceivedData('ERROR: Disconnect failed - ${e.toString()}');
    }
  }

  Future<bool> sendCommand(String command) async {
    if (_usbPort == null || !_isConnected) {
      addReceivedData('ERROR: Not connected to Arduino');
      return false;
    }
    
    try {
      setCommunicating(true);
      addSentCommand(command);
      
      await _sendCommand(command);
      
      setCommunicating(false);
      return true;
    } catch (e) {
      addReceivedData('ERROR: Command failed - ${e.toString()}');
      setCommunicating(false);
      return false;
    }
  }

  Future<void> _sendCommand(String command) async {
    if (_usbPort != null) {
      String text = command + "\n"; // append newline for Arduino read
      await _usbPort!.write(Uint8List.fromList(text.codeUnits));
      addReceivedData('Sent: $command');
    }
  }

  void _startHeartbeatMonitoring() {
    _heartbeatTimer = Timer.periodic(const Duration(seconds: 3), (timer) async {
      if (_isConnected) {
        await _sendCommand('PING');
      }
    });
  }

  void _startConnectionCheck() {
    _connectionCheckTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_isConnected) {
        _missedHeartbeats++;
        if (_missedHeartbeats >= maxMissedHeartbeats) {
          addReceivedData('WARNING: Connection may be lost - no heartbeat received');
          setConnectionStatus(false);
          timer.cancel();
        }
      }
    });
  }

  Future<bool> requestPermissions() async {
    try {
      // For USB serial, permissions are usually handled at the OS level
      // This is a placeholder for future permission handling
      setPermissions(true);
      return true;
    } catch (e) {
      setPermissions(false);
      return false;
    }
  }

  // Test connection methods
  Future<bool> testConnection() async {
    if (!_isConnected) return false;
    
    try {
      await sendCommand('PING');
      await Future.delayed(const Duration(seconds: 1));
      
      // Check if we received PONG
      return _receivedData.any((data) => data.contains('PONG'));
    } catch (e) {
      return false;
    }
  }

  // Force UI update method
  void forceUIUpdate() {
    print('🔄 Force UI update called');
    print('Current connection status: $_isConnected');
    print('Current device info: $_deviceInfo');
    notifyListeners();
  }

  // Manual port close method
  Future<void> closePort() async {
    if (_usbPort != null) {
      _usbSubscription?.cancel();
      await _usbPort!.close();
      _usbPort = null;
      addReceivedData('USB port manually closed');
    }
  }

  // Simple test method to verify communication
  Future<bool> testBasicCommunication() async {
    if (_usbPort == null) {
      addReceivedData('ERROR: No USB port available for testing');
      return false;
    }
    
    try {
      addReceivedData('🧪 Testing basic communication...');
      
      // Send a simple test command
      await _sendCommand('PING');
      await Future.delayed(const Duration(seconds: 2));
      
      if (_receivedData.any((data) => data.contains('PONG'))) {
        addReceivedData('✅ Basic communication working!');
        return true;
      } else {
        addReceivedData('❌ No response received from Arduino');
        return false;
      }
    } catch (e) {
      addReceivedData('ERROR: Test communication failed - ${e.toString()}');
      return false;
    }
  }

  // Test if Arduino is responding at all
  Future<bool> testArduinoResponse() async {
    if (_usbPort == null) {
      addReceivedData('ERROR: No USB port available');
      return false;
    }
    
    try {
      addReceivedData('🔍 Testing Arduino response...');
      
      // Clear any existing data
      _receivedData.clear();
      
      // Send multiple commands to trigger different responses
      List<String> commands = ['CONNECT', 'HELLO', 'PING', 'STATUS'];
      
      for (String cmd in commands) {
        await _sendCommand(cmd);
        await Future.delayed(const Duration(milliseconds: 500));
      }
      
      // Wait a bit more for responses
      await Future.delayed(const Duration(seconds: 2));
      
      print('🔍 Response test results:');
      print('🔍 Total received data: ${_receivedData.length}');
      for (String data in _receivedData) {
        print('🔍 Data: $data');
      }
      
      if (_receivedData.any((data) => data.contains('From Arduino: '))) {
        addReceivedData('✅ Arduino is responding!');
        return true;
      } else {
        addReceivedData('❌ Arduino is not responding to any commands');
        return false;
      }
    } catch (e) {
      addReceivedData('ERROR: Response test failed - $e');
      return false;
    }
  }

  Future<Map<String, dynamic>> getConnectionStatus() async {
    if (!_isConnected) {
      return {
        'connected': false,
        'status': 'Disconnected',
        'device': 'None',
        'lastHeartbeat': null,
      };
    }

    try {
      await sendCommand('STATUS');
      await Future.delayed(const Duration(seconds: 1));
      
      return {
        'connected': _isConnected,
        'status': _connectionStatus,
        'device': _deviceInfo,
        'lastHeartbeat': DateTime.now().toString(),
        'missedHeartbeats': _missedHeartbeats,
      };
    } catch (e) {
      return {
        'connected': false,
        'status': 'Error',
        'device': 'None',
        'lastHeartbeat': null,
        'error': e.toString(),
      };
    }
  }

  @override
  void dispose() {
    _heartbeatTimer?.cancel();
    _connectionCheckTimer?.cancel();
    _usbSubscription?.cancel();
    _usbPort?.close();
    super.dispose();
  }
} 