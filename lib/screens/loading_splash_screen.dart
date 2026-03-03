import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/auth_provider.dart';
import '../models/user.dart';

class LoadingSplashScreen extends StatefulWidget {
  final String email;
  final String password;
  final bool isLogin;
  final String? firstName;
  final String? lastName;
  final String? phone;

  const LoadingSplashScreen({
    super.key,
    required this.email,
    required this.password,
    required this.isLogin,
    this.firstName,
    this.lastName,
    this.phone,
  });

  @override
  State<LoadingSplashScreen> createState() => _LoadingSplashScreenState();
}

class _LoadingSplashScreenState extends State<LoadingSplashScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  String _displayText = '';
  final String _fullText = 'Loading...';
  bool _isDeleting = false;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 100),
    );
    _startTypingAnimation();
    _performAuth();
  }

  Future<void> _performAuth() async {
    final authProvider = Provider.of<AuthProvider>(context, listen: false);
    String? error;

    // Perform authentication
    if (widget.isLogin) {
      error = await authProvider.signIn(widget.email, widget.password);
    } else {
      error = await authProvider.signUp(widget.email, widget.password);
    }

    // Handle errors
    if (error != null) {
      if (mounted) {
        // Show error and go back to auth screen
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(error)),
        );
      }
      return;
    }

    // If signup, create profile
    if (!widget.isLogin) {
      final user = User(
        uid: authProvider.firebaseUser!.uid,
        email: widget.email,
        firstName: widget.firstName ?? '',
        lastName: widget.lastName ?? '',
        phone: widget.phone?.isNotEmpty == true ? widget.phone : null,
      );
      await authProvider.createUserProfile(user);
    }

    // Wait for auth provider to finish loading user data
    int waitCount = 0;
    while (authProvider.isLoading && waitCount < 50) {
      await Future.delayed(const Duration(milliseconds: 100));
      waitCount++;
    }



    // Navigate to home
    if (mounted) {
      Navigator.of(context).pushReplacementNamed('/home');
    }
  }

  void _startTypingAnimation() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (!mounted) return;

      setState(() {
        if (!_isDeleting) {
          // Typing forward
          if (_currentIndex < _fullText.length) {
            _displayText = _fullText.substring(0, _currentIndex + 1);
            _currentIndex++;
          } else {
            // Wait a bit before deleting
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                setState(() {
                  _isDeleting = true;
                });
                _startTypingAnimation();
              }
            });
            return;
          }
        } else {
          // Deleting backward
          if (_currentIndex > 0) {
            _currentIndex--;
            _displayText = _fullText.substring(0, _currentIndex);
          } else {
            // Wait a bit before typing again
            Future.delayed(const Duration(milliseconds: 500), () {
              if (mounted) {
                setState(() {
                  _isDeleting = false;
                });
                _startTypingAnimation();
              }
            });
            return;
          }
        }
      });

      _startTypingAnimation();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF4CAF50),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // App Icon
            Container(
              width: 120,
              height: 120,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.2),
                    blurRadius: 20,
                    spreadRadius: 5,
                  ),
                ],
              ),
              child: const Icon(
                Icons.medication_rounded,
                size: 80,
                color: Color(0xFF4CAF50),
              ),
            ),
            const SizedBox(height: 48),
            
            // Typing animation text
            SizedBox(
              height: 40,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    _displayText,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      color: Colors.white,
                      letterSpacing: 1.2,
                    ),
                  ),
                  Container(
                    width: 2,
                    height: 24,
                    margin: const EdgeInsets.only(left: 2),
                    color: Colors.white,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 80),
            
            // Footer
            const Text(
              'Powered by Ali Hassan',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white70,
                letterSpacing: 0.5,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
