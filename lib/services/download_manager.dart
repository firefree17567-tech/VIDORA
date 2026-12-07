import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../models.dart';
import 'settings_service.dart';

/// Downloads direct video files (e.g. MP4) that the user is authorized to
/// download. Supports pause / resume (HTTP Range) and cancel.
class DownloadManager extends ChangeNotifier {
  DownloadManager._();
  static final DownloadManager i = DownloadManager._();

  static const maxParallel = 2;
  final List<DownloadItem> items = [];
  final Map<String, CancelToken> _tokens = {};
  final Dio _dio = Dio(BaseOptions(connectTimeout: const Duration(seconds: 20)));
  DateTime _lastNotify = DateTime.fromMillisecondsSinceEpoch(0);

  List<DownloadItem> get active => items.where((e) => e.status != DStatus.completed).toList();
  List<DownloadItem> get completed => items.where((e) => e.status == DStatus.completed).toList();
  int get runningCount =>
      items.where((e) => e.status == DStatus.downloading || e.status == DStatus.queued).length;

  Future<void> load() async {
    try {
      final raw = Settings.i.prefs.getString('downloads');
      if (raw != null) {
        for (final e in (jsonDecode(raw) as List)) {
          final it = DownloadItem.fromJson(e);
          if (it.status == DStatus.downloading || it.status == DStatus.queued) {
            it.status = DStatus.paused; // app was closed mid-download
          }
          items.add(it);
        }
      }
    } catch (_) {}
  }

  Future<void> _save() => Settings.i.prefs
      .setString('downloads', jsonEncode(items.map((e) => e.toJson()).toList()));

  String _ext(String url) {
    final p = Uri.tryParse(url)?.path.toLowerCase() ?? '';
    for (final e in ['mp4', 'm4v', 'mov', 'webm', 'mkv']) {
      if (p.endsWith('.$e')) return e;
    }
    return 'mp4';
  }

  Future<DownloadItem> add({required String title, required String url, required String quality}) async {
    final dir = await Settings.i.downloadDir();
    final id = DateTime.now().microsecondsSinceEpoch.toString();
    var safe = title.replaceAll(RegExp(r'[^\w\- ]'), '').trim().replaceAll(' ', '_');
    if (safe.isEmpty) safe = 'video';
    if (safe.length > 60) safe = safe.substring(0, 60);
    final it = DownloadItem(
      id: id,
      title: title,
      url: url,
      quality: quality,
      path: '${dir.path}/${safe}_$id.${_ext(url)}',
      platform: detectPlatform(url),
      host: Uri.tryParse(url)?.host ?? 'unknown',
      createdAt: DateTime.now(),
    );
    items.insert(0, it);
    await _save();
    start(it);
    return it;
  }

  void start(DownloadItem it) {
    it.status = DStatus.queued;
    it.error = null;
    notifyListeners();
    _pump();
  }

  void _pump() {
    for (final it in items.where((e) => e.status == DStatus.queued).toList()) {
      if (items.where((e) => e.status == DStatus.downloading).length >= maxParallel) break;
      _run(it);
    }
  }

  void pause(DownloadItem it) {
    if (it.status == DStatus.downloading) {
      it.status = DStatus.paused;
      _tokens[it.id]?.cancel('paused');
    } else if (it.status == DStatus.queued) {
      it.status = DStatus.paused;
    }
    _save();
    notifyListeners();
  }

  Future<void> cancel(DownloadItem it) async {
    items.remove(it);
    _tokens[it.id]?.cancel('canceled');
    await Future.delayed(const Duration(milliseconds: 150));
    try {
      final f = File(it.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    await _save();
    notifyListeners();
  }

  Future<void> deleteSaved(DownloadItem it) async {
    items.remove(it);
    try {
      final f = File(it.path);
      if (await f.exists()) await f.delete();
    } catch (_) {}
    await _save();
    notifyListeners();
  }

  void _tick(DownloadItem it) {
    final now = DateTime.now();
    if (now.difference(_lastNotify).inMilliseconds >= 250) {
      _lastNotify = now;
      notifyListeners();
    }
  }

  Future<void> _run(DownloadItem it) async {
    it.status = DStatus.downloading;
    it.error = null;
    notifyListeners();
    final token = CancelToken();
    _tokens[it.id] = token;
    IOSink? sink;
    try {
      final file = File(it.path);
      await file.parent.create(recursive: true);
      var start = await file.exists() ? await file.length() : 0;
      final resp = await _dio.get<ResponseBody>(
        it.url,
        cancelToken: token,
        options: Options(
          responseType: ResponseType.stream,
          headers: start > 0 ? {'range': 'bytes=$start-'} : null,
          validateStatus: (s) => s != null && (s < 400 || s == 416),
        ),
      );
      final code = resp.statusCode ?? 0;
      if (code == 416 && start > 0) {
        it.total = start;
        it.received = start;
        it.status = DStatus.completed;
        return;
      }
      final type = (resp.headers.value('content-type') ?? '').toLowerCase();
      if (type.startsWith('text/') || type.contains('html')) {
        token.cancel('not-video');
        throw 'This link opens a web page, not a direct video file.';
      }
      if (start > 0 && code != 206) start = 0; // server ignored Range → restart
      final len = int.tryParse(resp.headers.value('content-length') ?? '') ?? 0;
      it.total = len > 0 ? len + start : 0;
      sink = file.openWrite(mode: start > 0 ? FileMode.append : FileMode.write);
      var got = start;
      var markBytes = got;
      var markTime = DateTime.now();
      await for (final chunk in resp.data!.stream) {
        sink.add(chunk);
        got += chunk.length;
        it.received = got;
        final ms = DateTime.now().difference(markTime).inMilliseconds;
        if (ms >= 700) {
          it.speed = (got - markBytes) / (ms / 1000);
          markBytes = got;
          markTime = DateTime.now();
        }
        _tick(it);
      }
      await sink.flush();
      await sink.close();
      sink = null;
      it.total = got;
      it.received = got;
      it.status = DStatus.completed;
    } on DioException catch (e) {
      if (!CancelToken.isCancel(e) && it.status == DStatus.downloading) {
        it.status = DStatus.failed;
        it.error = _msg(e);
      }
    } catch (e) {
      if (it.status == DStatus.downloading) {
        it.status = DStatus.failed;
        it.error = e.toString();
      }
    } finally {
      try {
        await sink?.close();
      } catch (_) {}
      _tokens.remove(it.id);
      it.speed = 0;
      await _save();
      notifyListeners();
      _pump();
    }
  }

  String _msg(DioException e) {
    switch (e.type) {
      case DioExceptionType.connectionTimeout:
        return 'Connection timed out.';
      case DioExceptionType.connectionError:
        return 'No internet connection.';
      case DioExceptionType.badResponse:
        final c = e.response?.statusCode;
        return 'Server refused the download ($c). The link may have expired or may need sign-in.';
      default:
        return e.message ?? 'Download failed.';
    }
  }
}
