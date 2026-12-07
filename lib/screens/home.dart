import 'package:flutter/material.dart';
import '../models.dart';
import '../services/download_manager.dart';
import '../services/settings_service.dart';
import '../services/youtube_api.dart';
import '../theme.dart';
import '../widgets/add_download_sheet.dart';
import '../widgets/common.dart';
import 'browser.dart';
import 'player.dart';
import 'search.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<YtVideo> _trending = [];
  bool _loading = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    Settings.i.addListener(_onSettings);
    _load();
  }

  @override
  void dispose() {
    Settings.i.removeListener(_onSettings);
    super.dispose();
  }

  String _lastKey = Settings.i.ytKey;
  void _onSettings() {
    if (_lastKey != Settings.i.ytKey) {
      _lastKey = Settings.i.ytKey;
      _load();
    }
  }

  Future<void> _load() async {
    if (!YouTubeApi.hasKey) {
      if (mounted) setState(() { _trending = []; _err = null; });
      return;
    }
    setState(() { _loading = true; _err = null; });
    try {
      final r = await YouTubeApi.trending();
      if (mounted) setState(() => _trending = r);
    } catch (e) {
      if (mounted) setState(() => _err = e.toString());
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: RefreshIndicator(
        color: kPurple,
        onRefresh: _load,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          children: [
            Row(children: [
              const LogoMark(),
              const SizedBox(width: 12),
              Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('VIDORA', style: Theme.of(context).textTheme.headlineSmall),
                Text('Browse • Search • Save', style: Theme.of(context).textTheme.bodySmall),
              ]),
            ]),
            const SizedBox(height: 20),
            GestureDetector(
              onTap: () => Navigator.of(context).push(fadeRoute(const SearchScreen())),
              child: Container(
                height: 52,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(color: Theme.of(context).colorScheme.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: Colors.white.withOpacity(0.05))),
                child: Row(children: [
                  const Icon(Icons.search_rounded, color: kPurpleLight),
                  const SizedBox(width: 10),
                  Text('Search across platforms…', style: Theme.of(context).textTheme.bodySmall?.copyWith(fontSize: 14)),
                ]),
              ),
            ),
            const SectionTitle('Platforms'),
            SizedBox(
              height: 92,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: socialPlatforms.length,
                separatorBuilder: (_, __) => const SizedBox(width: 14),
                itemBuilder: (_, i) {
                  final p = socialPlatforms[i];
                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(fadeRoute(BrowserScreen(url: p.home, platform: p))),
                    child: Column(children: [
                      Container(
                        width: 62,
                        height: 62,
                        decoration: BoxDecoration(color: p.color.withOpacity(0.14), borderRadius: BorderRadius.circular(20), border: Border.all(color: p.color.withOpacity(0.35))),
                        child: Icon(p.icon, color: p.color, size: 28),
                      ),
                      const SizedBox(height: 6),
                      Text(p.label.split(' ').first, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                    ]),
                  );
                },
              ),
            ),
            const SizedBox(height: 18),
            VCard(
              gradient: const LinearGradient(colors: [kPurpleDeep, kPurple], begin: Alignment.topLeft, end: Alignment.bottomRight),
              onTap: () => showAddDownloadSheet(context),
              child: Row(children: [
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    const Text('Quick download', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 4),
                    Text('Save your own or authorized direct MP4 links with quality choice.', style: TextStyle(color: Colors.white.withOpacity(0.8), fontSize: 13)),
                  ]),
                ),
                const SizedBox(width: 12),
                Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(color: Colors.white.withOpacity(0.18), shape: BoxShape.circle),
                  child: const Icon(Icons.add_rounded, size: 26),
                ),
              ]),
            ),
            ListenableBuilder(
              listenable: DownloadManager.i,
              builder: (_, __) {
                final done = DownloadManager.i.completed.take(3).toList();
                if (done.isEmpty) return const SizedBox.shrink();
                return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  SectionTitle('Recent downloads', trailing: TextButton(onPressed: () => navIndex.value = 2, child: const Text('See all'))),
                  for (final d in done)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: VCard(
                        onTap: () => Navigator.of(context).push(fadeRoute(PlayerScreen(item: d))),
                        child: Row(children: [
                          const Icon(Icons.play_circle_fill_rounded, color: kPurpleLight, size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                              Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
                              Text('${fmtBytes(d.total)} • ${d.quality} • ${fmtDay(d.createdAt)}', style: Theme.of(context).textTheme.bodySmall),
                            ]),
                          ),
                        ]),
                      ),
                    ),
                ]);
              },
            ),
            const SectionTitle('Trending on YouTube'),
            if (!YouTubeApi.hasKey)
              VCard(
                onTap: () => navIndex.value = 4,
                child: Row(children: [
                  const Icon(Icons.key_rounded, color: kPurpleLight),
                  const SizedBox(width: 12),
                  Expanded(child: Text('Add your YouTube Data API key in Settings to browse trending videos here.', style: Theme.of(context).textTheme.bodySmall)),
                  const Icon(Icons.chevron_right_rounded),
                ]),
              )
            else if (_loading)
              const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
            else if (_err != null)
              VCard(child: Text(_err!, style: const TextStyle(color: Color(0xFFFFB4B4))))
            else
              for (final v in _trending) YtTile(video: v),
          ],
        ),
      ),
    );
  }
}
