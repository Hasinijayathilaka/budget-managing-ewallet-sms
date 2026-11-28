import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionHelper {
  static final _storage = FlutterSecureStorage();
  static const _keyStorageKey = 'encryption_key';

  // Generate or retrieve a persistent AES key
  static Future<encrypt.Key> _getKey() async {
    String? storedKey = await _storage.read(key: _keyStorageKey);
    if (storedKey == null) {
      final key = encrypt.Key.fromSecureRandom(32); // 256-bit key
      await _storage.write(key: _keyStorageKey, value: key.base64);
      return key;
    }
    return encrypt.Key.fromBase64(storedKey);
  }

  static Future<String> encryptCardNumber(String cardNumber) async {
    final key = await _getKey();
    final iv = encrypt.IV.fromSecureRandom(16); // Random IV
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    final encrypted = encrypter.encrypt(cardNumber, iv: iv);
    return '${iv.base64}:${encrypted.base64}'; // Concatenate IV and encrypted text
  }

  static Future<String> decryptCardNumber(String encryptedData) async {
    final key = await _getKey();
    final parts = encryptedData.split(':');
    if (parts.length != 2) return 'Invalid Data';
    final iv = encrypt.IV.fromBase64(parts[0]);
    final encrypted = encrypt.Encrypted.fromBase64(parts[1]);
    final encrypter = encrypt.Encrypter(encrypt.AES(key));
    return encrypter.decrypt(encrypted, iv: iv);
  }
}
