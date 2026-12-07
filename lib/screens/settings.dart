import 'dart:io';
import 'package:flutter/material.dart';
import '../models.dart';
import '../services/download_manager.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import '../widgets/common.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _key = TextEditingController(text: Settings.i.ytKey);
  late Future<_Storage> _storage = _calc();
  bool _hide = true;

  @override
  void dispose() {
    _key.dispose();
    super.dispose();
  }

  Future<_Storage> _calc() async {
    var done = 0, part = 0, count = 0;
    for (final d in DownloadManager.i.items) {
      final f = File(d.path);
      if (!await f.exists()) continue;
      final len = await f.length();
      if (d.status == DStatus.completed) {
        done += len;
        count++;
      } else {
        part += len;
      }
    }
    final dir = await Settings.i.downloadDir();
    return _Storage(done, part, count, dir.path);
  }

  Widget _group(String title, IconData icon, List<Widget> children) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: VCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Icon(icon, color: kPurpleLight, size: 20),
              const SizedBox(width: 8),
              Text(title, style: Theme.of(context).textTheme.titleMedium),
            ]),
            const SizedBox(height: 14),
            ...children,
          ]),
        ),
      );

  @override
  Widget build(BuildContext context) {
    final s = Settings.i;
    return SafeArea(
      child: ListenableBuilder(
        listenable: s,
        builder: (_, __) => ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
          children: [
            Text('Settings', style: Theme.of(context).textTheme.headlineSmall),
            const SizedBox(height: 18),
            _group('Downloads', Icons.download_rounded, [
              Text('Download location', style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 8),
              SizedBox(
                width: double.infinity,
                child: SegmentedButton<String>(
                  showSelectedIcon: false,
                  style: SegmentedButton.styleFrom(selectedBackgroundColor: kPurple, selectedForegroundColor: Colors.white),
                  segments: const [
                    ButtonSegment(value: 'external', icon: Icon(Icons.sd_storage_rounded, size: 16), label: Text('Phone storage')),
                    ButtonSegment(value: 'internal', icon: Icon(Icons.lock_rounded, size: 16), label: Text('Private')),
                  ],
                  selected: {s.location},
                  onSelectionChanged: (v) async {
                    await s.update(location: v.first);
                    setState(() => _storage = _calc());
                  },
                ),
              ),
              const SizedBox(height: 6),
              Text(
                s.location == 'external'
                    ? 'Saved in VIDORA\'s folder on phone storage (Android/data/…/files/VIDORA), visible in file managers.'
                    : 'Saved in VIDORA\'s private storage. Not visible to other apps.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                value: s.quality,
                decoration: const InputDecoration(labelText: 'Default video quality'),
                items: Settings.qualities.map((q) => DropdownMenuItem(value: q, child: Text(q == 'Auto' ? 'Auto (highest available)' : q))).toList(),
                onChanged: (v) => s.update(quality: v),
              ),
            ]),
            _group('Appearance', Icons.palette_rounded, [
              Row(children: [
                Expanded(child: _themeTile('purple', 'Purple Dark', const Color(0xFF0B0A10))),
                const SizedBox(width: 12),
                Expanded(child: _themeTile('amoled', 'AMOLED Black', Colors.black)),
              ]),
            ]),
            _group('YouTube integration', Icons.key_rounded, [
              Text('Uses the official YouTube Data API v3 for in-app search and trending. Create a free key in Google Cloud Console and paste it below. It is stored only on this device.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 12),
              TextField(
                controller: _key,
                obscureText: _hide,
                decoration: InputDecoration(
                  hintText: 'API key',
                  suffixIcon: IconButton(icon: Icon(_hide ? Icons.visibility_rounded : Icons.visibility_off_rounded), onPressed: () => setState(() => _hide = !_hide)),
                ),
              ),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(
                  child: ElevatedButton(
                    onPressed: () async {
                      await s.update(ytKey: _key.text);
                      if (mounted) toast(context, s.ytKey.isEmpty ? 'API key removed' : 'API key saved');
                    },
                    child: const Text('Save key'),
                  ),
                ),
                if (s.ytKey.isNotEmpty) ...[
                  const SizedBox(width: 10),
                  OutlinedButton(
                    style: OutlinedButton.styleFrom(minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
                    onPressed: () async {
                      _key.clear();
                      await s.update(ytKey: '');
                    },
                    child: const Text('Remove'),
                  ),
                ],
              ]),
            ]),
            _group('Storage', Icons.storage_rounded, [
              FutureBuilder<_Storage>(
                future: _storage,
                builder: (_, snap) {
                  if (!snap.hasData) return const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()));
                  final d = snap.data!;
                  final total = d.done + d.partial;
                  return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(child: _stat('Used by VIDORA', fmtBytes(total))),
                      Expanded(child: _stat('Saved videos', '${d.count}')),
                      Expanded(child: _stat('Incomplete', fmtBytes(d.partial))),
                    ]),
                    const SizedBox(height: 12),
                    Text('Location', style: Theme.of(context).textTheme.bodySmall),
                    SelectableText(d.path, style: const TextStyle(fontSize: 12)),
                    const SizedBox(height: 10),
                    TextButton.icon(onPressed: () => setState(() => _storage = _calc()), icon: const Icon(Icons.refresh_rounded, size: 18), label: const Text('Refresh')),
                  ]);
                },
              ),
            ]),
            _group('About VIDORA', Icons.info_outline_rounded, [
              Text(
                'VIDORA opens supported platforms inside the app and only downloads direct video files you own or are authorized to download. '
                'Videos on YouTube, Instagram, Facebook, TikTok and X cannot be downloaded through VIDORA because those platforms do not permit it. '
                'Respect each platform\'s terms and creators\' copyright.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 8),
              Text('Version 1.0.0', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _stat(String l, String v) => Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(v, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
        Text(l, style: Theme.of(context).textTheme.bodySmall),
      ]);

  Widget _themeTile(String id, String name, Color bg) {
    final sel = Settings.i.theme == id;
    return GestureDetector(
      onTap: () => Settings.i.update(theme: id),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: sel ? kPurple : Colors.white12, width: sel ? 2 : 1),
        ),
        child: Column(children: [
          Row(mainAxisAlignment: MainAxisAlignment.center, children: [
            Container(width: 14, height: 14, decoration: const BoxDecoration(color: kPurple, shape: BoxShape.circle)),
            const SizedBox(width: 6),
            Container(width: 14, height: 14, decoration: const BoxDecoration(color: kPurpleLight, shape: BoxShape.circle)),
          ]),
          const SizedBox(height: 8),
          Text(name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
          if (sel) const Icon(Icons.check_circle_rounded, color: kPurple, size: 18),
        ]),
      ),
    );
  }
}

class _Storage {
  final int done, partial, count;
  final String path;
  _Storage(this.done, this.partial, this.count, this.path);
}
