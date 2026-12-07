import 'dart:io';
import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';
import '../models.dart';
import '../theme.dart';

class PlayerScreen extends StatefulWidget {
  final DownloadItem item;
  const PlayerScreen({super.key, required this.item});
  @override
  State<PlayerScreen> createState() => _PlayerScreenState();
}

class _PlayerScreenState extends State<PlayerScreen> {
  late final VideoPlayerController _c;
  bool _ready = false;
  String? _err;
  double _speed = 1;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.file(File(widget.item.path));
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() => _ready = true);
      _c.play();
    }).catchError((_) {
      if (mounted) setState(() => _err = 'This file could not be played. It may be incomplete or in an unsupported format.');
    });
    _c.addListener(() {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    String two(int n) => n.toString().padLeft(2, '0');
    final h = d.inHours;
    return h > 0 ? '$h:${two(d.inMinutes % 60)}:${two(d.inSeconds % 60)}' : '${two(d.inMinutes)}:${two(d.inSeconds % 60)}';
  }

  void _seek(int sec) {
    final t = _c.value.position + Duration(seconds: sec);
    final max = _c.value.duration;
    _c.seekTo(t < Duration.zero ? Duration.zero : (t > max ? max : t));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        title: Text(widget.item.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 16)),
      ),
      body: _err != null
          ? Center(child: Padding(padding: const EdgeInsets.all(32), child: Text(_err!, textAlign: TextAlign.center)))
          : !_ready
              ? const Center(child: CircularProgressIndicator())
              : Column(children: [
                  Expanded(
                    child: GestureDetector(
                      onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
                      child: Center(child: AspectRatio(aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c))),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
                    decoration: const BoxDecoration(color: Color(0xFF0E0C14), borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
                    child: SafeArea(
                      top: false,
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        VideoProgressIndicator(_c, allowScrubbing: true, padding: const EdgeInsets.symmetric(vertical: 10),
                            colors: const VideoProgressColors(playedColor: kPurple, bufferedColor: Colors.white24, backgroundColor: Colors.white12)),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                          Text(_fmt(_c.value.position), style: Theme.of(context).textTheme.bodySmall),
                          Text(_fmt(_c.value.duration), style: Theme.of(context).textTheme.bodySmall),
                        ]),
                        const SizedBox(height: 6),
                        Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
                          IconButton(iconSize: 30, icon: const Icon(Icons.replay_10_rounded), onPressed: () => _seek(-10)),
                          Container(
                            decoration: const BoxDecoration(color: kPurple, shape: BoxShape.circle),
                            child: IconButton(
                              iconSize: 36,
                              icon: Icon(_c.value.isPlaying ? Icons.pause_rounded : Icons.play_arrow_rounded),
                              onPressed: () => _c.value.isPlaying ? _c.pause() : _c.play(),
                            ),
                          ),
                          IconButton(iconSize: 30, icon: const Icon(Icons.forward_10_rounded), onPressed: () => _seek(10)),
                          PopupMenuButton<double>(
                            initialValue: _speed,
                            icon: const Icon(Icons.speed_rounded),
                            onSelected: (v) {
                              setState(() => _speed = v);
                              _c.setPlaybackSpeed(v);
                            },
                            itemBuilder: (_) => [0.5, 1.0, 1.25, 1.5, 2.0].map((s) => PopupMenuItem(value: s, child: Text('${s}x'))).toList(),
                          ),
                        ]),
                      ]),
                    ),
                  ),
                ]),
    );
  }
}
