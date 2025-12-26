import 'package:uuid/uuid.dart';

class Account {
  final String id;
  final String issuer;
  final String accountName;
  final String secretKey;
  final String algorithm;
  final int digits;
  final int period;

  Account({
    String? id,
    required this.issuer,
    required this.accountName,
    required String secretKey,
    this.algorithm = "SHA1",
    this.digits = 6,
    this.period = 30,
  })  :
        // 1. SANITIZATION: Clean the key immediately (Remove spaces, UpperCase)
        // This ensures the TOTP generator never crashes due to bad formatting.
        secretKey = secretKey.replaceAll(' ', '').toUpperCase(),

        // 2. ID GENERATION: If no ID is passed (new account), generate a unique one.
        id = id ?? const Uuid().v4();

  // --- COPY WITH (NEW) ---
  // Helper to easily edit specific fields of an Account
  Account copyWith({
    String? id,
    String? issuer,
    String? accountName,
    String? secretKey,
    String? algorithm,
    int? digits,
    int? period,
  }) {
    return Account(
      id: id ?? this.id,
      issuer: issuer ?? this.issuer,
      accountName: accountName ?? this.accountName,
      secretKey: secretKey ?? this.secretKey,
      algorithm: algorithm ?? this.algorithm,
      digits: digits ?? this.digits,
      period: period ?? this.period,
    );
  }

  // --- SERIALIZATION (JSON) ---

  // Convert to Map (for storage/database)
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'issuer': issuer,
      'accountName': accountName,
      'secretKey': secretKey,
      'algorithm': algorithm,
      'digits': digits,
      'period': period,
    };
  }

  // Create from Map (for loading from storage/database)
  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'] as String?, // Nullable check handles legacy data
      issuer: json['issuer'] as String? ?? "Unknown",
      accountName: json['accountName'] as String? ?? "Account",
      secretKey: json['secretKey'] as String? ?? "",
      algorithm: json['algorithm'] as String? ?? "SHA1",
      digits: json['digits'] as int? ?? 6,
      period: json['period'] as int? ?? 30,
    );
  }

  @override
  String toString() {
    return 'Account(name: $accountName, issuer: $issuer, id: $id)';
  }
}
