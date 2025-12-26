import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/main_view_model.dart';

class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  
  @override
  void initState() {
    super.initState();
    // Try to unlock automatically as soon as this screen appears
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _triggerAuth();
    });
  }

  void _triggerAuth() {
    Provider.of<MainViewModel>(context, listen: false).authenticateUser();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.lock_outline, size: 80, color: Colors.blue),
            const SizedBox(height: 20),
            const Text(
              "GAHA Locked",
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 10),
            const Text("Authenticate to access your codes"),
            const SizedBox(height: 30),
            ElevatedButton.icon(
              onPressed: _triggerAuth,
              icon: const Icon(Icons.fingerprint),
              label: const Text("Unlock"),
            ),
          ],
        ),
      ),
    );
  }
}