import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class CacheService {
  CacheService._();

  static const String _studentNamesKey = 'cached_student_names';
  static const String _cacheTimestampKey = 'student_names_cache_time';
  static const int _cacheExpiryHours = 24;

  // ─────────────────────────────────────
  // STUDENT NAMES CACHE
  // Stores Map<uid, {name, rollNumber}>
  // Expires after 24 hours
  // ─────────────────────────────────────

  static Future<void> saveStudentNames(
    Map<String, Map<String, String>> names,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_studentNamesKey, jsonEncode(names));
    await prefs.setInt(
      _cacheTimestampKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static Future<Map<String, Map<String, String>>?> getStudentNames() async {
    final prefs = await SharedPreferences.getInstance();

    final timestamp = prefs.getInt(_cacheTimestampKey);
    if (timestamp == null) return null;

    // Check expiry
    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final now = DateTime.now();
    if (now.difference(cacheTime).inHours >= _cacheExpiryHours) {
      // Cache expired — clear it
      await clearStudentNames();
      return null;
    }

    final raw = prefs.getString(_studentNamesKey);
    if (raw == null) return null;

    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return decoded.map(
        (key, value) => MapEntry(key, Map<String, String>.from(value as Map)),
      );
    } catch (_) {
      return null;
    }
  }

  static Future<void> clearStudentNames() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_studentNamesKey);
    await prefs.remove(_cacheTimestampKey);
  }

  static Future<bool> isStudentNamesCacheValid() async {
    final prefs = await SharedPreferences.getInstance();
    final timestamp = prefs.getInt(_cacheTimestampKey);
    if (timestamp == null) return false;

    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    return DateTime.now().difference(cacheTime).inHours < _cacheExpiryHours;
  }

  // ─────────────────────────────────────
  // SERVER TIME OFFSET CACHE
  // Stores offset between server and device
  // Used to avoid repeated server time fetches
  // ─────────────────────────────────────

  static const String _serverOffsetKey = 'server_time_offset_ms';
  static const String _serverOffsetTimestampKey = 'server_offset_cache_time';
  static const int _offsetExpiryMinutes = 60;

  static Future<void> saveServerTimeOffset(int offsetMs) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_serverOffsetKey, offsetMs);
    await prefs.setInt(
      _serverOffsetTimestampKey,
      DateTime.now().millisecondsSinceEpoch,
    );
  }

  static Future<int?> getServerTimeOffset() async {
    final prefs = await SharedPreferences.getInstance();

    final timestamp = prefs.getInt(_serverOffsetTimestampKey);
    if (timestamp == null) return null;

    final cacheTime = DateTime.fromMillisecondsSinceEpoch(timestamp);
    if (DateTime.now().difference(cacheTime).inMinutes >=
        _offsetExpiryMinutes) {
      return null; // expired
    }

    return prefs.getInt(_serverOffsetKey);
  }

  // ─────────────────────────────────────
  // CLEAR ALL CACHE
  // Called on logout
  // ─────────────────────────────────────

  static Future<void> clearAll() async {
    await clearStudentNames();
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_serverOffsetKey);
    await prefs.remove(_serverOffsetTimestampKey);
  }
}
