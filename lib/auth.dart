import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Auth {
  static const _users = 'porter_users';
  static const _session = 'porter_session';

  static Future<Map<String, dynamic>> _all() async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString(_users);
    return raw == null ? {} : Map<String, dynamic>.from(jsonDecode(raw));
  }

  static Future<void> _save(Map<String, dynamic> m) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_users, jsonEncode(m));
  }

  static String _hash(String salt, String pass) =>
      sha256.convert(utf8.encode('$salt:$pass')).toString();

  static String _salt() {
    final r = Random.secure();
    return List.generate(16, (_) => r.nextInt(256).toRadixString(16).padLeft(2, '0')).join();
  }

  /// Daftar akun username + password. Mengembalikan pesan error atau null.
  static Future<String?> register(String user, String pass, String name) async {
    if (!RegExp(r'^[a-z0-9_]{3,20}$').hasMatch(user)) {
      return 'Username 3-20 karakter (huruf kecil, angka, _)';
    }
    if (pass.length < 6) return 'Password minimal 6 karakter';
    final all = await _all();
    if (all.containsKey(user)) return 'Username sudah dipakai';
    final salt = _salt();
    all[user] = {'salt': salt, 'hash': _hash(salt, pass), 'name': name.isEmpty ? user : name};
    await _save(all);
    return null;
  }

  static Future<String?> login(String user, String pass) async {
    final all = await _all();
    final u = all[user];
    if (u is! Map) return 'Username atau password salah';
    if (_hash(u['salt'] as String, pass) != u['hash']) return 'Username atau password salah';
    await _setSession(user);
    return null;
  }

  /// Guest: satu ID tetap per perangkat, supaya streak tidak reset.
  static Future<String> guest() async {
    final p = await SharedPreferences.getInstance();
    var id = p.getString('guest_id');
    if (id == null) {
      id = 'guest_${_salt().substring(0, 8)}';
      await p.setString('guest_id', id);
    }
    final all = await _all();
    if (!all.containsKey(id)) {
      all[id] = {'salt': '', 'hash': '', 'name': 'Guest'};
      await _save(all);
    }
    await _setSession(id);
    return id;
  }

  static Future<String> displayName(String user) async {
    final u = (await _all())[user];
    return (u is Map ? u['name'] as String? : null) ?? user;
  }

  static Future<void> _setSession(String user) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_session, user);
  }

  static Future<String?> currentSession() async {
    final p = await SharedPreferences.getInstance();
    return p.getString(_session);
  }

  static Future<void> logout() async {
    final p = await SharedPreferences.getInstance();
    await p.remove(_session);
  }
}
