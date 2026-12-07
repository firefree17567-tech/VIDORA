import 'package:flutter/material.dart';
import '../models.dart';
import '../widgets/common.dart';
import 'browser.dart';
import 'search.dart';

class PlatformsScreen extends StatelessWidget {
  const PlatformsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          Text('Platforms', style: Theme.of(context).textTheme.headlineSmall),
          const SizedBox(height: 4),
          Text('Everything opens inside VIDORA. Sign in on the platform page if it asks.', style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 18),
          for (final p in socialPlatforms)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: VCard(
                onTap: () => Navigator.of(context).push(fadeRoute(BrowserScreen(url: p.home, platform: p))),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Row(children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(color: p.color.withOpacity(0.15), borderRadius: BorderRadius.circular(16)),
                      child: Icon(p.icon, color: p.color, size: 26),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(p.label, style: Theme.of(context).textTheme.titleMedium),
                        Text(p.blurb, style: Theme.of(context).textTheme.bodySmall),
                      ]),
                    ),
                    const Icon(Icons.chevron_right_rounded),
                  ]),
                  const SizedBox(height: 12),
                  Wrap(spacing: 8, runSpacing: 6, children: [
                    _tag(context, Icons.open_in_browser_rounded, 'Browse in-app'),
                    _tag(context, Icons.search_rounded, p.searchMode),
                    _tag(context, Icons.block_rounded, 'No third-party download'),
                  ]),
                  const SizedBox(height: 10),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton.icon(
                      onPressed: () => Navigator.of(context).push(fadeRoute(SearchScreen(platform: p))),
                      icon: const Icon(Icons.search_rounded, size: 18),
                      label: Text('Search ${p.label.split(' ').first}'),
                    ),
                  ),
                ]),
              ),
            ),
        ],
      ),
    );
  }

  Widget _tag(BuildContext c, IconData i, String t) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.05), borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Icon(i, size: 13, color: Colors.white54),
          const SizedBox(width: 5),
          Text(t, style: const TextStyle(fontSize: 11, color: Colors.white70)),
        ]),
      );
}
