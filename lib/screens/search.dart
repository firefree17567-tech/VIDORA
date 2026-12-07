import 'package:flutter/material.dart';
import '../models.dart';
import '../services/history_service.dart';
import '../services/youtube_api.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'browser.dart';

class SearchScreen extends StatefulWidget {
  final String? initial;
  final Plat? platform;
  const SearchScreen({super.key, this.initial, this.platform});
  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  final _c = TextEditingController();
  Plat? _filter;
  String? _q;
  List<YtVideo> _yt = [];
  bool _loading = false;
  String? _err;

  @override
  void initState() {
    super.initState();
    _filter = widget.platform;
    if (widget.initial != null && widget.initial!.isNotEmpty) {
      _c.text = widget.initial!;
      WidgetsBinding.instance.addPostFrameCallback((_) => _submit(widget.initial!));
    }
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  Future<void> _submit(String raw) async {
    final q = raw.trim();
    if (q.isEmpty) return;
    FocusScope.of(context).unfocus();
    HistoryService.i.addSearch(q);
    setState(() {
      _q = q;
      _err = null;
      _yt = [];
    });
    if ((_filter == null || _filter == Plat.youtube) && YouTubeApi.hasKey) {
      setState(() => _loading = true);
      try {
        final r = await YouTubeApi.search(q);
        if (mounted) setState(() => _yt = r);
      } catch (e) {
        if (mounted) setState(() => _err = e.toString());
      }
      if (mounted) setState(() => _loading = false);
    }
  }

  void _open(String url, Plat p) => Navigator.of(context).push(fadeRoute(BrowserScreen(url: url, platform: p)));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        titleSpacing: 0,
        title: TextField(
          controller: _c,
          autofocus: widget.initial == null,
          textInputAction: TextInputAction.search,
          onSubmitted: _submit,
          decoration: InputDecoration(
            hintText: 'Search videos…',
            prefixIcon: const Icon(Icons.search_rounded),
            suffixIcon: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => setState(() { _c.clear(); _q = null; })),
          ),
        ),
      ),
      body: Column(children: [
        SizedBox(
          height: 48,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
            children: [
              _chip('All', null, Icons.apps_rounded, kPurple),
              for (final p in socialPlatforms) _chip(p.label, p, p.icon, p.color),
            ],
          ),
        ),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: _q == null ? _recent() : _results(),
          ),
        ),
      ]),
    );
  }

  Widget _chip(String label, Plat? p, IconData icon, Color color) {
    final sel = _filter == p;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: ChoiceChip(
        selected: sel,
        showCheckmark: false,
        avatar: Icon(icon, size: 16, color: sel ? Colors.white : color),
        label: Text(label),
        selectedColor: kPurple,
        backgroundColor: Theme.of(context).colorScheme.surface,
        side: BorderSide.none,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onSelected: (_) {
          setState(() => _filter = p);
          if (_q != null) _submit(_q!);
        },
      ),
    );
  }

  Widget _recent() {
    return ListenableBuilder(
      listenable: HistoryService.i,
      builder: (_, __) {
        final list = HistoryService.i.searches;
        if (list.isEmpty) {
          return const EmptyState(icon: Icons.search_rounded, title: 'Search across platforms', subtitle: 'Your recent searches will appear here.');
        }
        return ListView(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
          children: [
            SectionTitle('Recent searches', trailing: TextButton(onPressed: HistoryService.i.clearSearches, child: const Text('Clear all'))),
            for (final s in list)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.history_rounded, color: kPurpleLight),
                title: Text(s),
                trailing: IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => HistoryService.i.removeSearch(s)),
                onTap: () {
                  _c.text = s;
                  _submit(s);
                },
              ),
          ],
        );
      },
    );
  }

  Widget _results() {
    final plats = _filter == null ? socialPlatforms : [_filter!];
    final showYt = _filter == null || _filter == Plat.youtube;
    return ListView(
      key: ValueKey(_q! + (_filter?.name ?? 'all')),
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
      children: [
        if (showYt) ...[
          SectionTitle('YouTube results'),
          if (!YouTubeApi.hasKey)
            VCard(
              onTap: () {
                Navigator.of(context).pop();
                navIndex.value = 4;
              },
              child: Row(children: [
                const Icon(Icons.key_rounded, color: kPurpleLight),
                const SizedBox(width: 12),
                Expanded(child: Text('Add a YouTube Data API key in Settings to see in-app results here.', style: Theme.of(context).textTheme.bodySmall)),
                const Icon(Icons.chevron_right_rounded),
              ]),
            )
          else if (_loading)
            const Padding(padding: EdgeInsets.all(24), child: Center(child: CircularProgressIndicator()))
          else if (_err != null)
            VCard(child: Text(_err!, style: const TextStyle(color: Color(0xFFFFB4B4))))
          else if (_yt.isEmpty)
            Text('No results.', style: Theme.of(context).textTheme.bodySmall)
          else
            for (final v in _yt) YtTile(video: v),
        ],
        SectionTitle('Search on platforms'),
        for (final p in plats)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: VCard(
              onTap: () => _open(p.searchUrl(_q!), p),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(color: p.color.withOpacity(0.15), borderRadius: BorderRadius.circular(14)),
                  child: Icon(p.icon, color: p.color),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(p.label, style: Theme.of(context).textTheme.titleMedium),
                    Text('"$_q" • opens inside VIDORA', style: Theme.of(context).textTheme.bodySmall, maxLines: 1, overflow: TextOverflow.ellipsis),
                  ]),
                ),
                const Icon(Icons.chevron_right_rounded),
              ]),
            ),
          ),
      ],
    );
  }
}

class YtTile extends StatelessWidget {
  final YtVideo video;
  const YtTile({super.key, required this.video});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: VCard(
        padding: const EdgeInsets.all(10),
        onTap: () => Navigator.of(context).push(fadeRoute(BrowserScreen(url: video.watchUrl, platform: Plat.youtube))),
        child: Row(children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: Image.network(video.thumb, width: 120, height: 68, fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => Container(width: 120, height: 68, color: Colors.black26, child: const Icon(Icons.smart_display_rounded))),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(video.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 14)),
              const SizedBox(height: 4),
              Text(video.channel, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
        ]),
      ),
    );
  }
}
