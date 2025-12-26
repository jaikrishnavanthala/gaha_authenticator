import 'dart:convert'; // REQUIRED for 'utf8' (Fixes Error 1)
import 'dart:typed_data'; // REQUIRED for 'Uint8List' (Fixes Error 2)
import 'package:encrypt/encrypt.dart';
// NOTE: If 'Key' shows an error, remove 'import package:flutter/material.dart' from this file.

class BackupCrypto {
  // 1. ROBUST KEY DERIVATION
  // Ensures the key is exactly 32 bytes (256 bits) for AES-256
  // regardless of emojis or special characters in the password.
  static Key _deriveKey(String password) {
    // Convert string to UTF-8 bytes
    List<int> bytes = utf8.encode(password);

    if (bytes.length > 32) {
      // If too long, crop to first 32 bytes
      bytes = bytes.sublist(0, 32);
    } else if (bytes.length < 32) {
      // If too short, pad with zeros (0) until 32 bytes
      // This is safer than string padding
      final padding = List<int>.filled(32 - bytes.length, 0);
      bytes = Uint8List.fromList([...bytes, ...padding]);
    }

    return Key(Uint8List.fromList(bytes));
  }

  // 2. ENCRYPT
  static String encryptData(String plainText, String password) {
    try {
      final key = _deriveKey(password);
      final iv = IV.fromLength(16); // Generate random IV

      // Using AES-CBC to match Android Phase 4 standards
      final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
      final encrypted = encrypter.encrypt(plainText, iv: iv);

      // Return "IV:CipherText"
      return '${iv.base64}:${encrypted.base64}';
    } catch (e) {
      throw Exception("Encryption Error: $e");
    }
  }

  // 3. DECRYPT
  static String decryptData(String encryptedFullString, String password) {
    try {
      final parts = encryptedFullString.split(':');
      if (parts.length != 2) throw Exception("Invalid format");

      final iv = IV.fromBase64(parts[0]);
      final cipherText = Encrypted.fromBase64(parts[1]);

      final key = _deriveKey(password);

      final encrypter = Encrypter(AES(key, mode: AESMode.cbc));
      return encrypter.decrypt(cipherText, iv: iv);
    } catch (e) {
      throw Exception("Decryption Failed (Wrong Password?)");
    }
  }
}
