import 'package:flutter/material.dart';
import 'package:logging/logging.dart';
import '../services/permission_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  final Logger _logger = Logger('SplashScreen');

  @override
  void initState() {
    super.initState();
    _initializeApp();
  }

  Future<void> _initializeApp() async {
    await Future.delayed(const Duration(seconds: 2));
    
    // Request permissions on app launch
    await _requestPermissions();
    
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/auth');
    }
  }
  
  Future<void> _requestPermissions() async {
    try {
      // Request all required permissions
      final results = await PermissionService.requestAllPermissions();
      
      // Show a message if permissions were denied
      if (results['notification'] == false || results['exactAlarm'] == false) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Some permissions were denied. Medicine reminders may not work properly.'),
              duration: Duration(seconds: 3),
            ),
          );
        }
      }
    } catch (e) {
      _logger.severe('Error requesting permissions: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final backgroundColor = Theme.of(context).scaffoldBackgroundColor;
    final primaryColor = Theme.of(context).colorScheme.primary;
    
    return Scaffold(
      backgroundColor: backgroundColor,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'PILLTRACKER +',
              style: TextStyle(
                fontSize: 32,
                fontWeight: FontWeight.bold,
                color: primaryColor,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'Powered by Ali Hassan',
              style: TextStyle(
                fontSize: 14,
                color: Colors.grey,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(height: 32),
            CircularProgressIndicator(
              valueColor: AlwaysStoppedAnimation<Color>(primaryColor),
            ),
          ],
        ),
      ),
    );
  }
}
