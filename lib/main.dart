import 'package:flutter/material.dart';
import 'auth.dart';
import 'glass.dart';
import 'music.dart';
import 'streak.dart';

void main() => runApp(const PorterApp());

class PorterApp extends StatelessWidget {
  const PorterApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Porter',
      theme: ThemeData(
        useMaterial3: true,
        brightness: Brightness.dark,
        scaffoldBackgroundColor: const Color(0xFF0B0B14),
        colorScheme: const ColorScheme.dark(primary: Color(0xFFFFB347)),
      ),
      home: const Gate(),
    );
  }
}

class _Backdrop extends StatelessWidget {
  final Widget child;
  const _Backdrop({required this.child});

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned(top: -120, left: -80, child: _blob(const Color(0xFF7C4DFF), 260)),
        Positioned(bottom: -100, right: -60, child: _blob(const Color(0xFF00E5FF), 240)),
        Positioned(top: 300, right: -40, child: _blob(const Color(0xFFFF6B00), 180)),
        child,
      ],
    );
  }

  Widget _blob(Color c, double s) => Container(
        width: s,
        height: s,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: RadialGradient(colors: [c.withOpacity(0.55), c.withOpacity(0)]),
        ),
      );
}

class Gate extends StatefulWidget {
  const Gate({super.key});

  @override
  State<Gate> createState() => _GateState();
}

class _GateState extends State<Gate> {
  String? _user;
  bool _ready = false;

