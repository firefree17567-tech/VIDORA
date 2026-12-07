import 'dart:convert';
import 'package:http/http.dart' as http;
import 'settings_service.dart';

class YtVideo {
  final String id, title, channel, thumb;
  YtVideo(this.id, this.title, this.channel, this.thumb);
  String get watchUrl => 'https://m.youtube.com/watch?v=$id';
}

/// Uses the official YouTube Data API v3 (requires the user's own API key).
class YouTubeApi {
  static bool get hasKey => Settings.i.ytKey.isNotEmpty;

  static String _clean(String s) => s
      .replaceAll('&amp;', '&')
      .replaceAll('&#39;', "'")
      .replaceAll('&quot;', '"')
      .replaceAll('&lt;', '<')
      .replaceAll('&gt;', '>');

  static Future<List<YtVideo>> _get(Uri uri, {required bool search}) async {
    final r = await http.get(uri).timeout(const Duration(seconds: 15));
    final j = jsonDecode(r.body);
    if (r.statusCode != 200) {
      throw (j['error']?['message'] ?? 'YouTube API error ${r.statusCode}').toString();
    }
    return (j['items'] as List).map<YtVideo>((e) {
      final sn = e['snippet'];
      final id = search ? e['id']['videoId'] : e['id'];
      final th = sn['thumbnails'];
      final url = (th['medium'] ?? th['default'])['url'];
      return YtVideo(id.toString(), _clean(sn['title']), _clean(sn['channelTitle']), url);
    }).toList();
  }

  static Future<List<YtVideo>> search(String q) => _get(
      Uri.https('www.googleapis.com', '/youtube/v3/search', {
        'part': 'snippet',
        'type': 'video',
        'maxResults': '20',
        'q': q,
        'key': Settings.i.ytKey,
      }),
      search: true);

  static Future<List<YtVideo>> trending() => _get(
      Uri.https('www.googleapis.com', '/youtube/v3/videos', {
        'part': 'snippet',
        'chart': 'mostPopular',
        'maxResults': '10',
        'regionCode': 'IN',
        'key': Settings.i.ytKey,
      }),
      search: false);
}
