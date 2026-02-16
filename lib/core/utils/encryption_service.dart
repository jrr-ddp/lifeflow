import 'package:encrypt/encrypt.dart' as encrypt;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class EncryptionService {
  EncryptionService._();
  static final EncryptionService instance = EncryptionService._();

  final _storage = const FlutterSecureStorage();
  encrypt.Encrypter? _encrypter;
  encrypt.IV? _iv;

  Future<void> initialize() async {
    // Get or create encryption key
    String? keyString = await _storage.read(key: 'encryption_key');
    if (keyString == null) {
      final key = encrypt.Key.fromSecureRandom(32);
      keyString = key.base64;
      await _storage.write(key: 'encryption_key', value: keyString);
    }

    final key = encrypt.Key.fromBase64(keyString);
    _iv = encrypt.IV.fromLength(16);
    _encrypter = encrypt.Encrypter(encrypt.AES(key));
  }

  String encryptText(String text) {
    if (_encrypter == null) throw StateError('Not initialized');
    return _encrypter!.encrypt(text, iv: _iv!).base64;
  }

  String decryptText(String encrypted) {
    if (_encrypter == null) throw StateError('Not initialized');
    return _encrypter!.decrypt64(encrypted, iv: _iv!);
  }
}
