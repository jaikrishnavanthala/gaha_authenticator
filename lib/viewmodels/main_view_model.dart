import 'dart:async';
import 'dart:convert';
import 'dart:io'; // REQUIRED for file handling
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:base32/base32.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';
import 'package:share_plus/share_plus.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart'; // REQUIRED for Google Logout
import 'package:path_provider/path_provider.dart'; // REQUIRED for saving files
import 'package:file_picker/file_picker.dart'; // REQUIRED for picking backups
import 'package:intl/intl.dart'; // REQUIRED for backup timestamps

import '../data/account_model.dart';
import '../data/secure_repository.dart';
import '../data/backup_crypto.dart';

class MainViewModel extends ChangeNotifier {
  final SecureRepository _repository = SecureRepository();
  final LocalAuthentication auth = LocalAuthentication();

  List<Account> _accounts = [];
  List<Account> get accounts => _accounts;

  Map<String, String> _currentCodes = {};
  Map<String, String> get currentCodes => _currentCodes;

  double _progress = 0.0;
  double get progress => _progress;

  Timer? _timer;

  bool _isUnlocked = false;
  bool get isUnlocked => _isUnlocked;

  // Constructor
  MainViewModel();

  // --- INITIALIZATION ---
  Future<void> initializeData() async {
    await loadAccounts();
    await _downloadFromCloud();
  }

  // --- AUTHENTICATION & LOGOUT (NEW) ---

