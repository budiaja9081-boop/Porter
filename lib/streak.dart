import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Tier {
  final int from;
  final String name;
  final List<Color> colors;
  final double glow;
  const Tier(this.from, this.name, this.colors, this.glow);
}

const tiers = <Tier>[
  Tier(1, 'Ember', [Color(0xFFFFB347), Color(0xFFFF6B00)], 1.0),
  Tier(10, 'Azure', [Color(0xFF81D4FA), Color(0xFF1565C0)], 1.3),
  Tier(30, 'Violet', [Color(0xFFB388FF), Color(0xFF6A1B9A)], 1.6),
  Tier(100, 'Emerald', [Color(0xFF69F0AE), Color(0xFF00897B)], 2.0),
  Tier(350, 'Crimson', [Color(0xFFFF8A80), Color(0xFFD50000)], 2.4),
  Tier(500, 'Plasma', [Color(0xFFEA80FC), Color(0xFF00E5FF)], 2.8),
  Tier(700, 'Solar', [Color(0xFFFFFF8D), Color(0xFFFFAB00)], 3.2),
  Tier(1000, 'Celestial', [Color(0xFFFFFFFF), Color(0xFF7C4DFF), Color(0xFF00E5FF)], 4.0),
];

Tier tierFor(int days) {
  var t = tiers.first;
  for (final x in tiers) {
    if (days >= x.from) t = x;
  }
  return t;
}

String _today() {
  final n = DateTime.now();
  return '${n.year}-${n.month.toString().padLeft(2, '0')}-${n.day.toString().padLeft(2, '0')}';
}

int _dayDiff(String a, String b) {
  final da = DateTime.parse(a);
  final db = DateTime.parse(b);
  return DateTime(db.year, db.month, db.day)
      .difference(DateTime(da.year, da.month, da.day))
      .inDays;
}

class StreakStats {
  final int streak;
  final int longest;
  final int totalLogins;
  final String lastDay;
  const StreakStats(this.streak, this.longest, this.totalLogins, this.lastDay);
}

class StreakStore {
  static Future<StreakStats> load(String user) async {
    final p = await SharedPreferences.getInstance();
    return StreakStats(
      p.getInt('s_$user') ?? 0,
      p.getInt('best_$user') ?? 0,
      p.getInt('tot_$user') ?? 0,
      p.getString('last_$user') ?? '',
    );
  }

  /// Dipanggil setiap kali user berhasil login. Hanya dihitung sekali per hari.
  static Future<StreakStats> checkIn(String user) async {
    final p = await SharedPreferences.getInstance();
    final today = _today();
    final s = await load(user);
    if (s.lastDay == today) return s;

    var streak = 1;
    if (s.lastDay.isNotEmpty && _dayDiff(s.lastDay, today) == 1) {
      streak = s.streak + 1;
    }
    final best = streak > s.longest ? streak : s.longest;
    final total = s.totalLogins + 1;

    await p.setInt('s_$user', streak);
    await p.setInt('best_$user', best);
    await p.setInt('tot_$user', total);
    await p.setString('last_$user', today);
    return StreakStats(streak, best, total, today);
  }
}
