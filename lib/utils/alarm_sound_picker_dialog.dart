import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../providers/auth_provider.dart';
import '../services/alarm_sound_service.dart';

class AlarmSoundPickerDialog extends StatefulWidget {
  const AlarmSoundPickerDialog({super.key});

  @override
  State<AlarmSoundPickerDialog> createState() => _AlarmSoundPickerDialogState();
}

class _AlarmSoundPickerDialogState extends State<AlarmSoundPickerDialog> {
  bool _isLoading = false;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Select Alarm Sound'),
      content: const Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'To ensure you never miss a dose, please select a loud alarm sound for your medicine reminders.',
          ),
          SizedBox(height: 16),
          Text(
            'Important: This will be used for all serious medicine reminders.',
            style: TextStyle(fontWeight: FontWeight.bold, color: Colors.red),
          ),
        ],
      ),
      actions: [
        if (_isLoading)
          const Center(child: CircularProgressIndicator())
        else ...[
          TextButton(
            onPressed: () async {
              // Mark as default selected in prefs
              final prefs = await SharedPreferences.getInstance();
              await prefs.setString('alarm_ringtone_uri', 'default');
              if (mounted) {
                 Navigator.of(context).pop();
              }
            },
            child: const Text('Use Default'),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              setState(() => _isLoading = true);
              final uri = await AlarmSoundService.pickAlarmSound();
              
              if (uri != null) {
                // 1. Persist to SharedPreferences (Critical for next launch)
                final prefs = await SharedPreferences.getInstance();
                await prefs.setString('alarm_ringtone_uri', uri);

                // 2. Persist to User Profile (Cloud)
                if (mounted) {
                   await Provider.of<AuthProvider>(context, listen: false).updateAlarmTone(uri);
                }
              }

              setState(() => _isLoading = false);

              if (mounted) {
                Navigator.of(context).pop(); // CLOSE POPUP
                if (uri != null) {
                   ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Alarm sound saved successfully!')),
                   );
                }
              }
            },
            icon: const Icon(Icons.alarm),
            label: const Text('Select System Sound'),
          ),
        ],
      ],
    );
  }
}