  /// Logs the user out of Firebase and Google to allow Account Switching
  Future<void> logout(BuildContext context) async {
    try {
      // 1. Stop timer to prevent memory leaks
      _timer?.cancel();

      // 2. Sign out of Firebase
      await FirebaseAuth.instance.signOut();

      // 3. Sign out of Google (Crucial for "Switch Account" to actually work)
      await GoogleSignIn().signOut();

      // 4. Clear local state in memory
      await clearLocalState();

      // 5. Navigate back to Login Screen
      // Assuming your login route is named '/login'
      if (context.mounted) {
        Navigator.of(context)
            .pushNamedAndRemoveUntil('/login', (route) => false);
      }
    } catch (e) {
      debugPrint("Error logging out: $e");
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Logout failed: $e")),
        );
      }
    }
  }

  // --- BIOMETRIC SECURITY ---
  Future<void> authenticateUser() async {
    try {
      final bool canCheckBiometrics = await auth.canCheckBiometrics;
      final bool isDeviceSupported = await auth.isDeviceSupported();

      if (!canCheckBiometrics || !isDeviceSupported) {
        debugPrint("Biometrics not available - Unlocking");
        _unlockApp();
        return;
      }

      final bool didAuthenticate = await auth.authenticate(
        localizedReason: 'Scan fingerprint to access Secure Vault',
        options: const AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: false,
        ),
      );

      if (didAuthenticate) {
        _unlockApp();
      }
    } on PlatformException catch (e) {
      debugPrint("Auth Error: $e");
    }
  }

  void _unlockApp() {
    _isUnlocked = true;
    _startTimer();
    if (_accounts.isEmpty) {
      loadAccounts();
    } else {
      _generateCodes();
    }
    notifyListeners();
  }

  void lockApp() {
    _isUnlocked = false;
    _timer?.cancel();
    notifyListeners();
  }

  Future<void> clearLocalState() async {
    _isUnlocked = false;
    _accounts = [];
    _currentCodes = {};
    _progress = 0.0;
    _timer?.cancel();
    // Note: We usually don't delete from repository on logout to keep offline access,
    // but if you want to wipe data on logout, uncomment the line below:
    // await _repository.clearAllData();
    notifyListeners();
  }

  Future<void> loadAccounts() async {
    _accounts = await _repository.getAccounts();
    if (_isUnlocked && _accounts.isNotEmpty) {
      _generateCodes();
    }
    notifyListeners();
  }

  // --- CLOUD SYNC ---
  Future<bool> forceCloudSync() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return false;

    try {
      final jsonList = _accounts.map((e) => e.toJson()).toList();
      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'accounts': jsonList,
        'lastUpdated': FieldValue.serverTimestamp(),
      });
      return true;
    } catch (e) {
      debugPrint("Force Sync Failed: $e");
      return false;
    }
  }

  Future<void> _saveAndSync(List<Account> updatedList) async {
    _accounts = updatedList;
    await _repository.saveAccounts(updatedList);
    forceCloudSync();
    if (_isUnlocked) _generateCodes();
    notifyListeners();
  }

  Future<void> _downloadFromCloud() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      final doc = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (doc.exists && doc.data() != null) {
        final List<dynamic> cloudData = doc.data()!['accounts'] ?? [];
        final cloudAccounts =
            cloudData.map((e) => Account.fromJson(e)).toList();

        bool changed = false;
        final currentIds = _accounts.map((e) => e.id).toSet();

        for (var acc in cloudAccounts) {
          if (!currentIds.contains(acc.id)) {
            _accounts.add(acc);
            changed = true;
          }
        }

        if (changed) {
          await _repository.saveAccounts(_accounts);
          if (_isUnlocked) _generateCodes();
          notifyListeners();
        }
      }
    } catch (e) {
      debugPrint("Cloud Fetch Error: $e");
    }
  }

  // --- CRUD OPERATIONS ---
  Future<void> addAccount(String issuer, String name, String secret) async {
    if (secret.isEmpty) return;

    final isDuplicate = _accounts.any((acc) => acc.secretKey == secret);
    if (isDuplicate) {
      debugPrint("Duplicate Account Blocked");
      return;
    }

    final newAccount = Account(
      issuer: issuer,
      accountName: name,
      secretKey: secret,
    );

    final currentList = List<Account>.from(_accounts);
    currentList.add(newAccount);
    await _saveAndSync(currentList);
  }

  Future<void> renameAccount(
    String id,
    String newIssuer,
    String newName,
  ) async {
    final index = _accounts.indexWhere((acc) => acc.id == id);
    if (index == -1) return;

    final oldAccount = _accounts[index];
    final updatedAccount = Account(
      id: oldAccount.id,
      issuer: newIssuer,
      accountName: newName,
      secretKey: oldAccount.secretKey,
      algorithm: oldAccount.algorithm,
      digits: oldAccount.digits,
      period: oldAccount.period,
    );

    final currentList = List<Account>.from(_accounts);
    currentList[index] = updatedAccount;
    await _saveAndSync(currentList);
  }

  Future<void> deleteAccount(String id) async {
    final currentList = List<Account>.from(_accounts);
    currentList.removeWhere((acc) => acc.id == id);
    await _saveAndSync(currentList);
  }

  // --- IMPORT / EXPORT (UPDATED) ---

  // 1. Export: Creates a file and shares it
  Future<void> exportAccounts(String password) async {
    if (_accounts.isEmpty) return;
    try {
      // Encrypt Data
      final List<Map<String, dynamic>> jsonList =
          _accounts.map((e) => e.toJson()).toList();
      final String jsonString = jsonEncode(jsonList);
      final String encryptedString = BackupCrypto.encryptData(
        jsonString,
        password,
      );

      // Create a temporary file
      final directory = await getTemporaryDirectory();
      final String dateStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
      final String fileName = "GAHA_Backup_$dateStr.gaha";
      final File file = File('${directory.path}/$fileName');

      // Write encrypted data to file
      await file.writeAsString(encryptedString);

      // Share the file
      await Share.shareXFiles(
        [XFile(file.path)],
        subject: 'GAHA Authenticator Backup',
        text: 'Keep this file safe. Password required to restore.',
      );
    } catch (e) {
      debugPrint("Export Error: $e");
      rethrow;
    }
  }

  // 2. Import: Opens File Picker -> Reads File -> Decrypts
  Future<bool> pickAndRestoreBackup(String password) async {
    try {
      // Open File Picker
      FilePickerResult? result = await FilePicker.platform.pickFiles();

      if (result != null && result.files.single.path != null) {
        File file = File(result.files.single.path!);
        String encryptedContent = await file.readAsString();

        // Pass to internal logic
        return await _importInternal(encryptedContent, password);
      } else {
        // User canceled picker
        return false;
      }
    } catch (e) {
      debugPrint("File Pick/Read Error: $e");
      return false;
    }
  }

  // Internal helper to process the decrypted string
  Future<bool> _importInternal(String encryptedData, String password) async {
    try {
      final String jsonString = BackupCrypto.decryptData(
        encryptedData,
        password,
      );
      final List<dynamic> rawList = jsonDecode(jsonString);
      final List<Account> importedAccounts =
          rawList.map((e) => Account.fromJson(e)).toList();

      final currentList = List<Account>.from(_accounts);
      bool dataChanged = false;

      for (var newAcc in importedAccounts) {
        // Avoid duplicates by checking ID or Secret
        final exists =
            currentList.any((local) => local.secretKey == newAcc.secretKey);
        if (!exists) {
          currentList.add(newAcc);
          dataChanged = true;
        }
      }

      if (dataChanged) {
        await _saveAndSync(currentList);
      }
      return true;
    } catch (e) {
      debugPrint("Import Logic Error: $e");
      rethrow; // Pass error up so UI can show "Wrong Password"
    }
  }

  // --- PROPRIETARY OTP GENERATION ENGINE ---

  void _startTimer() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!_isUnlocked) {
        timer.cancel();
        return;
      }

      final now = DateTime.now();
      final seconds = now.second;
      _progress = (seconds % 30) / 30.0;

      // Update codes every second
      _generateCodes();
      notifyListeners();
    });
  }

  void _generateCodes() {
    final Map<String, String> newCodes = {};

    for (var account in _accounts) {
      // Use Custom 5-Char Alphanumeric Logic
      newCodes[account.id] = _generateProprietaryCode(account.secretKey);
    }
    _currentCodes = newCodes;
  }

  // --- CUSTOM CRYPTO LOGIC ---
  // Generates a 5-char code (e.g., "K9X2B") for higher entropy & security
  String _generateProprietaryCode(String secretKey) {
    try {
      // 1. Get current 30-second time step
      int timeStep = DateTime.now().millisecondsSinceEpoch ~/ 30000;

      // 2. Clean and Decode Secret (Base32)
      String cleanSecret = secretKey.replaceAll(' ', '').toUpperCase();
      // Add padding if missing
      while (cleanSecret.length % 8 != 0) {
        cleanSecret += '=';
      }
      Uint8List keyBytes = base32.decode(cleanSecret);

      // 3. Pack time into 8 bytes (Big Endian)
      var timeBytes = ByteData(8);
      timeBytes.setUint64(0, timeStep);

      // 4. HMAC-SHA1 Sign
      var hmac = Hmac(sha1, keyBytes);
      var digest = hmac.convert(timeBytes.buffer.asUint8List());

      // 5. Truncate (Standard RFC 4226)
      int offset = digest.bytes[digest.bytes.length - 1] & 0xf;
      int binary = ((digest.bytes[offset] & 0x7f) << 24) |
          ((digest.bytes[offset + 1] & 0xff) << 16) |
          ((digest.bytes[offset + 2] & 0xff) << 8) |
          (digest.bytes[offset + 3] & 0xff);

      // 6. Map to Custom Alphabet (34 chars, No I/O to avoid confusion)
      const String alphabet = "0123456789ABCDEFGHJKLMNPQRSTUVWXYZ";

      String code = "";
      for (int i = 0; i < 5; i++) {
        code += alphabet[binary % alphabet.length];
        binary ~/= alphabet.length;
      }

      return code; // Returns 5-char Alphanumeric
    } catch (e) {
      // debugPrint("Crypto Error: $e");
      return "ERROR"; // Graceful fail
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
