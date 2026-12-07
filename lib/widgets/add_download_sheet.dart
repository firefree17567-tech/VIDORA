import 'package:flutter/material.dart';
import '../models.dart';
import '../services/download_manager.dart';
import '../services/settings_service.dart';
import '../theme.dart';
import 'common.dart';

Future<void> showAddDownloadSheet(BuildContext context, {String? url}) =>
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => AddDownloadSheet(initialUrl: url),
    );

String pickQuality(List<String> available, String pref) {
  int rank(String q) => int.tryParse(q.replaceAll('p', '')) ?? 0;
  final nums = available.where((q) => rank(q) > 0).toList()..sort((a, b) => rank(b).compareTo(rank(a)));
  if (pref == 'Auto') return nums.isNotEmpty ? nums.first : available.first;
  if (available.contains(pref)) return pref;
  final lower = nums.where((q) => rank(q) <= rank(pref)).toList();
  if (lower.isNotEmpty) return lower.first;
  if (nums.isNotEmpty) return nums.last;
  return available.first;
}

class _Row {
  String q;
  final TextEditingController c;
  _Row(this.q, String url) : c = TextEditingController(text: url);
}

class AddDownloadSheet extends StatefulWidget {
  final String? initialUrl;
  const AddDownloadSheet({super.key, this.initialUrl});
  @override
  State<AddDownloadSheet> createState() => _AddDownloadSheetState();
}

class _AddDownloadSheetState extends State<AddDownloadSheet> {
  final _title = TextEditingController();
  late final List<_Row> _rows;
  String? _sel;
  bool _ok = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    final pref = Settings.i.quality == 'Auto' ? '720p' : Settings.i.quality;
    _rows = [_Row(pref, widget.initialUrl ?? '')];
  }

  @override
  void dispose() {
    _title.dispose();
    for (final r in _rows) {
      r.c.dispose();
    }
    super.dispose();
  }

  String _effective() {
    final qs = _rows.map((r) => r.q).toSet().toList();
    return qs.contains(_sel) ? _sel! : pickQuality(qs, Settings.i.quality);
  }

  Future<void> _submit() async {
    final filled = _rows.where((r) => r.c.text.trim().isNotEmpty).toList();
    if (filled.isEmpty) return setState(() => _err = 'Paste a direct video link first.');
    for (final r in filled) {
      final u = Uri.tryParse(r.c.text.trim());
      if (u == null || !(u.scheme == 'http' || u.scheme == 'https') || u.host.isEmpty) {
        return setState(() => _err = 'Enter a valid http(s) link.');
      }
      final p = detectPlatform(r.c.text.trim());
      if (p != Plat.direct) {
        return setState(() => _err =
            '${p.label} does not allow third-party downloads, so VIDORA cannot save videos from it. '
            'Use the platform\'s own save/download feature for your own content, or paste a direct MP4 link you are authorized to download.');
      }
    }
    if (!_ok) return setState(() => _err = 'Please confirm you own this video or are authorized to download it.');

    final q = _effective();
    final row = filled.firstWhere((r) => r.q == q, orElse: () => filled.first);
    final url = row.c.text.trim();
    var title = _title.text.trim();
    if (title.isEmpty) {
      final seg = Uri.parse(url).pathSegments.where((s) => s.isNotEmpty).toList();
      title = seg.isNotEmpty ? seg.last.split('.').first : 'Video';
    }
    final messenger = ScaffoldMessenger.of(context);
    final nav = Navigator.of(context);
    await DownloadManager.i.add(title: title, url: url, quality: row.q);
    navIndex.value = 2;
    nav.pop();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text('Download started • ${row.q}')));
  }

  @override
  Widget build(BuildContext context) {
    final qs = _rows.map((r) => r.q).toSet().toList();
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).viewInsets.bottom),
      child: Container(
        decoration: BoxDecoration(
          color: Theme.of(context).scaffoldBackgroundColor,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: Colors.white.withOpacity(0.06)),
        ),
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
              Center(
                child: Container(width: 44, height: 4, decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(4))),
              ),
              const SizedBox(height: 16),
              Text('Add download', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 4),
              Text('Direct video files only (e.g. MP4) that you own or are authorized to download.',
                  style: Theme.of(context).textTheme.bodySmall),
              const SizedBox(height: 16),
              TextField(controller: _title, decoration: const InputDecoration(hintText: 'Title (optional)', prefixIcon: Icon(Icons.title_rounded))),
              const SizedBox(height: 12),
              for (var i = 0; i < _rows.length; i++)
                Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    SizedBox(
                      width: 100,
                      child: DropdownButtonFormField<String>(
                        value: _rows[i].q,
                        isExpanded: true,
                        decoration: const InputDecoration(contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14)),
                        items: Settings.qualities
                            .where((q) => q != 'Auto')
                            .map((q) => DropdownMenuItem(value: q, child: Text(q)))
                            .toList(),
                        onChanged: (v) => setState(() => _rows[i].q = v!),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: TextField(
                        controller: _rows[i].c,
                        keyboardType: TextInputType.url,
                        decoration: const InputDecoration(hintText: 'https://…/video.mp4'),
                      ),
                    ),
                    if (_rows.length > 1)
                      IconButton(
                        icon: const Icon(Icons.remove_circle_outline_rounded),
                        onPressed: () => setState(() => _rows.removeAt(i)),
                      ),
                  ]),
                ),
              if (_rows.length < 4)
                TextButton.icon(
                  onPressed: () => setState(() => _rows.add(_Row('480p', ''))),
                  icon: const Icon(Icons.add_rounded),
                  label: const Text('Add another quality link'),
                ),
              if (qs.length > 1) ...[
                const SizedBox(height: 4),
                DropdownButtonFormField<String>(
                  value: _effective(),
                  decoration: const InputDecoration(labelText: 'Quality to download'),
                  items: qs.map((q) => DropdownMenuItem(value: q, child: Text(q))).toList(),
                  onChanged: (v) => setState(() => _sel = v),
                ),
              ],
              const SizedBox(height: 8),
              CheckboxListTile(
                value: _ok,
                contentPadding: EdgeInsets.zero,
                controlAffinity: ListTileControlAffinity.leading,
                activeColor: kPurple,
                onChanged: (v) => setState(() => _ok = v ?? false),
                title: const Text('I own this video or have permission to download it.', style: TextStyle(fontSize: 13)),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 200),
                child: _err == null
                    ? const SizedBox(width: double.infinity)
                    : Container(
                        width: double.infinity,
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(color: Colors.red.withOpacity(0.12), borderRadius: BorderRadius.circular(14)),
                        child: Text(_err!, style: const TextStyle(color: Color(0xFFFFB4B4), fontSize: 13)),
                      ),
              ),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(onPressed: _submit, icon: const Icon(Icons.download_rounded), label: const Text('Start download')),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}