  @override
  void initState() {
    super.initState();
    Auth.currentSession().then((u) {
      if (mounted) {
        setState(() {
          _user = u;
          _ready = true;
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!_ready) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (_user == null) {
      return LoginPage(onDone: (u) => setState(() => _user = u));
    }
    return MainShell(
      user: _user!,
      onLogout: () async {
        await Auth.logout();
        if (mounted) setState(() => _user = null);
      },
    );
  }
}

class LoginPage extends StatefulWidget {
  final void Function(String user) onDone;
  const LoginPage({super.key, required this.onDone});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _u = TextEditingController();
  final _p = TextEditingController();
  final _n = TextEditingController();
  bool _register = false;
  bool _busy = false;
  String? _err;

  @override
  void dispose() {
    _u.dispose();
    _p.dispose();
    _n.dispose();
    super.dispose();
  }

  Future<void> _finish(String user) async {
    await StreakStore.checkIn(user);
    if (mounted) widget.onDone(user);
  }

  Future<void> _submit() async {
    setState(() {
      _busy = true;
      _err = null;
    });
    final u = _u.text.trim().toLowerCase();
    String? err;
    if (_register) {
      err = await Auth.register(u, _p.text, _n.text.trim());
      if (err == null) err = await Auth.login(u, _p.text);
    } else {
      err = await Auth.login(u, _p.text);
    }
    if (!mounted) return;
    if (err != null) {
      setState(() {
        _busy = false;
        _err = err;
      });
    } else {
      await _finish(u);
    }
  }

  Future<void> _guest() async {
    setState(() => _busy = true);
    final id = await Auth.guest();
    await _finish(id);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _Backdrop(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(22),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 420),
                child: Glass(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.local_fire_department, size: 56, color: Color(0xFFFFB347)),
                      const SizedBox(height: 8),
                      const Text('PORTER',
                          style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, letterSpacing: 6)),
                      const SizedBox(height: 22),
                      if (_register) ...[
                        _field(_n, 'Nama tampilan', Icons.badge_outlined),
                        const SizedBox(height: 10),
                      ],
                      _field(_u, 'Username', Icons.person_outline),
                      const SizedBox(height: 10),
                      _field(_p, 'Password', Icons.lock_outline, obscure: true),
                      if (_err != null) ...[
                        const SizedBox(height: 10),
                        Text(_err!, style: const TextStyle(color: Color(0xFFFF6B6B))),
                      ],
                      const SizedBox(height: 16),
                      _pill(_register ? 'DAFTAR' : 'MASUK', _busy ? null : _submit),
                      const SizedBox(height: 10),
                      _pill('LOGIN SEBAGAI GUEST', _busy ? null : _guest, outlined: true),
                      TextButton(
                        onPressed: _busy
                            ? null
                            : () => setState(() {
                                  _register = !_register;
                                  _err = null;
                                }),
                        child: Text(_register ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
                      ),
                      const Text(
                        'Login Google belum tersedia di versi ini.',
                        style: TextStyle(color: Colors.white38, fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _field(TextEditingController c, String hint, IconData icon, {bool obscure = false}) {
    return TextField(
      controller: c,
      obscureText: obscure,
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon),
        filled: true,
        fillColor: Colors.white.withOpacity(0.08),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _pill(String label, VoidCallback? onTap, {bool outlined = false}) {
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: outlined
          ? OutlinedButton(
              onPressed: onTap,
              style: OutlinedButton.styleFrom(shape: const StadiumBorder()),
              child: Text(label),
            )
          : ElevatedButton(
              onPressed: onTap,
              style: ElevatedButton.styleFrom(
                shape: const StadiumBorder(),
                backgroundColor: const Color(0xFFFFB347),
                foregroundColor: Colors.black,
              ),
              child: _busy
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.black))
                  : Text(label, style: const TextStyle(fontWeight: FontWeight.w900)),
            ),
    );
  }
}

class MainShell extends StatefulWidget {
  final String user;
  final Future<void> Function() onLogout;
  const MainShell({super.key, required this.user, required this.onLogout});

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _Backdrop(
        child: SafeArea(
          bottom: false,
          child: IndexedStack(
            index: _tab,
            children: [
              HomePage(user: widget.user, onLogout: widget.onLogout),
              const MusicPage(),
            ],
          ),
        ),
      ),
      bottomNavigationBar: NavigationBar(
        backgroundColor: Colors.white.withOpacity(0.06),
        selectedIndex: _tab,
        onDestinationSelected: (i) => setState(() => _tab = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.local_fire_department), label: 'Streak'),
          NavigationDestination(icon: Icon(Icons.music_note), label: 'Musik'),
        ],
      ),
    );
  }
}

class HomePage extends StatefulWidget {
  final String user;
  final Future<void> Function() onLogout;
  const HomePage({super.key, required this.user, required this.onLogout});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  StreakStats? _s;
  String _name = '';

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final s = await StreakStore.load(widget.user);
    final n = await Auth.displayName(widget.user);
    if (mounted) {
      setState(() {
        _s = s;
        _name = n;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _s;
    final streak = s?.streak ?? 0;
    final tier = tierFor(streak == 0 ? 1 : streak);
    final nextIdx = tiers.indexWhere((t) => t.from > streak);
    final next = nextIdx == -1 ? null : tiers[nextIdx];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 130),
      children: [
        Row(
          children: [
            Expanded(
              child: Text('Halo, $_name',
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
            ),
            IconButton(onPressed: widget.onLogout, icon: const Icon(Icons.logout)),
          ],
        ),
        const SizedBox(height: 10),
        Glass(
          padding: const EdgeInsets.symmetric(vertical: 30),
          child: Column(
            children: [
              _Flame(tier: tier),
              const SizedBox(height: 14),
              Text('$streak HARI',
                  style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w900)),
              Text('Streak ${tier.name}', style: const TextStyle(color: Colors.white70)),
              const SizedBox(height: 10),
              Text(
                next == null
                    ? 'Tier tertinggi sudah tercapai'
                    : 'Berikutnya: ${next.name} di hari ${next.from}',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Row(
          children: [
            Expanded(child: _stat('Login total', '${s?.totalLogins ?? 0}', Icons.login)),
            const SizedBox(width: 12),
            Expanded(
                child: _stat('Streak terpanjang', '${s?.longest ?? 0}', Icons.emoji_events_outlined)),
          ],
        ),
        const SizedBox(height: 12),
        Glass(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Tier streak', style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
              const SizedBox(height: 10),
              for (final t in tiers)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Row(
                    children: [
                      Container(
                        width: 14,
                        height: 14,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(colors: t.colors),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(child: Text(t.name)),
                      Text('hari ${t.from}+', style: const TextStyle(color: Colors.white54)),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String label, String value, IconData icon) {
    return Glass(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: Colors.white70),
          const SizedBox(height: 8),
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
          Text(label, style: const TextStyle(color: Colors.white54, fontSize: 12)),
        ],
      ),
    );
  }
}

class _Flame extends StatelessWidget {
  final Tier tier;
  const _Flame({required this.tier});

  @override
  Widget build(BuildContext context) {
    final idx = tiers.indexOf(tier);
    final size = 90.0 + idx * 8.0;
    final glow = tier.glow * 14;
    return Container(
      width: size + 40,
      height: size + 40,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        boxShadow: [
          BoxShadow(
            color: tier.colors.last.withOpacity(0.55),
            blurRadius: glow,
            spreadRadius: glow / 4,
          ),
        ],
      ),
      child: ShaderMask(
        shaderCallback: (r) => LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: tier.colors,
        ).createShader(r),
        child: Icon(Icons.local_fire_department, size: size, color: Colors.white),
      ),
    );
  }
}
