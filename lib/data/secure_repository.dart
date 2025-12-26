import 'dart:convert';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'account_model.dart';

class SecureRepository {
  // PHASE 8b SECURITY UPDATE:
  // We explicitly enable encryptedSharedPreferences to ensure
  // hardware-backed encryption (matching the Android Native "Jetpack Security" standard).
  final _storage = const FlutterSecureStorage(
    aOptions: AndroidOptions(
      encryptedSharedPreferences: true,
    ),
  );

  static const _keyAccounts = 'gaha_accounts_list';

  // Fetch accounts from the Vault
  Future<List<Account>> getAccounts() async {
    final String? jsonString = await _storage.read(key: _keyAccounts);
    if (jsonString == null) return [];
    try {
      final List<dynamic> jsonList = jsonDecode(jsonString);
      return jsonList.map((e) => Account.fromJson(e)).toList();
    } catch (e) {
      // Return empty list on corruption to prevent app crash
      return [];
    }
  }

  // Save accounts to the Vault
  Future<void> saveAccounts(List<Account> accounts) async {
    final String jsonString = jsonEncode(
      accounts.map((account) => account.toJson()).toList(),
    );
    await _storage.write(key: _keyAccounts, value: jsonString);
  }

  Future<void> addAccount(Account newAccount) async {
    final List<Account> currentList = await getAccounts();
    currentList.add(newAccount);
    await saveAccounts(currentList);
  }

  Future<void> updateAccount(Account updatedAccount) async {
    final List<Account> currentList = await getAccounts();
    final index = currentList.indexWhere((acc) => acc.id == updatedAccount.id);
    if (index != -1) {
      currentList[index] = updatedAccount;
      await saveAccounts(currentList);
    }
  }

  Future<void> deleteAccount(String id) async {
    final List<Account> currentList = await getAccounts();
    currentList.removeWhere((account) => account.id == id);
    await saveAccounts(currentList);
  }

  // --- PHASE 8b: SESSION NUKE ---
  // This physically wipes the encrypted keys from the device storage.
  // Critical for preventing "Ghost Data" when switching users.
  Future<void> clearAllData() async {
    await _storage.deleteAll();
  }
}