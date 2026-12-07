import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models.dart';
import '../services/download_manager.dart';
import '../theme.dart';
import '../widgets/add_download_sheet.dart';
import '../widgets/common.dart';
import 'player.dart';

class DownloadsScreen extends StatefulWidget {
  const DownloadsScreen({super.key});
  @override
  State<DownloadsScreen> createState() => _DownloadsScreenState();
}

class _DownloadsScreenState extends State<DownloadsScreen> with SingleTickerProviderStateMixin {
  late final TabController _tabs = TabController(length: 2, vsync: this);
  bool _byDate = true;

  @override
  void dispose() {
    _tabs.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 16, 12, 0),
          child: Row(children: [
            Expanded(child: Text('Downloads', style: Theme.of(context).textTheme.headlineSmall)),
            FilledButton.icon(
              style: FilledButton.styleFrom(backgroundColor: kPurple, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14))),
              onPressed: () => showAddDownloadSheet(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Add'),
            ),
          ]),
        ),
        ListenableBuilder(
          listenable: DownloadManager.i,
          builder: (_, __) {
            final a = DownloadManager.i.active.length;
            return TabBar(
              controller: _tabs,
              indicatorColor: kPurple,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white54,
              dividerColor: Colors.transparent,
              tabs: [Tab(text: a > 0 ? 'In progress ($a)' : 'In progress'), const Tab(text: 'My Downloads')],
            );
          },
        ),
        Expanded(
          child: ListenableBuilder(
            listenable: DownloadManager.i,
            builder: (_, __) => TabBarView(controller: _tabs, children: [_activeTab(), _savedTab()]),
          ),
        ),
      ]),
    );
  }

  // ---------- In progress ----------
  Widget _activeTab() {
    final list = DownloadManager.i.active;
    if (list.isEmpty) {
      return EmptyState(
        icon: Icons.cloud_download_rounded,
        title: 'No active downloads',
        subtitle: 'Add a direct video link you are authorized to download.',
        action: ElevatedButton.icon(onPressed: () => showAddDownloadSheet(context), icon: const Icon(Icons.add_rounded), label: const Text('Add download')),
      );
    }
    return ListView.separated(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      separatorBuilder: (_, __) => const SizedBox(height: 12),
      itemBuilder: (_, i) => _activeCard(list[i]),
    );
  }

  Widget _activeCard(DownloadItem d) {
    final m = DownloadManager.i;
    final running = d.status == DStatus.downloading;
    String status;
    switch (d.status) {
      case DStatus.queued:
        status = 'Waiting…';
        break;
      case DStatus.downloading:
        status = d.total > 0
            ? '${(d.progress * 100).toStringAsFixed(0)}% • ${fmtBytes(d.received)} / ${fmtBytes(d.total)}${d.speed > 0 ? ' • ${fmtBytes(d.speed.toInt())}/s' : ''}'
            : '${fmtBytes(d.received)} downloaded';
        break;
      case DStatus.paused:
        status = 'Paused • ${d.total > 0 ? '${(d.progress * 100).toStringAsFixed(0)}%' : fmtBytes(d.received)}';
        break;
      case DStatus.failed:
        status = d.error ?? 'Failed';
        break;
      default:
        status = '';
    }
    return VCard(
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: kPurple.withOpacity(0.16), borderRadius: BorderRadius.circular(14)),
            child: const Icon(Icons.movie_rounded, color: kPurpleLight),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
              Text('${d.quality} • ${d.groupKey}', style: Theme.of(context).textTheme.bodySmall),
            ]),
          ),
          if (running || d.status == DStatus.queued)
            IconButton(icon: const Icon(Icons.pause_circle_filled_rounded, color: kPurpleLight, size: 30), tooltip: 'Pause', onPressed: () => m.pause(d))
          else
            IconButton(
              icon: Icon(d.status == DStatus.failed ? Icons.refresh_rounded : Icons.play_circle_fill_rounded, color: kPurpleLight, size: 30),
              tooltip: d.status == DStatus.failed ? 'Retry' : 'Resume',
              onPressed: () => m.start(d),
            ),
          IconButton(icon: const Icon(Icons.cancel_rounded, color: Colors.white38), tooltip: 'Cancel', onPressed: () => _confirmCancel(d)),
        ]),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: d.status == DStatus.downloading && d.total == 0 ? null : d.progress,
            minHeight: 8,
            backgroundColor: Colors.white10,
            color: d.status == DStatus.failed ? Colors.redAccent : kPurple,
          ),
        ),
        const SizedBox(height: 8),
        Text(status, style: TextStyle(fontSize: 12, color: d.status == DStatus.failed ? const Color(0xFFFFB4B4) : Colors.white60)),
      ]),
    );
  }

  Future<void> _confirmCancel(DownloadItem d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Cancel download?'),
        content: const Text('The partially downloaded file will be removed.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Keep')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Cancel download')),
        ],
      ),
    );
    if (ok == true) await DownloadManager.i.cancel(d);
  }

  // ---------- Saved ----------
  Widget _savedTab() {
    final list = DownloadManager.i.completed;
    if (list.isEmpty) {
      return const EmptyState(icon: Icons.video_library_rounded, title: 'No saved videos yet', subtitle: 'Completed downloads appear here and play inside VIDORA.');
    }
    final groups = <String, List<DownloadItem>>{};
    for (final d in list) {
      groups.putIfAbsent(_byDate ? fmtDay(d.createdAt) : d.groupKey, () => []).add(d);
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: SegmentedButton.styleFrom(selectedBackgroundColor: kPurple, selectedForegroundColor: Colors.white),
          segments: const [
            ButtonSegment(value: true, icon: Icon(Icons.calendar_today_rounded, size: 16), label: Text('By date')),
            ButtonSegment(value: false, icon: Icon(Icons.apps_rounded, size: 16), label: Text('By platform')),
          ],
          selected: {_byDate},
          onSelectionChanged: (s) => setState(() => _byDate = s.first),
        ),
        for (final e in groups.entries) ...[
          SectionTitle('${e.key}  •  ${e.value.length}'),
          for (final d in e.value)
            Padding(padding: const EdgeInsets.only(bottom: 10), child: _savedCard(d)),
        ],
      ],
    );
  }

  Widget _savedCard(DownloadItem d) {
    final exists = File(d.path).existsSync();
    return VCard(
      onTap: () {
        if (!exists) return toast(context, 'File not found on this device. You can remove it from the list.');
        Navigator.of(context).push(fadeRoute(PlayerScreen(item: d)));
      },
      child: Row(children: [
        Container(
          width: 56,
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(colors: [kPurpleDeep.withOpacity(0.7), kPurple.withOpacity(0.3)]),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Icon(exists ? Icons.play_arrow_rounded : Icons.error_outline_rounded, size: 30),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(exists ? '${fmtBytes(d.total)} • ${d.quality} • ${d.groupKey}' : 'File missing', style: Theme.of(context).textTheme.bodySmall),
            Text(fmtTime(d.createdAt), style: Theme.of(context).textTheme.bodySmall),
          ]),
        ),
        PopupMenuButton<String>(
          color: const Color(0xFF241F36),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          onSelected: (v) async {
            if (v == 'play') {
              if (exists) Navigator.of(context).push(fadeRoute(PlayerScreen(item: d)));
            } else if (v == 'share') {
              if (!exists) return toast(context, 'File not found.');
              await Share.shareXFiles([XFile(d.path)], text: d.title);
            } else if (v == 'delete') {
              _confirmDelete(d);
            }
          },
          itemBuilder: (_) => [
            if (exists) const PopupMenuItem(value: 'play', child: ListTile(leading: Icon(Icons.play_arrow_rounded), title: Text('Play'), contentPadding: EdgeInsets.zero)),
            if (exists) const PopupMenuItem(value: 'share', child: ListTile(leading: Icon(Icons.share_rounded), title: Text('Share'), contentPadding: EdgeInsets.zero)),
            const PopupMenuItem(value: 'delete', child: ListTile(leading: Icon(Icons.delete_rounded, color: Colors.redAccent), title: Text('Delete'), contentPadding: EdgeInsets.zero)),
          ],
        ),
      ]),
    );
  }

  Future<void> _confirmDelete(DownloadItem d) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete video?'),
        content: Text('"${d.title}" will be removed from your phone.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          TextButton(onPressed: () => Navigator.pop(context, true), child: const Text('Delete', style: TextStyle(color: Colors.redAccent))),
        ],
      ),
    );
    if (ok == true) {
      await DownloadManager.i.deleteSaved(d);
      if (mounted) toast(context, 'Video deleted');
    }
  }
}
