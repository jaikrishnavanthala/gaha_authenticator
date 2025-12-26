import 'package:flutter/material.dart';

class TransferScreen extends StatelessWidget {
  final VoidCallback onExportTap;
  final VoidCallback onImportTap;

  const TransferScreen({
    super.key,
    required this.onExportTap,
    required this.onImportTap,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Transfer Accounts")),
      body: Container(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Icon(Icons.phonelink_setup, size: 80, color: Colors.blue),
            const SizedBox(height: 24),
            const Text(
              "Move accounts to another device",
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            const Text(
              "You can export your accounts securely and import them on your new phone.",
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey),
            ),
            const Spacer(),
            _TransferButton(
              icon: Icons.upload,
              title: "Export Accounts",
              subtitle: "Create a backup string",
              onTap: onExportTap,
            ),
            const SizedBox(height: 16),
            _TransferButton(
              icon: Icons.download,
              title: "Import Accounts",
              subtitle: "Scan or paste data",
              onTap: onImportTap,
              isOutlined: true,
            ),
            const Spacer(),
          ],
        ),
      ),
    );
  }
}

class _TransferButton extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isOutlined;

  const _TransferButton({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isOutlined = false,
  });

  @override
  Widget build(BuildContext context) {
    final child = Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(icon),
        const SizedBox(width: 12),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            Text(subtitle, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ],
    );

    return SizedBox(
      width: double.infinity,
      height: 60,
      child: isOutlined
          ? OutlinedButton(onPressed: onTap, child: child)
          : ElevatedButton(onPressed: onTap, child: child),
    );
  }
}
