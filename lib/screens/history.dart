import 'package:flutter/material.dart';
import '../models.dart';
import '../services/history_service.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'browser.dart';
import 'search.dart';

class HistoryScreen extends StatelessWidget {
  const HistoryScreen({super.key});

  Future<void> _confirm(BuildContext c, String what, VoidCallback onYes) async {
    final ok = await showDialog<bool>(
      context: c,
      builder: (_) => AlertDialog(
        title: Text('Clear $what?'),
        content: const Text('This cannot be undone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Clear')),
        ],
      ),
    );
    if (ok == true) onYes();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: DefaultTabController(
        length: 2,
        child: Column(children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
            child: Align(alignment: Alignment.centerLeft, child: Text('History', style: Theme.of(context).textTheme.headlineSmall)),
          ),
          const TabBar(
            indicatorColor: kPurple,
            labelColor: Colors.white,
            unselectedLabelColor: Colors.white54,
            dividerColor: Colors.transparent,
            tabs: [Tab(text: 'Searches'), Tab(text: 'Visited')],
          ),
          Expanded(
            child: ListenableBuilder(
              listenable: HistoryService.i,
              builder: (_, __) => TabBarView(children: [_searches(context), _visits(context)]),
            ),
          ),
        ]),
      ),
    );
  }

  Widget _searches(BuildContext context) {
    final list = HistoryService.i.searches;
    if (list.isEmpty) return const EmptyState(icon: Icons.search_off_rounded, title: 'No search history', subtitle: 'Things you search for will show up here.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => _confirm(context, 'search history', HistoryService.i.clearSearches),
            icon: const Icon(Icons.delete_sweep_rounded, size: 18),
            label: const Text('Clear history'),
          ),
        ),
        for (final s in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: VCard(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              onTap: () => Navigator.of(context).push(fadeRoute(SearchScreen(initial: s))),
              child: Row(children: [
                const Icon(Icons.history_rounded, color: kPurpleLight),
                const SizedBox(width: 12),
                Expanded(child: Text(s, maxLines: 1, overflow: TextOverflow.ellipsis)),
                IconButton(icon: const Icon(Icons.close_rounded, size: 18), onPressed: () => HistoryService.i.removeSearch(s)),
              ]),
            ),
          ),
      ],
    );
  }

  Widget _visits(BuildContext context) {
    final list = HistoryService.i.visits;
    if (list.isEmpty) return const EmptyState(icon: Icons.public_off_rounded, title: 'Nothing visited yet', subtitle: 'Pages you open inside VIDORA are listed here.');
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
      children: [
        Align(
          alignment: Alignment.centerRight,
          child: TextButton.icon(
            onPressed: () => _confirm(context, 'browsing history', HistoryService.i.clearVisits),
            icon: const Icon(Icons.delete_sweep_rounded, size: 18),
            label: const Text('Clear history'),
          ),
        ),
        for (final v in list)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: VCard(
              onTap: () => Navigator.of(context).push(fadeRoute(BrowserScreen(url: v.url, platform: v.platform))),
              child: Row(children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(color: v.platform.color.withOpacity(0.15), borderRadius: BorderRadius.circular(12)),
                  child: Icon(v.platform.icon, color: v.platform.color, size: 20),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(v.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontWeight: FontWeight.w600)),
                    Text('${v.platform.label} • ${fmtTime(v.time)}', style: Theme.of(context).textTheme.bodySmall),
                  ]),
                ),
              ]),
            ),
          ),
      ],
    );
  }
}
