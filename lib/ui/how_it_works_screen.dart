import 'package:flutter/material.dart';

class HowItWorksScreen extends StatelessWidget {
  const HowItWorksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("How it Works")),
      body: ListView(
        padding: const EdgeInsets.all(24.0),
        children: const [
          _StepTile(
            icon: Icons.qr_code_scanner,
            title: "1. Scan a QR Code",
            desc:
                "Use the scanner to add accounts from Google, Facebook, or your work.",
          ),
          _StepTile(
            icon: Icons.lock,
            title: "2. Secure Your Data",
            desc:
                "Your codes are protected by biometrics and AES-256 encryption.",
          ),
          _StepTile(
            icon: Icons.cloud_sync,
            title: "3. Cloud Sync",
            desc: "Sign in with Google to back up your codes online securely.",
          ),
          _StepTile(
            icon: Icons.devices,
            title: "4. Transfer Accounts",
            desc:
                "Use the 'Transfer' feature to move your codes to a new device.",
          ),
        ],
      ),
    );
  }
}

class _StepTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String desc;

  const _StepTile(
      {required this.icon, required this.title, required this.desc});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24.0),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 40, color: Colors.blue),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                Text(desc,
                    style: const TextStyle(fontSize: 14, color: Colors.grey)),
              ],
            ),
          )
        ],
      ),
    );
  }
}
