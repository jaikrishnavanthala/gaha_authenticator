import 'package:flutter/material.dart';
import '../data/account_model.dart';
import 'brand_icon_helper.dart'; // Import Helper

class AccountCard extends StatelessWidget {
  final Account account;
  final String code;
  final double progress;

  const AccountCard(
      {super.key,
      required this.account,
      required this.code,
      required this.progress});

  @override
  Widget build(BuildContext context) {
    // Dynamic Timer Color [cite: 462]
    final timerColor = progress > 0.5
        ? Colors.green
        : (progress > 0.2 ? Colors.orange : Colors.red);

    return Card(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Row(
          children: [
            // --- SMART ICON  ---
            BrandIconHelper.buildIcon(account.issuer, 40),

            const SizedBox(width: 16),

            // --- TEXT INFO ---
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(account.issuer,
                      style: const TextStyle(
                          fontWeight: FontWeight.bold, fontSize: 16)),
                  Text(account.accountName,
                      style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ),

            // --- CODE & TIMER ---
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(
                  code.replaceAllMapped(RegExp(r".{3}"),
                      (match) => "${match.group(0)} "), // Space out code
                  style: const TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                      color: Colors.blue),
                ),
                const SizedBox(height: 4),
                SizedBox(
                    height: 4,
                    width: 60,
                    child: LinearProgressIndicator(
                        value: progress,
                        color: timerColor,
                        backgroundColor: Colors.grey[200]))
              ],
            ),
          ],
        ),
      ),
    );
  }
}
