import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Settings extends ChangeNotifier {
  Settings._();
  static final Settings i = Settings._();
  static const qualities = ['Auto', '1080p', '720p', '480p', '360p'];

  late SharedPreferences _p;
  String quality = '720p';
  String location = 'external'; // external | internal
  String theme = 'purple'; // purple | amoled
  String ytKey = '';

  SharedPreferences get prefs => _p;

  Future<void> load() async {
    _p = await SharedPreferences.getInstance();
    quality = _p.getString('quality') ?? '720p';
    location = _p.getString('location') ?? 'external';
    theme = _p.getString('theme') ?? 'purple';
    ytKey = _p.getString('ytKey') ?? '';
  }

  Future<void> update({String? quality, String? location, String? theme, String? ytKey}) async {
    if (quality != null) {
      this.quality = quality;
      await _p.setString('quality', quality);
    }
    if (location != null) {
      this.location = location;
      await _p.setString('location', location);
    }
    if (theme != null) {
      this.theme = theme;
      await _p.setString('theme', theme);
    }
    if (ytKey != null) {
      this.ytKey = ytKey.trim();
      await _p.setString('ytKey', this.ytKey);
    }
    notifyListeners();
  }

  Future<Directory> downloadDir() async {
    Directory? base;
    if (location == 'external') {
      try {
        base = await getExternalStorageDirectory();
      } catch (_) {}
    }
    base ??= await getApplicationDocumentsDirectory();
    final d = Directory('${base.path}/VIDORA');
    if (!await d.exists()) await d.create(recursive: true);
    return d;
  }
}
