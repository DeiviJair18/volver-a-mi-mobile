import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

import '../models/unsent_letter.dart';

abstract class SecureKeyValueStore {
  Future<String?> read(String key);
  Future<void> write(String key, String value);
  Future<void> delete(String key);
}

class FlutterSecureKeyValueStore implements SecureKeyValueStore {
  FlutterSecureKeyValueStore([FlutterSecureStorage? storage])
    : _storage = storage ?? const FlutterSecureStorage();

  final FlutterSecureStorage _storage;

  @override
  Future<String?> read(String key) async {
    try {
      return await _storage.read(key: key);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String key, String value) async {
    await _storage.write(key: key, value: value);
  }

  @override
  Future<void> delete(String key) async {
    try {
      await _storage.delete(key: key);
    } catch (_) {
      // Ignore cleanup errors on unsupported runtimes.
    }
  }
}

class MemorySecureKeyValueStore implements SecureKeyValueStore {
  final Map<String, String> _data = {};

  @override
  Future<String?> read(String key) async => _data[key];

  @override
  Future<void> write(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<void> delete(String key) async {
    _data.remove(key);
  }
}

/// Persists private "Carta que no se envía" drafts strictly on-device in
/// encrypted storage isolated per userId. Never transmits content over network
/// and never prints letter content to logs.
class UnsentLetterService {
  UnsentLetterService({SecureKeyValueStore? store})
    : _store = store ?? FlutterSecureKeyValueStore();

  final SecureKeyValueStore _store;
  final math.Random _random = math.Random();

  static const String _keyPrefix = 'volver_a_mi_unsent_letters_u_';

  String _storageKey(int? userId) => '$_keyPrefix${userId ?? 0}';

  Future<List<UnsentLetterModel>> loadLetters({required int? userId}) async {
    final raw = await _store.read(_storageKey(userId));
    if (raw == null || raw.trim().isEmpty) return const [];

    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final letters = decoded
          .whereType<Map<String, dynamic>>()
          .map(UnsentLetterModel.fromJson)
          .where((l) => l.id.isNotEmpty && l.content.trim().isNotEmpty)
          .toList();
      letters.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return letters;
    } catch (_) {
      return const [];
    }
  }

  Future<UnsentLetterModel> saveLetter({
    required int? userId,
    String? title,
    required String content,
  }) async {
    final cleanedContent = content.trim();
    final cleanedTitle = title?.trim();
    final now = DateTime.now();
    final suffix = _random.nextInt(999999).toString().padLeft(6, '0');

    final letter = UnsentLetterModel(
      id: '${now.microsecondsSinceEpoch}_$suffix',
      title: (cleanedTitle != null && cleanedTitle.isNotEmpty)
          ? cleanedTitle
          : null,
      content: cleanedContent,
      createdAt: now,
    );

    final current = List<UnsentLetterModel>.from(
      await loadLetters(userId: userId),
    );
    current.insert(0, letter);
    await _persist(userId: userId, letters: current);
    return letter;
  }

  Future<void> deleteLetter({
    required int? userId,
    required String letterId,
  }) async {
    final current = List<UnsentLetterModel>.from(
      await loadLetters(userId: userId),
    );
    current.removeWhere((l) => l.id == letterId);
    await _persist(userId: userId, letters: current);
  }

  Future<void> clearUserLetters({required int? userId}) async {
    await _store.delete(_storageKey(userId));
  }

  Future<void> _persist({
    required int? userId,
    required List<UnsentLetterModel> letters,
  }) async {
    final encoded = jsonEncode(letters.map((l) => l.toJson()).toList());
    await _store.write(_storageKey(userId), encoded);
  }
}
