import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:cryptography/cryptography.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../models/habit.dart';

class BackupDecodeResult {
  const BackupDecodeResult({
    this.payload,
    this.needsPassword = false,
    this.errorMessage,
  });

  final BackupPayload? payload;
  final bool needsPassword;
  final String? errorMessage;
}

class TransferService {
  static const String formatTag = 'atomits_backup';
  static const int formatVersion = 1;
  static const int _pbkdf2Iterations = 60000;

  static final _cipher = AesGcm.with256bits();
  static final _kdf = Pbkdf2(
    macAlgorithm: Hmac.sha256(),
    iterations: _pbkdf2Iterations,
    bits: 256,
  );

  List<int> _randomBytes(int count) {
    final rng = Random.secure();
    return List<int>.generate(count, (_) => rng.nextInt(256));
  }

  /// Encodes a BackupPayload into an `.ahb` JSON envelope, optionally AES-256-GCM encrypted.
  Future<String> encodeEnvelope(
    BackupPayload payload, {
    String? password,
  }) async {
    final trimmedPassword = password?.trim() ?? '';
    final plainJson = jsonEncode(payload.toJson());

    if (trimmedPassword.isEmpty) {
      return jsonEncode({
        'format': formatTag,
        'version': formatVersion,
        'exported_at': payload.exportedAt.toIso8601String(),
        'encrypted': false,
        'payload': payload.toJson(),
      });
    }

    final salt = _randomBytes(16);
    final nonce = _randomBytes(12);
    final secretKey = await _kdf.deriveKeyFromPassword(
      password: trimmedPassword,
      nonce: salt,
    );
    final secretBox = await _cipher.encrypt(
      utf8.encode(plainJson),
      secretKey: secretKey,
      nonce: nonce,
    );

    return jsonEncode({
      'format': formatTag,
      'version': formatVersion,
      'exported_at': payload.exportedAt.toIso8601String(),
      'encrypted': true,
      'kdf': 'pbkdf2-sha256',
      'iterations': _pbkdf2Iterations,
      'salt': base64Encode(salt),
      'nonce': base64Encode(secretBox.nonce),
      'ciphertext': base64Encode(secretBox.cipherText),
      'mac': base64Encode(secretBox.mac.bytes),
    });
  }

  /// Inspects and decodes an `.ahb` / `.json` envelope.
  /// Returns `needsPassword: true` if encrypted and no password was provided yet.
  Future<BackupDecodeResult> decodeEnvelope(
    String rawText, {
    String? password,
  }) async {
    Map<String, dynamic> envelope;
    try {
      envelope = jsonDecode(rawText) as Map<String, dynamic>;
    } catch (_) {
      return const BackupDecodeResult(
        errorMessage: 'This file is not a valid Atomits backup.',
      );
    }

    if (envelope['format'] != formatTag) {
      // Allow direct payload import fallback if it clearly contains habits list.
      if (envelope['habits'] is List) {
        return BackupDecodeResult(payload: BackupPayload.fromJson(envelope));
      }
      return const BackupDecodeResult(
        errorMessage: 'Unrecognized backup format.',
      );
    }

    final isEncrypted = envelope['encrypted'] == true;
    if (!isEncrypted) {
      final rawPayload = envelope['payload'];
      if (rawPayload is! Map<String, dynamic>) {
        return const BackupDecodeResult(
          errorMessage: 'Backup data appears corrupted.',
        );
      }
      return BackupDecodeResult(payload: BackupPayload.fromJson(rawPayload));
    }

    final trimmedPassword = password?.trim() ?? '';
    if (trimmedPassword.isEmpty) {
      return const BackupDecodeResult(needsPassword: true);
    }

    try {
      final iterations =
          (envelope['iterations'] as num?)?.toInt() ?? _pbkdf2Iterations;
      final salt = base64Decode(envelope['salt'] as String);
      final nonce = base64Decode(envelope['nonce'] as String);
      final cipherText = base64Decode(envelope['ciphertext'] as String);
      final macBytes = base64Decode(envelope['mac'] as String);

      final kdf = Pbkdf2(
        macAlgorithm: Hmac.sha256(),
        iterations: iterations,
        bits: 256,
      );
      final secretKey = await kdf.deriveKeyFromPassword(
        password: trimmedPassword,
        nonce: salt,
      );
      final clearBytes = await _cipher.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: Mac(macBytes)),
        secretKey: secretKey,
      );
      final payloadJson =
          jsonDecode(utf8.decode(clearBytes)) as Map<String, dynamic>;
      return BackupDecodeResult(payload: BackupPayload.fromJson(payloadJson));
    } on SecretBoxAuthenticationError {
      return const BackupDecodeResult(
        needsPassword: true,
        errorMessage: 'Incorrect password. Please try again.',
      );
    } catch (_) {
      return const BackupDecodeResult(
        errorMessage: 'Could not decrypt this backup file.',
      );
    }
  }

  /// Writes the envelope to a temporary `.ahb` file and opens Android's Share Sheet
  /// (works with Quick Share, WhatsApp, Email, Files, Drive, etc.).
  Future<void> shareEnvelopeFile({
    required String envelopeJson,
    required String filePrefix,
  }) async {
    final dir = await getTemporaryDirectory();
    final stamp = DateTime.now()
        .toIso8601String()
        .replaceAll(':', '-')
        .split('.')
        .first;
    final safePrefix = filePrefix.replaceAll(RegExp(r'[^a-zA-Z0-9_-]'), '_');
    final filePath = p.join(dir.path, '${safePrefix}_$stamp.ahb');
    final file = File(filePath);
    await file.writeAsString(envelopeJson, flush: true);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/octet-stream')],
        subject: 'Atomits Backup',
        text: 'Atomits habit scorecard backup (.ahb)',
      ),
    );
  }

  /// Opens the system file picker and reads the selected backup file as UTF-8 text.
  Future<String?> pickBackupFileContents() async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Select Atomits backup (.ahb or .json)',
      type: FileType.any,
    );
    if (picked == null) return null;
    final bytes = await picked.readAsBytes();
    return utf8.decode(bytes);
  }
}
