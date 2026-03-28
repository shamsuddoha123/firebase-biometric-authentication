import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:local_auth/local_auth.dart';
import 'fingerhome.dart';

class FingerAuth extends StatefulWidget {
  const FingerAuth({super.key});

  @override
  State<FingerAuth> createState() => _FingerAuthState();
}

class _FingerAuthState extends State<FingerAuth> with SingleTickerProviderStateMixin {
  final LocalAuthentication auth = LocalAuthentication();
  late AnimationController _animationController;
  late Animation<double> _scaleAnimation;
  bool _canCheckBiometrics = false;
  String _authStatus = "Checking biometric capability...";

  @override
  void initState() {
    super.initState();
    _checkBiometrics();

    // Pulse animation for the fingerprint icon
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 2),
    )..repeat(reverse: true);

    _scaleAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _checkBiometrics() async {
    if (kIsWeb) {
      setState(() {
        _canCheckBiometrics = false;
        _authStatus = "Biometrics are not supported on the Web. Please run on Android or iOS.";
      });
      return;
    }

    bool canCheck = false;
    try {
      canCheck = await auth.canCheckBiometrics;
    } catch (e) {
      setState(() {
        _authStatus = "Error checking biometrics: $e";
      });
      return;
    }

    if (!mounted) return;

    setState(() {
      _canCheckBiometrics = canCheck;
      _authStatus = canCheck 
          ? "Biometrics available. Tap to authenticate." 
          : "Biometrics not available on this device.";
    });

    if (canCheck) {
      // Auto-trigger authentication if available
      _authenticate();
    }
  }

  Future<void> _authenticate() async {
    if (kIsWeb) {
      _showErrorSnackbar("Web doesn't support local_auth. Try an emulator.");
      return;
    }
    try {
      final bool authenticated = await auth.authenticate(
        localizedReason: 'Please authenticate to proceed to the Home Page',
        biometricOnly: true,
        persistAcrossBackgrounding: true,
      );

      if (!mounted) return;

      if (authenticated) {
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (context) => const FingerHome()),
        );
      } else {
        setState(() {
          _authStatus = "Authentication failed. Please try again.";
        });
      }
    } on LocalAuthException catch (e) {
      if (!mounted) return;
      setState(() {
        _authStatus = "Authentication error: ${e.description}";
      });
      _showErrorSnackbar(e.description ?? e.toString());
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _authStatus = "Unexpected error: $e";
      });
      _showErrorSnackbar(e.toString());
    }
  }

  void _showErrorSnackbar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Security Check',
                style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  color: Colors.black,
                  fontFamily: 'Georgia',
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Unlock with Fingerprint',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey.shade600,
                  fontFamily: 'Georgia',
                ),
              ),
              const SizedBox(height: 60),
              
              // Cute pulsing fingerprint icon
              GestureDetector(
                onTap: _authenticate,
                child: ScaleTransition(
                  scale: _scaleAnimation,
                  child: Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      // ignore: deprecated_member_use
                      color: Colors.blue.withOpacity(0.1),
                    ),
                    child: const Icon(
                      Icons.fingerprint,
                      size: 100,
                      color: Colors.blueAccent,
                    ),
                  ),
                ),
              ),
              
              const SizedBox(height: 60),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 40),
                child: Text(
                  _authStatus,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 14,
                    color: _authStatus.contains('error') || _authStatus.contains('failed') 
                        ? Colors.redAccent 
                        : Colors.grey.shade500,
                  ),
                ),
              ),
              
              if (!_canCheckBiometrics)
                Padding(
                  padding: const EdgeInsets.only(top: 20),
                  child: Column(
                    children: [
                      TextButton(
                        onPressed: _checkBiometrics,
                        child: const Text('Retry Capability Check'),
                      ),
                      if (kIsWeb)
                        Padding(
                          padding: const EdgeInsets.only(top: 20),
                          child: ElevatedButton(
                            onPressed: () {
                              Navigator.of(context).pushReplacement(
                                MaterialPageRoute(builder: (context) => const FingerHome()),
                              );
                            },
                            child: const Text('Bypass for Web Demo'),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
