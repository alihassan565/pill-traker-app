import 'package:flutter/material.dart';
import 'package:android_intent_plus/android_intent.dart';
import 'package:permission_handler/permission_handler.dart';

class DeviceOptimizationScreen extends StatefulWidget {
  const DeviceOptimizationScreen({super.key});

  @override
  State<DeviceOptimizationScreen> createState() => _DeviceOptimizationScreenState();
}

class _DeviceOptimizationScreenState extends State<DeviceOptimizationScreen> with WidgetsBindingObserver {
  bool _isIgnoreBatteryOptimizationsGranted = false;
  bool _isScheduleExactAlarmGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _checkPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _checkPermissions();
    }
  }

  Future<void> _checkPermissions() async {
    final batteryStatus = await Permission.ignoreBatteryOptimizations.status;
    final alarmStatus = await Permission.scheduleExactAlarm.status;

    if (mounted) {
      setState(() {
        _isIgnoreBatteryOptimizationsGranted = batteryStatus.isGranted;
        _isScheduleExactAlarmGranted = alarmStatus.isGranted;
      });
    }
  }

  Future<void> _requestBatteryOptimizations() async {
    await Permission.ignoreBatteryOptimizations.request();
    _checkPermissions();
  }

  Future<void> _requestExactAlarm() async {
    // On Android 12+, this directs to settings
    await Permission.scheduleExactAlarm.request(); 
    _checkPermissions();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Device Optimization'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Critical Settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            _buildPermissionTile(
              title: 'Battery Optimization',
              subtitle: 'Prevent the system from killing the app in background.',
              isGranted: _isIgnoreBatteryOptimizationsGranted,
              onTap: _requestBatteryOptimizations,
            ),
            _buildPermissionTile(
              title: 'Exact Alarms',
              subtitle: 'Ensure alarms ring at the precise scheduled time.',
              isGranted: _isScheduleExactAlarmGranted,
              onTap: _requestExactAlarm,
            ),
            
            const Divider(height: 32),
            
            const Text(
              'Manufacturer Settings',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              'Please verify these manual settings for your device manufacturer:',
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 16),
            
            _buildManufacturerTile(
              context,
              'Samsung',
              'Settings > Apps > Medicine Tracker > Battery > Unrestricted',
            ),
            _buildManufacturerTile(
              context,
              'Xiaomi / Redmi / POCO',
              '1. Security > Permissions > Autostart > Enable Medicine Tracker\n2. Settings > Battery > App Battery Saver > Medicine Tracker > No Restrictions',
            ),
            _buildManufacturerTile(
              context,
              'Oppo / Realme',
              'Settings > Battery > App Battery Management > Medicine Tracker > Allow Foreground Activity & Allow Background Activity',
            ),
            _buildManufacturerTile(
              context,
              'Vivo',
              'Settings > Battery > High Background Power Consumption > Enable Medicine Tracker',
            ),
             _buildManufacturerTile(
              context,
               'Huawei',
              'Settings > Battery > App Launch > Medicine Tracker > Manage Manually > Enable Auto-launch, Secondary launch, and Run in background',
            ),
            const SizedBox(height: 24),
             Center(
              child: ElevatedButton.icon(
                onPressed: () async {
                  const intent = AndroidIntent(
                    action: 'android.settings.SETTINGS',
                  );
                  await intent.launch();
                },
                icon: const Icon(Icons.settings),
                label: const Text('Open System Settings'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionTile({
    required String title,
    required String subtitle,
    required bool isGranted,
    required VoidCallback onTap,
  }) {
    return Card(
      color: isGranted ? Colors.green.shade50 : Colors.orange.shade50,
      child: ListTile(
        leading: Icon(
          isGranted ? Icons.check_circle : Icons.warning_amber_rounded,
          color: isGranted ? Colors.green : Colors.orange,
          size: 32,
        ),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(subtitle),
        trailing: isGranted 
            ? null 
            : ElevatedButton(
                onPressed: onTap,
                child: const Text('Fix'),
              ),
      ),
    );
  }

  Widget _buildManufacturerTile(BuildContext context, String title, String instructions) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: ExpansionTile(
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Text(instructions),
          ),
        ],
      ),
    );
  }
}
