import 'package:flutter/material.dart';
import 'medicine_list_screen.dart';
import 'reports_screen.dart';
import 'settings_screen.dart';
import 'package:animations/animations.dart';
import '../services/permission_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _checkAndRequestPermissions();
    });
  }

  Future<void> _checkAndRequestPermissions() async {
    // 1. Request standard permissions
    await PermissionService.requestAllPermissions();

    // 2. Strict Exact Alarm Requirement
    if (!await PermissionService.requestExactAlarmPermission()) {
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: const Text("Exact Alarm Required"),
            content: const Text(
              "This app cannot function without exact alarms. "
              "Medication reminders must ring on time."
            ),
            actions: [
              TextButton(
                onPressed: () {
                   Navigator.pop(context);
                   PermissionService.requestExactAlarmPermission();
                },
                child: const Text("Enable"),
              )
            ],
          ),
        );
      }
    }

    // 3. Battery Optimization (Strict check)
    // Run this check every time the app opens until granted
    if (!await PermissionService.isIgnoringBatteryOptimizations()) {
      if (mounted) {
        await showDialog(
          context: context,
          barrierDismissible: false,
          builder: (_) => AlertDialog(
            title: const Text('Critical: Alarm Reliability'),
            content: const Text(
              'To ensure your medicine alarms ring exactly on time, please disable battery optimization for this app.\n\n'
              '1. Tap "Disable Optimization"\n'
              '2. Find "Medicine Tracker"\n'
              '3. Select "Don\'t Optimize" or "Unrestricted"',
            ),
            actions: [
              TextButton(
                onPressed: () {
                  Navigator.of(context).pop();
                },
                child: const Text('Later'),
              ),
              ElevatedButton(
                onPressed: () async {
                  Navigator.of(context).pop();
                  await PermissionService.requestBatteryOptimization();
                },
                child: const Text('Disable Optimization'),
              ),
            ],
          ),
        );
      }
    }
  }

  final List<Widget> _widgetOptions = <Widget>[
    const MedicineListScreen(),
    const ReportsScreen(),
    const SettingsScreen(),
  ];

  void _onItemTapped(int index) {
    setState(() {
      _selectedIndex = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: PageTransitionSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation, secondaryAnimation) {
          return FadeThroughTransition(
            animation: animation,
            secondaryAnimation: secondaryAnimation,
            child: child,
          );
        },
        child: _widgetOptions.elementAt(_selectedIndex),
      ),
      bottomNavigationBar: BottomNavigationBar(
        items: const <BottomNavigationBarItem>[
          BottomNavigationBarItem(
            icon: Icon(Icons.medication_rounded),
            label: 'Medicines',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.bar_chart_rounded),
            label: 'Reports',
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.settings_rounded),
            label: 'Settings',
          ),
        ],
        currentIndex: _selectedIndex,
        selectedItemColor: Theme.of(context).colorScheme.primary,
        unselectedItemColor: Colors.grey,
        onTap: _onItemTapped,
        type: BottomNavigationBarType.fixed,
        elevation: 8,
        showSelectedLabels: true,
        showUnselectedLabels: true,
      ),
    );
  }
}
