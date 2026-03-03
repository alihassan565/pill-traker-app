import 'dart:convert';
import 'package:onesignal_flutter/onesignal_flutter.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'providers/auth_provider.dart';
import 'providers/medicine_provider.dart';
import 'providers/theme_provider.dart';
import 'screens/alarm_screen.dart';
import 'screens/auth_screen.dart';
import 'screens/home_screen.dart';
import 'screens/create_profile_screen.dart';
import 'screens/splash_screen.dart';
import 'services/notification_service.dart';
import 'services/connectivity_service.dart';
import 'services/timezone_service.dart';
import 'utils/alarm_sound_picker_dialog.dart';
import 'firebase_options.dart';


// Global navigator key for navigation from notification callbacks
final GlobalKey<NavigatorState> navigatorKey = GlobalKey<NavigatorState>();

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // Enable offline persistence for Firestore
  try {
    FirebaseFirestore.instance.settings = const Settings(
      persistenceEnabled: true,
      cacheSizeBytes: Settings.CACHE_SIZE_UNLIMITED,
    );
  } catch (e) {
    debugPrint('Error enabling Firestore persistence: $e');
  }
  
  await TimezoneService.init();
  final notificationService = NotificationService();
  await notificationService.initialize(onNotificationTap: _onNotificationTap);

  // Initialize OneSignal
  OneSignal.initialize("dee09aa1-25db-4a52-bd5d-b34e4ad7575d");
  OneSignal.Notifications.requestPermission(true);
  
  OneSignal.Notifications.addClickListener((event) {
    debugPrint("OneSignal Notification Clicked: ${event.notification.jsonRepresentation()}");
    final actionId = event.result.actionId;
    final recordId = event.notification.additionalData?['recordId'];
    
    if (actionId == "TAKEN" && recordId != null) {
       debugPrint("Mark as Taken clicked for $recordId");
       final context = navigatorKey.currentContext;
       if (context != null) {
          Provider.of<MedicineProvider>(context, listen: false).markRecordTaken(recordId);
       }
    }
  });

  // Reschedule all alarms to survive reboot/timezone changes
  await NotificationService.rescheduleAll();

  runApp(const MyApp());
}

void _onNotificationTap(String? payload) {
  if (payload != null) {
    try {
      final data = jsonDecode(payload);
      if (data['type'] == 'alarm') {
        final medicineId = data['medicineId'];
        final recordId = data['recordId'];
        final alarmType = data['alarmType'];

        // Navigate to alarm screen
        navigatorKey.currentState?.pushNamed(
          '/alarm',
          arguments: {
            'medicineId': medicineId,
            'recordId': recordId,
            'alarmType': alarmType,
          },
        );
      }
    } catch (e) {
      // Handle invalid payload
      debugPrint('Invalid notification payload: $payload');
    }
  }
}



class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final ConnectivityService _connectivityService = ConnectivityService();

  @override
  void dispose() {
    _connectivityService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => ThemeProvider()),
        ChangeNotifierProvider(create: (_) => AuthProvider()),
        ChangeNotifierProvider(create: (_) => MedicineProvider()),
        Provider<ConnectivityService>.value(value: _connectivityService),
      ],
      child: Consumer<ThemeProvider>(
        builder: (context, themeProvider, _) {
          return StreamBuilder<bool>(
            stream: _connectivityService.connectionChange,
            builder: (context, snapshot) {
              // Show snackbar when connection is restored
              if (snapshot.hasData && snapshot.data == true) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                   if (navigatorKey.currentContext != null) {
                     ScaffoldMessenger.of(navigatorKey.currentContext!).showSnackBar(
                      const SnackBar(
                        content: Text('Connection restored - Syncing data...'),
                        backgroundColor: Colors.green,
                        duration: Duration(seconds: 2),
                      ),
                    );
                   }
                });
              }
              
              return MaterialApp(
                navigatorKey: navigatorKey,
                title: 'Medicine Tracker',
                debugShowCheckedModeBanner: false,
                theme: themeProvider.themeData,
                themeMode: themeProvider.themeMode,
                home: const SplashScreen(),
                routes: {
                  '/auth': (context) => const AuthWrapper(),
                  '/home': (context) => const HomeScreen(),
                  '/create-profile': (context) => const CreateProfileScreen(),
                  '/alarm': (context) {
                    final args = ModalRoute.of(context)!.settings.arguments as Map<String, String>?;
                    return AlarmScreen(
                      medicineId: args?['medicineId'] ?? '',
                      recordId: args?['recordId'] ?? '',
                      alarmType: args?['alarmType'] ?? '',
                    );
                  },
                },
              );
            }
          );
        },
      ),
    );
  }
}

class AuthWrapper extends StatelessWidget {
  const AuthWrapper({super.key});

  @override
  Widget build(BuildContext context) {
    return Consumer<AuthProvider>(
      builder: (context, authProvider, _) {
        if (authProvider.isLoading) {
          return const Scaffold(
            body: Center(
              child: CircularProgressIndicator(
                color: Color(0xFF4CAF50),
              ),
            ),
          );
        }

        if (authProvider.isAuthenticated) {
          if (authProvider.userModel != null) {
            // Check if user has selected an alarm tone (Local + Cloud check)
            WidgetsBinding.instance.addPostFrameCallback((_) async {
              if (navigatorKey.currentContext != null) {
                 final prefs = await SharedPreferences.getInstance();
                 final hasLocalRingtone = prefs.getString('alarm_ringtone_uri') != null;
                 final hasCloudRingtone = authProvider.userModel!.alarmToneUri != null;

                 if (!hasLocalRingtone && !hasCloudRingtone) {
                    showDialog(
                      context: navigatorKey.currentContext!,
                      barrierDismissible: false,
                      builder: (context) => const AlarmSoundPickerDialog(),
                    );
                 }
              }
            });
            return const HomeScreen();
          } else {
            return const CreateProfileScreen();
          }
        } else {
          return const AuthScreen();
        }
      },
    );
  }
}

