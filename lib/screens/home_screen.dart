import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/vehicle_provider.dart';
import '../providers/navigation_provider.dart';
import '../providers/usb_provider.dart';
import 'navigation_screen.dart';
import 'vehicle_control_screen.dart';
import 'vehicle_status_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    const IoTHomePage(),
    const NavigationScreen(),
    const VehicleControlScreen(),
    const VehicleStatusScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: IndexedStack(
          index: _currentIndex,
          children: _screens,
        ),
      ),
      bottomNavigationBar: Container(
        decoration: const BoxDecoration(
          color: Color(0xFF1E1E1E),
          border: Border(
            top: BorderSide(color: Colors.grey, width: 0.5),
          ),
        ),
        child: BottomNavigationBar(
          currentIndex: _currentIndex,
          onTap: (index) {
            setState(() {
              _currentIndex = index;
            });
          },
          type: BottomNavigationBarType.fixed,
          backgroundColor: Colors.transparent,
          selectedItemColor: Colors.blue,
          unselectedItemColor: Colors.white70,
          elevation: 0,
          items: const [
            BottomNavigationBarItem(
              icon: Icon(Icons.home),
              label: 'Home',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.location_on),
              label: 'Navigation',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.directions_car),
              label: 'Control',
            ),
            BottomNavigationBarItem(
              icon: Icon(Icons.list),
              label: 'Status',
            ),
          ],
        ),
      ),
    );
  }
}

class IoTHomePage extends StatefulWidget {
  const IoTHomePage({super.key});

  @override
  State<IoTHomePage> createState() => _IoTHomePageState();
}

class _IoTHomePageState extends State<IoTHomePage> with TickerProviderStateMixin {
  late AnimationController _pulseController;
  late AnimationController _scanController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat(reverse: true);
    
