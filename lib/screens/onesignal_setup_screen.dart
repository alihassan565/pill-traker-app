import 'package:flutter/material.dart';
import '../services/secure_key_store.dart';
import '../services/one_signal_rest_service.dart';

/// Debug screen to initialize OneSignal REST API key
/// Call this ONCE, then you can remove it or hide it
class OneSignalSetupScreen extends StatefulWidget {
  const OneSignalSetupScreen({super.key});

  @override
  State<OneSignalSetupScreen> createState() => _OneSignalSetupScreenState();
}

class _OneSignalSetupScreenState extends State<OneSignalSetupScreen> {
  bool _isInitialized = false;
  bool _isLoading = false;
  String _message = '';

  Future<void> _initializeKey() async {
    setState(() {
      _isLoading = true;
      _message = 'Saving REST API key securely...';
    });

    try {
      await SecureKeyStore.saveRestKeyOnce();
      setState(() {
        _isInitialized = true;
        _message = '✅ REST API key saved successfully!\n\nYou can now use OneSignal REST service.';
      });
    } catch (e) {
      setState(() {
        _message = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  Future<void> _testNotification() async {
    setState(() {
      _isLoading = true;
      _message = 'Sending test notification...';
    });

    try {
      // This will send to all users - for testing only
      final success = await OneSignalRestService.sendNotificationToAll(
        title: 'Test Notification',
        message: 'OneSignal REST API is working! 🎉',
        data: {'test': 'true'},
      );

      setState(() {
        _message = success
            ? '✅ Test notification sent successfully!'
            : '❌ Failed to send notification. Check logs.';
      });
    } catch (e) {
      setState(() {
        _message = '❌ Error: $e';
      });
    } finally {
      setState(() {
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('OneSignal Setup'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'OneSignal REST API Setup',
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 16),
            const Text(
              'This screen helps you initialize the OneSignal REST API key securely.',
              style: TextStyle(fontSize: 14, color: Colors.grey),
            ),
            const SizedBox(height: 32),
            
            if (!_isInitialized) ...[
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _initializeKey,
                icon: const Icon(Icons.key),
                label: const Text('Initialize REST API Key'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                ),
              ),
              const SizedBox(height: 16),
              const Text(
                '⚠️ Run this ONCE only. After initialization, you can remove this screen.',
                style: TextStyle(fontSize: 12, color: Colors.orange),
              ),
            ] else ...[
              ElevatedButton.icon(
                onPressed: _isLoading ? null : _testNotification,
                icon: const Icon(Icons.send),
                label: const Text('Send Test Notification'),
                style: ElevatedButton.styleFrom(
                  padding: const EdgeInsets.all(16),
                  backgroundColor: Colors.green,
                ),
              ),
            ],
            
            const SizedBox(height: 32),
            
            if (_isLoading)
              const Center(child: CircularProgressIndicator())
            else if (_message.isNotEmpty)
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: _message.contains('✅')
                      ? Colors.green.withOpacity(0.1)
                      : Colors.red.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: _message.contains('✅') ? Colors.green : Colors.red,
                  ),
                ),
                child: Text(
                  _message,
                  style: TextStyle(
                    color: _message.contains('✅') ? Colors.green : Colors.red,
                    fontSize: 14,
                  ),
                ),
              ),
            
            const Spacer(),
            
            const Divider(),
            const SizedBox(height: 16),
            
            const Text(
              'Configuration Details:',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text('App ID: dee09aa1-25db-4a52-bd5d-b34e4ad7575d'),
            const Text('REST API Key: Stored securely (hidden)'),
          ],
        ),
      ),
    );
  }
}
