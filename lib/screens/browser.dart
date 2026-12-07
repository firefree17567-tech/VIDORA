import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../models.dart';
import '../services/history_service.dart';
import '../widgets/add_download_sheet.dart';
import '../widgets/common.dart';

/// Opens platform pages inside VIDORA (no redirect to other apps).
class BrowserScreen extends StatefulWidget {
  final String url;
  final Plat platform;
  const BrowserScreen({super.key, required this.url, required this.platform});
  @override
  State<BrowserScreen> createState() => _BrowserScreenState();
}

class _BrowserScreenState extends State<BrowserScreen> {
  late final WebViewController _c;
  int _progress = 0;
  String _cur = '';
  String _title = '';
  bool _back = false, _fwd = false;

  @override
  void initState() {
    super.initState();
    _cur = widget.url;
    _c = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0B0A10))
      ..setNavigationDelegate(NavigationDelegate(
        onProgress: (p) => mounted ? setState(() => _progress = p) : null,
        onPageStarted: (u) => mounted ? setState(() => _cur = u) : null,
        onPageFinished: (u) async {
          final t = await _c.getTitle() ?? '';
          final b = await _c.canGoBack();
          final f = await _c.canGoForward();
          if (!mounted) return;
          setState(() {
            _cur = u;
            _title = t;
            _back = b;
            _fwd = f;
          });
          HistoryService.i.addVisit(t, u, detectPlatform(u) == Plat.direct ? widget.platform : detectPlatform(u));
        },
        // Keep everything inside VIDORA: block app-scheme redirects (intent://, instagram:// …)
        onNavigationRequest: (r) => r.url.startsWith('http') ? NavigationDecision.navigate : NavigationDecision.prevent,
      ))
      ..loadRequest(Uri.parse(widget.url));
  }

  Future<void> _onBack() async {
    if (await _c.canGoBack()) {
      await _c.goBack();
    } else if (mounted) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = detectPlatform(_cur) == Plat.direct ? widget.platform : detectPlatform(_cur);
    return PopScope(
      canPop: false,
      onPopInvoked: (didPop) {
        if (!didPop) _onBack();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(icon: const Icon(Icons.close_rounded), onPressed: () => Navigator.of(context).pop()),
          titleSpacing: 0,
          title: Row(children: [
            Icon(p.icon, color: p.color, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(_title.isEmpty ? p.label : _title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                Text(Uri.tryParse(_cur)?.host ?? '', maxLines: 1, overflow: TextOverflow.ellipsis, style: Theme.of(context).textTheme.bodySmall),
              ]),
            ),
          ]),
          actions: [
            IconButton(icon: const Icon(Icons.refresh_rounded), onPressed: () => _c.reload()),
            IconButton(icon: const Icon(Icons.download_rounded), tooltip: 'Download', onPressed: () => showAddDownloadSheet(context, url: _cur)),
          ],
          bottom: PreferredSize(
            preferredSize: const Size.fromHeight(3),
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: _progress < 100 ? 1 : 0,
              child: LinearProgressIndicator(value: _progress / 100, minHeight: 3, backgroundColor: Colors.transparent),
            ),
          ),
        ),
        body: WebViewWidget(controller: _c),
        bottomNavigationBar: BottomAppBar(
          color: Theme.of(context).colorScheme.surface,
          height: 56,
          padding: EdgeInsets.zero,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
            IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20), onPressed: _back ? () => _c.goBack() : null),
            IconButton(icon: const Icon(Icons.arrow_forward_ios_rounded, size: 20), onPressed: _fwd ? () => _c.goForward() : null),
            IconButton(icon: const Icon(Icons.home_rounded), onPressed: () => _c.loadRequest(Uri.parse(widget.platform.home))),
            IconButton(
              icon: const Icon(Icons.history_rounded),
              onPressed: () {
                Navigator.of(context).pop();
                navIndex.value = 3;
              },
            ),
          ]),
        ),
      ),
    );
  }
}
