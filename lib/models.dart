import 'package:flutter/material.dart';

enum Plat { youtube, instagram, facebook, tiktok, x, direct }

extension PlatX on Plat {
  String get label => const {
        Plat.youtube: 'YouTube',
        Plat.instagram: 'Instagram',
        Plat.facebook: 'Facebook',
        Plat.tiktok: 'TikTok',
        Plat.x: 'X (Twitter)',
        Plat.direct: 'Direct link',
      }[this]!;

  Color get color => const {
        Plat.youtube: Color(0xFFFF3B3B),
        Plat.instagram: Color(0xFFE1306C),
        Plat.facebook: Color(0xFF1877F2),
        Plat.tiktok: Color(0xFF25F4EE),
        Plat.x: Color(0xFFE7E7E7),
        Plat.direct: Color(0xFF8B5CF6),
      }[this]!;

  IconData get icon => const {
        Plat.youtube: Icons.smart_display_rounded,
        Plat.instagram: Icons.camera_alt_rounded,
        Plat.facebook: Icons.facebook_rounded,
        Plat.tiktok: Icons.music_note_rounded,
        Plat.x: Icons.tag_rounded,
        Plat.direct: Icons.link_rounded,
      }[this]!;

  String get home => const {
        Plat.youtube: 'https://m.youtube.com',
        Plat.instagram: 'https://www.instagram.com',
        Plat.facebook: 'https://m.facebook.com',
        Plat.tiktok: 'https://www.tiktok.com',
        Plat.x: 'https://x.com',
        Plat.direct: 'https://www.google.com',
      }[this]!;

  String get blurb => const {
        Plat.youtube: 'Videos, Shorts and channels',
        Plat.instagram: 'Reels and posts',
        Plat.facebook: 'Watch and pages',
        Plat.tiktok: 'Trending short videos',
        Plat.x: 'Video posts and trends',
        Plat.direct: '',
      }[this]!;

  String get searchMode => this == Plat.youtube
      ? 'API search + in-app web search'
      : 'In-app web search';

  String searchUrl(String q) {
    final e = Uri.encodeQueryComponent(q);
    switch (this) {
      case Plat.youtube:
        return 'https://m.youtube.com/results?search_query=$e';
      case Plat.instagram:
        return 'https://www.instagram.com/explore/tags/${Uri.encodeComponent(q.replaceAll(' ', ''))}/';
      case Plat.facebook:
        return 'https://m.facebook.com/search/videos/?q=$e';
      case Plat.tiktok:
        return 'https://www.tiktok.com/search?q=$e';
      case Plat.x:
        return 'https://x.com/search?q=$e&f=video';
      case Plat.direct:
        return 'https://www.google.com/search?q=$e';
    }
  }
}

const socialPlatforms = [Plat.youtube, Plat.instagram, Plat.facebook, Plat.tiktok, Plat.x];

Plat detectPlatform(String url) {
  final h = (Uri.tryParse(url)?.host ?? '').toLowerCase();
  bool m(List<String> d) => d.any((e) => h == e || h.endsWith('.$e'));
  if (m(['youtube.com', 'youtu.be', 'youtube-nocookie.com', 'googlevideo.com'])) return Plat.youtube;
  if (m(['instagram.com', 'cdninstagram.com'])) return Plat.instagram;
  if (m(['facebook.com', 'fb.com', 'fb.watch', 'fbcdn.net'])) return Plat.facebook;
  if (m(['tiktok.com', 'tiktokcdn.com', 'tiktokv.com'])) return Plat.tiktok;
  if (m(['x.com', 'twitter.com', 't.co', 'twimg.com'])) return Plat.x;
  return Plat.direct;
}

enum DStatus { queued, downloading, paused, completed, failed }

class DownloadItem {
  final String id;
  String title;
  final String url;
  final String quality;
  final String path;
  final Plat platform;
  final String host;
  final DateTime createdAt;
  DStatus status;
  int total;
  int received;
  String? error;
  double speed = 0;

  DownloadItem({
    required this.id,
    required this.title,
    required this.url,
    required this.quality,
    required this.path,
    required this.platform,
    required this.host,
    required this.createdAt,
    this.status = DStatus.queued,
    this.total = 0,
    this.received = 0,
    this.error,
  });

  double get progress => total > 0 ? (received / total).clamp(0.0, 1.0) : 0;
  String get groupKey => platform == Plat.direct ? host : platform.label;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'url': url,
        'quality': quality,
        'path': path,
        'platform': platform.name,
        'host': host,
        'createdAt': createdAt.millisecondsSinceEpoch,
        'status': status.name,
        'total': total,
        'received': received,
        'error': error,
      };

  factory DownloadItem.fromJson(Map<String, dynamic> j) => DownloadItem(
        id: j['id'],
        title: j['title'],
        url: j['url'],
        quality: j['quality'] ?? 'Auto',
        path: j['path'],
        platform: Plat.values.firstWhere((p) => p.name == j['platform'], orElse: () => Plat.direct),
        host: j['host'] ?? '',
        createdAt: DateTime.fromMillisecondsSinceEpoch(j['createdAt']),
        status: DStatus.values.firstWhere((s) => s.name == j['status'], orElse: () => DStatus.paused),
        total: j['total'] ?? 0,
        received: j['received'] ?? 0,
        error: j['error'],
      );
}

class VisitEntry {
  final String title;
  final String url;
  final Plat platform;
  final DateTime time;
  VisitEntry(this.title, this.url, this.platform, this.time);

  Map<String, dynamic> toJson() => {
        't': title,
        'u': url,
        'p': platform.name,
        'd': time.millisecondsSinceEpoch,
      };
  factory VisitEntry.fromJson(Map<String, dynamic> j) => VisitEntry(
        j['t'],
        j['u'],
        Plat.values.firstWhere((p) => p.name == j['p'], orElse: () => Plat.direct),
        DateTime.fromMillisecondsSinceEpoch(j['d']),
      );
}
