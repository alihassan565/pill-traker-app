import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:provider/provider.dart';
import '../models/medicine.dart';
import '../providers/medicine_provider.dart';
import '../providers/auth_provider.dart';

class AlarmScreen extends StatefulWidget {
  final String medicineId;
  final String recordId;
  final String alarmType;

  const AlarmScreen({
    super.key,
    required this.medicineId,
    required this.recordId,
    required this.alarmType,
  });

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  Medicine? _medicine;
  MedicineRecord? _record;
  bool _isLoading = true;
  final FlutterTts _flutterTts = FlutterTts();

  @override
  void initState() {
    super.initState();
    _initTts();
    _loadData();
    // Timer now starts after data loads (see _loadData)
  }

  Future<void> _loadData() async {
    try {
      final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);

      // Find the medicine - use where().firstOrNull pattern for null safety
      final foundMedicines = medicineProvider.medicines.where(
        (m) => m.id == widget.medicineId,
      );
      
      if (foundMedicines.isEmpty) {
        // Medicine not found - show error and exit
        if (mounted) {
          _showErrorAndExit('Medicine not found. It may have been deleted.');
        }
        return;
      }
      _medicine = foundMedicines.first;

      // Find the record
      final foundRecords = medicineProvider.todaysRecords.where(
        (r) => r.id == widget.recordId,
      );
      
      if (foundRecords.isEmpty) {
        // Record not found - show error and exit
        if (mounted) {
          _showErrorAndExit('Dose record not found.');
        }
        return;
      }
      _record = foundRecords.first;

      setState(() {
        _isLoading = false;
      });
      
      // Speak the reminder
      _speak();
      
      // NOW start the auto-dismiss timer after data is loaded
      Future.delayed(const Duration(seconds: 30), () {
        if (mounted && _record != null && !_record!.isTaken) {
          _handleMissed();
        }
      });
    } catch (e) {
      if (mounted) {
        _showErrorAndExit('Error loading alarm data: $e');
      }
    }
  }

  Future<void> _initTts() async {
    try {
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.5);
    } catch (e) {
      debugPrint("TTS Init Error: $e");
    }
  }

  Future<void> _speak() async {
    // Check setting
    try {
      final authProvider = Provider.of<AuthProvider>(context, listen: false);
      if (authProvider.userModel?.isVoiceEnabled != true) return;
    } catch (e) {
      debugPrint("Error checking voice setting: $e");
      return; 
    }

    if (_medicine != null) {
      try {
        await _flutterTts.speak("Time to take ${_medicine!.name}. ${_medicine!.dosage}");
      } catch (e) {
        debugPrint("TTS Speak Error: $e");
      }
    }
  }
  
  void _showErrorAndExit(String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Error'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.of(context).pop(); // Close dialog
              Navigator.of(context).pop(); // Close alarm screen
            },
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }
  
  void _handleTaken() async {
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    try {
      await medicineProvider.markDoseAsTakenFromAlarm(widget.recordId);
      if (mounted) {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (mounted) {
        _showErrorDialog(e.toString().replaceAll('Exception: ', ''));
      }
    }
  }

  void _handleMissed() async {
    final medicineProvider = Provider.of<MedicineProvider>(context, listen: false);
    await medicineProvider.markDoseAsMissedFromAlarm(widget.recordId);
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  void _handleSnooze() {
    // For now, just dismiss the alarm
    // In a real implementation, you might schedule a snooze alarm
    if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading || _medicine == null || _record == null) {
      return const Scaffold(
        body: Center(
          child: CircularProgressIndicator(),
        ),
      );
    }

    return Scaffold(
      backgroundColor: Colors.red.shade900,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Alarm icon
              const Icon(
                Icons.alarm,
                size: 100,
                color: Colors.white,
              ),
              const SizedBox(height: 32),

              // Time
              Text(
                '${_record!.scheduledTime.hour.toString().padLeft(2, '0')}:${_record!.scheduledTime.minute.toString().padLeft(2, '0')}',
                style: const TextStyle(
                  fontSize: 48,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const SizedBox(height: 16),

              // Medicine name
              Text(
                _medicine!.name,
                style: const TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.w500,
                  color: Colors.white,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),

              // Dosage
              Text(
                'Dosage: ${_medicine!.dosage}',
                style: const TextStyle(
                  fontSize: 18,
                  color: Colors.white70,
                ),
              ),
              const SizedBox(height: 8),

              // Instructions
              if (_medicine!.instructions != null && _medicine!.instructions!.isNotEmpty)
                Text(
                  _medicine!.instructions!,
                  style: const TextStyle(
                    fontSize: 16,
                    color: Colors.white70,
                  ),
                  textAlign: TextAlign.center,
                ),
              const SizedBox(height: 48),

              // Action buttons
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  // Snooze button
                  ElevatedButton.icon(
                    onPressed: _handleSnooze,
                    icon: const Icon(Icons.snooze),
                    label: const Text('Snooze'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white24,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    ),
                  ),

                  // Taken button
                  ElevatedButton.icon(
                    onPressed: _handleTaken,
                    icon: const Icon(Icons.check),
                    label: const Text('Taken'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 16),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 32),

              // Alarm type indicator
              Text(
                widget.alarmType == 'repeat' ? 'Repeat Alarm' : 'Medicine Reminder',
                style: const TextStyle(
                  fontSize: 14,
                  color: Colors.white60,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
