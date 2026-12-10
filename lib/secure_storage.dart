import 'dart:convert';
import 'dart:html' as html;

class SecureStorage {
  static const String _prefix = 'dl_secure_';
  static String _encode(String v) {
    try {
      return base64Encode(utf8.encode(v));
    } catch (_) {
      return v;
    }
  }

  static String _decode(String v) {
    try {
      return utf8.decode(base64Decode(v));
    } catch (_) {
      return v;
    }
  }

  static void _writeSync(String key, String value) {
    html.window.localStorage['$_prefix$key'] = _encode(value);
  }

  static String? _readSync(String key) {
    final v = html.window.localStorage['$_prefix$key'];
    if (v == null) return null;
    return _decode(v);
  }

  static Map<String, String> _toStrMap(dynamic e) {
    final m = <String, String>{};
    if (e is Map) {
      e.forEach((k, v) {
        m[k.toString()] = v?.toString() ?? '';
      });
    }
    return m;
  }

  static void saveCards(List<Map<String, String>> cards) {
    _writeSync('cards', jsonEncode(cards));
  }

  static List<Map<String, String>> loadCards() {
    final v = _readSync('cards');
    if (v == null || v.isEmpty) return <Map<String, String>>[];
    try {
      final List list = jsonDecode(v);
      return list.map((e) => _toStrMap(e)).toList();
    } catch (_) {
      return <Map<String, String>>[];
    }
  }

  static void saveAccounts(List<Map<String, String>> accounts) {
    _writeSync('accounts', jsonEncode(accounts));
  }

  static List<Map<String, String>> loadAccounts() {
    final v = _readSync('accounts');
    if (v == null || v.isEmpty) return <Map<String, String>>[];
    try {
      final List list = jsonDecode(v);
      return list.map((e) => _toStrMap(e)).toList();
    } catch (_) {
      return <Map<String, String>>[];
    }
  }

  static void saveUsedTrials(Set<String> trials) {
    _writeSync('usedTrials', jsonEncode(trials.toList()));
  }

  static Set<String> loadUsedTrials() {
    final v = _readSync('usedTrials');
    if (v == null || v.isEmpty) return <String>{};
    try {
      final List list = jsonDecode(v);
      return list.map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  static void saveSubscriptions(List<Map<String, dynamic>> subs) {
    _writeSync('subscriptions', jsonEncode(subs));
  }

  static List<Map<String, dynamic>> loadSubscriptions() {
    final v = _readSync('subscriptions');
    if (v == null || v.isEmpty) return [];
    try {
      final List list = jsonDecode(v);
      return list.map((e) => Map<String, dynamic>.from(e as Map)).toList();
    } catch (_) {
      return [];
    }
  }

  static Future<void> write(String key, String value) async {
    _writeSync(key, value);
  }

  static Future<String?> read(String key) async {
    return _readSync(key);
  }

  static Future<void> delete(String key) async {
    html.window.localStorage.remove('$_prefix$key');
  }

  static Future<void> clearAll() async {
    final keys = html.window.localStorage.keys
        .where((k) => k.startsWith(_prefix))
        .toList();
    for (final k in keys) {
      html.window.localStorage.remove(k);
    }
  }
}
