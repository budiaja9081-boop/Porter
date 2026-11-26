import 'dart:convert';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:just_audio/just_audio.dart';
import 'glass.dart';

class Track {
  final String title;
  final String artist;
  final String url;
  final bool local;
  const Track(this.title, this.artist, this.url, {this.local = false});
}

/// Musik bebas hak cipta dari Free Music Archive (API publik).
/// Endpoint FMA bisa berubah sewaktu-waktu. Kalau gagal, pesannya tampil di layar.
Future<List<Track>> fetchFreeTracks(String query) async {
  final uri = Uri.https('freemusicarchive.org', '/api/get/tracks.json', {
    'q': query,
    'limit': '20',
  });
  final r = await http.get(uri).timeout(const Duration(seconds: 15));
  if (r.statusCode != 200) throw Exception('FMA HTTP ${r.statusCode}');
  final j = jsonDecode(r.body) as Map<String, dynamic>;
  final list = (j['dataset'] as List?) ?? [];
  final out = <Track>[];
  for (final e in list) {
    final m = e as Map<String, dynamic>;
    final audio = (m['track_listen_url'] ?? m['track_file'] ?? '').toString();
    if (audio.isEmpty) continue;
    out.add(Track(
      (m['track_title'] ?? 'Tanpa judul').toString(),
      (m['artist_name'] ?? '-').toString(),
      audio,
    ));
  }
  return out;
}

class MusicPage extends StatefulWidget {
  const MusicPage({super.key});

  @override
  State<MusicPage> createState() => _MusicPageState();
}

class _MusicPageState extends State<MusicPage> {
  final _player = AudioPlayer();
  final _search = TextEditingController(text: 'ambient');
  final List<Track> _queue = [];
  int _index = -1;
  bool _busy = false;
  String? _msg;

  @override
  void initState() {
    super.initState();
    _player.playerStateStream.listen((s) {
      if (s.processingState == ProcessingState.completed) _next();
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _player.dispose();
    _search.dispose();
    super.dispose();
  }

  Future<void> _playAt(int i) async {
    if (i < 0 || i >= _queue.length) return;
    final t = _queue[i];
    setState(() {
      _index = i;
      _msg = null;
    });
    try {
      if (t.local) {
        await _player.setFilePath(t.url);
      } else {
        await _player.setUrl(t.url);
      }
      await _player.play();
    } catch (e) {
      if (mounted) setState(() => _msg = 'Gagal memutar: $e');
    }
  }

  void _next() {
    if (_index + 1 < _queue.length) _playAt(_index + 1);
  }

  void _prev() {
    if (_index > 0) _playAt(_index - 1);
  }

  Future<void> _addLocal() async {
    final res = await FilePicker.platform.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['mp3', 'm4a', 'aac', 'wav', 'ogg', 'flac'],
      allowMultiple: true,
    );
    if (res == null) return;
    setState(() {
      for (final f in res.files) {
        if (f.path == null) continue;
        _queue.add(Track(f.name, 'File lokal', f.path!, local: true));
      }
    });
  }

  Future<void> _searchFree() async {
    setState(() {
      _busy = true;
      _msg = null;
    });
    try {
      final list = await fetchFreeTracks(_search.text.trim());
      setState(() {
        _queue.addAll(list);
        _msg = list.isEmpty ? 'Tidak ada hasil' : '${list.length} track ditambahkan';
      });
    } catch (e) {
      setState(() => _msg = 'Gagal mencari: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final cur = (_index >= 0 && _index < _queue.length) ? _queue[_index] : null;
    final playing = _player.playing;

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 130),
      children: [
        const Text('Musik', style: TextStyle(fontSize: 22, fontWeight: FontWeight.w900)),
        const SizedBox(height: 12),
        Glass(
          child: Column(
            children: [
              Icon(Icons.music_note_rounded, size: 80, color: Colors.white.withOpacity(0.9)),
              const SizedBox(height: 12),
              Text(cur?.title ?? 'Belum ada lagu diputar',
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
              Text(cur?.artist ?? '', style: const TextStyle(color: Colors.white54)),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(onPressed: _prev, icon: const Icon(Icons.skip_previous, size: 36)),
                  IconButton(
                    onPressed: cur == null
                        ? null
                        : () => playing ? _player.pause() : _player.play(),
                    icon: Icon(playing ? Icons.pause_circle : Icons.play_circle, size: 56),
                  ),
                  IconButton(onPressed: _next, icon: const Icon(Icons.skip_next, size: 36)),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _addLocal,
          icon: const Icon(Icons.folder_open),
          label: const Text('Tambah file lokal'),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: _search,
          decoration: InputDecoration(
            hintText: 'Cari musik bebas (Free Music Archive)',
            prefixIcon: const Icon(Icons.search),
            filled: true,
            fillColor: Colors.white.withOpacity(0.08),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(16),
              borderSide: BorderSide.none,
            ),
          ),
          onSubmitted: (_) => _searchFree(),
        ),
        const SizedBox(height: 8),
        ElevatedButton(
          onPressed: _busy ? null : _searchFree,
          style: ElevatedButton.styleFrom(
            shape: const StadiumBorder(),
            backgroundColor: const Color(0xFFFFB347),
            foregroundColor: Colors.black,
          ),
          child: Text(_busy ? 'Mencari...' : 'CARI'),
        ),
        if (_msg != null) ...[
          const SizedBox(height: 8),
          Text(_msg!, style: const TextStyle(color: Colors.white70)),
        ],
        const SizedBox(height: 16),
        Text('Antrean (${_queue.length})',
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
        const SizedBox(height: 6),
        if (_queue.isEmpty)
          const Text('Kosong. Tambah file lokal atau cari musik bebas.',
              style: TextStyle(color: Colors.white54)),
        for (var i = 0; i < _queue.length; i++)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(
              i == _index ? Icons.graphic_eq : Icons.music_note_outlined,
              color: i == _index ? const Color(0xFFFFB347) : Colors.white54,
            ),
            title: Text(_queue[i].title, maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Text(_queue[i].artist),
            onTap: () => _playAt(i),
            trailing: IconButton(
              icon: const Icon(Icons.close, size: 18),
              onPressed: () => setState(() {
                _queue.removeAt(i);
                if (_index == i) {
                  _player.stop();
                  _index = -1;
                } else if (_index > i) {
                  _index--;
                }
              }),
            ),
          ),
      ],
    );
  }
}