    _scanController = AnimationController(
      duration: const Duration(seconds: 1),
      vsync: this,
    );
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _scanController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Consumer<USBProvider>(
        builder: (context, usbProvider, child) {
          // Debug print to check if Consumer is rebuilding
          print('Home screen rebuilding - Connected: ${usbProvider.isConnected}, Status: ${usbProvider.connectionStatus}');
          
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  Color(0xFF1A1A2E),
                  Color(0xFF16213E),
                  Color(0xFF0F3460),
                ],
              ),
            ),
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Header
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Urban Lift EV',
                              style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              'IoT Vehicle Control',
                              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                color: Colors.grey[400],
                              ),
                            ),
                          ],
                        ),
                        // USB Status Indicator
                        _buildUSBStatusIndicator(usbProvider),
                      ],
                    ),
                    
                    const Spacer(),
                    
                    // Connection Status Card
                    _buildConnectionStatusCard(usbProvider),
                    
                    const SizedBox(height: 30),
                    
                    // Action Buttons
                    _buildActionButtons(usbProvider),
                    
                    const SizedBox(height: 20),
                    
                    // Debug Info (temporary)
                    _buildDebugInfo(usbProvider),
                    
                    const Spacer(),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildUSBStatusIndicator(USBProvider usbProvider) {
    return AnimatedBuilder(
      animation: _pulseController,
      builder: (context, child) {
        return Container(
          width: 60,
          height: 60,
          decoration: BoxDecoration(
            color: usbProvider.isConnected 
                ? Colors.green.withOpacity(0.2 + _pulseController.value * 0.1)
                : Colors.red.withOpacity(0.2),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: usbProvider.isConnected ? Colors.green : Colors.red,
              width: 2,
            ),
          ),
          child: Icon(
            Icons.usb,
            color: usbProvider.isConnected ? Colors.green : Colors.red,
            size: 30,
          ),
        );
      },
    );
  }

  Widget _buildConnectionStatusCard(USBProvider usbProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: Colors.white.withOpacity(0.2),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                usbProvider.isConnected ? Icons.check_circle : Icons.error,
                color: usbProvider.isConnected ? Colors.green : Colors.red,
                size: 24,
              ),
              const SizedBox(width: 12),
              Text(
                usbProvider.isConnected ? 'Connected' : 'Disconnected',
                style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: usbProvider.isConnected ? Colors.green : Colors.red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            usbProvider.isConnected 
                ? usbProvider.deviceInfo.isNotEmpty 
                    ? usbProvider.deviceInfo 
                    : 'Arduino Vehicle Controller'
                : usbProvider.availableDevices.isNotEmpty
                    ? '${usbProvider.availableDevices.length} device(s) found'
                    : 'No devices found',
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
              color: Colors.grey[300],
            ),
          ),
          if (usbProvider.availableDevices.isNotEmpty && !usbProvider.isConnected) ...[
            const SizedBox(height: 8),
            Text(
              'Tap Connect to establish connection',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                color: Colors.blue[300],
                fontStyle: FontStyle.italic,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActionButtons(USBProvider usbProvider) {
    return Row(
      children: [
        Expanded(
          child: _buildActionButton(
            icon: Icons.search,
            label: usbProvider.isScanning ? 'Scanning...' : 'Scan Devices',
            color: Colors.blue,
            onPressed: usbProvider.isScanning ? null : () => _scanDevices(usbProvider),
            isLoading: usbProvider.isScanning,
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          child: _buildActionButton(
            icon: usbProvider.isConnected ? Icons.link_off : Icons.link,
            label: usbProvider.isConnected ? 'Disconnect' : 'Connect',
            color: usbProvider.isConnected ? Colors.red : Colors.green,
            onPressed: usbProvider.availableDevices.isEmpty && !usbProvider.isConnected 
                ? null 
                : () => _toggleConnection(usbProvider),
          ),
        ),
      ],
    );
  }

  Widget _buildDebugInfo(USBProvider usbProvider) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.3),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Debug Info:',
            style: TextStyle(
              color: Colors.yellow[300],
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Connected: ${usbProvider.isConnected}',
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          Text(
            'Status: ${usbProvider.connectionStatus}',
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          Text(
            'Devices: ${usbProvider.availableDevices.length}',
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          Text(
            'Communicating: ${usbProvider.isCommunicating}',
            style: const TextStyle(color: Colors.white70, fontSize: 10),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () {
                      usbProvider.forceUIUpdate();
                      setState(() {}); // Force rebuild
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Force Refresh',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () async {
                      await usbProvider.testBasicCommunication();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Test Comm',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () {
                      usbProvider.setConnectionStatus(true);
                      usbProvider.setDeviceInfo('Arduino Vehicle Controller');
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Force Connect',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () async {
                      await usbProvider.closePort();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.red,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Close Port',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              const SizedBox(width: 8),
              Expanded(
                child: SizedBox(
                  height: 30,
                  child: ElevatedButton(
                    onPressed: () async {
                      await usbProvider.testArduinoResponse();
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.teal,
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                    ),
                    child: const Text(
                      'Test Response',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

            ],
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback? onPressed,
    bool isLoading = false,
  }) {
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: color.withOpacity(0.2),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withOpacity(0.5)),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onPressed,
          borderRadius: BorderRadius.circular(12),
          child: Center(
            child: isLoading
                ? SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      valueColor: AlwaysStoppedAnimation<Color>(color),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: color, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        label,
                        style: TextStyle(
                          color: color,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Future<void> _scanDevices(USBProvider usbProvider) async {
    _scanController.repeat();
    
    // Scan for devices
    await usbProvider.scanDevices();
    
    _scanController.stop();
    
    // Show scan results
    if (mounted) {
      if (usbProvider.availableDevices.isNotEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Found ${usbProvider.availableDevices.length} device(s)'),
            backgroundColor: Colors.green,
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No USB devices found'),
            backgroundColor: Colors.orange,
          ),
        );
      }
    }
  }

  Future<void> _toggleConnection(USBProvider usbProvider) async {
    if (usbProvider.isConnected) {
      await usbProvider.disconnect();
    } else {
      await usbProvider.connect();
    }
  }
} 