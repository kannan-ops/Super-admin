import 'dart:core';

class CacheManager {
  static final Map<String, dynamic> _cache = {};
  static final Map<String, DateTime> _expiry = {};

  /// Stores a value in the cache with a specified expiration time (default 5 minutes).
  static void set(String key, dynamic value, {Duration duration = const Duration(minutes: 5)}) {
    _cache[key] = value;
    _expiry[key] = DateTime.now().add(duration);
  }

  /// Retrieves a value from the cache if it hasn't expired.
  static dynamic get(String key) {
    if (!_cache.containsKey(key)) return null;
    final expiry = _expiry[key];
    if (expiry != null && DateTime.now().isAfter(expiry)) {
      _cache.remove(key);
      _expiry.remove(key);
      return null;
    }
    return _cache[key];
  }

  /// Helper to compare dynamic list/map data to see if it changed.
  static bool hasDataChanged(dynamic oldData, dynamic newData) {
    if (oldData == null || newData == null) return true;
    
    try {
      // Fast deep comparison using string representations
      return oldData.toString() != newData.toString();
    } catch (_) {
      return true;
    }
  }

  /// Clears all cached items.
  static void clear() {
    _cache.clear();
    _expiry.clear();
  }
}
