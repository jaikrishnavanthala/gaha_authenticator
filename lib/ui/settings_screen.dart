import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/main_view_model.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Settings")),
      body: ListView(
        children: [
          const SizedBox(height: 10),
          _buildSectionHeader("Data Backup"),

          // --- EXPORT BUTTON ---
          ListTile(
            leading: const Icon(Icons.upload_file),
            title: const Text("Backup Accounts"),
            subtitle: const Text("Export your tokens to a secure file"),
            onTap: () => _showExportDialog(context),
          ),

          // --- IMPORT BUTTON ---
          ListTile(
            leading: const Icon(Icons.download_for_offline),
            title: const Text("Restore Backup"),
            subtitle: const Text("Import tokens from a backup file"),
            onTap: () => _showImportDialog(context),
          ),

          const Divider(height: 40),
          _buildSectionHeader("Account"),

          // --- INSTAGRAM STYLE LOGOUT SECTION ---
          ListTile(
            leading:
                const Icon(Icons.swap_horiz_outlined, color: Colors.black87),
            title: const Text("Switch Accounts",
                style: TextStyle(
                    color: Colors.blueAccent, fontWeight: FontWeight.w600)),
            onTap: () {
              // Switch account is just logout -> login with different email
              context.read<MainViewModel>().logout(context);
            },
          ),
          ListTile(
            leading: const Icon(Icons.logout, color: Colors.redAccent),
            title: const Text("Log Out",
                style: TextStyle(
                    color: Colors.redAccent, fontWeight: FontWeight.w600)),
            onTap: () => _showLogoutConfirmation(context),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String title) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
            fontSize: 12, fontWeight: FontWeight.bold, color: Colors.grey),
      ),
    );
  }

  // --- DIALOGS ---

  void _showExportDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Create Backup Password"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
                "Enter a password to encrypt your backup file. You will need this to restore it."),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(ctx);
              if (passCtrl.text.isNotEmpty) {
                // Trigger Export
                context.read<MainViewModel>().exportAccounts(passCtrl.text);
              }
            },
            child: const Text("Export"),
          ),
        ],
      ),
    );
  }

  void _showImportDialog(BuildContext context) {
    final passCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Enter Backup Password"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text("Enter the password you used to encrypt this file."),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: const InputDecoration(labelText: "Password"),
            ),
          ],
        ),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Navigator.pop(ctx);
              if (passCtrl.text.isNotEmpty) {
                // Trigger Import
                bool success = await context
                    .read<MainViewModel>()
                    .pickAndRestoreBackup(passCtrl.text);
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                        content: Text(success
                            ? "Restored successfully!"
                            : "Failed: Wrong password or file.")),
                  );
                }
              }
            },
            child: const Text("Restore"),
          ),
        ],
      ),
    );
  }

  void _showLogoutConfirmation(BuildContext context) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Log Out?"),
        content: const Text("Are you sure you want to log out?"),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(ctx), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              context.read<MainViewModel>().logout(context);
            },
            child: const Text("Log Out", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }
}
