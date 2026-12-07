import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'screens/downloads.dart';
import 'screens/history.dart';
import 'screens/home.dart';
import 'screens/platforms.dart';
import 'screens/settings.dart';
import 'services/download_manager.dart';
import 'services/history_service.dart';
import 'services/settings_service.dart';
import 'theme.dart';
import 'widgets/common.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp, DeviceOrientation.landscapeLeft, DeviceOrientation.landscapeRight]);
  await Settings.i.load();
  await HistoryService.i.load();
  await DownloadManager.i.load();
  runApp(const VidoraApp());
}

class VidoraApp extends StatelessWidget {
  const VidoraApp({super.key});
  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: Settings.i,
      builder: (_, __) {
        SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
          statusBarColor: Colors.transparent,
          statusBarIconBrightness: Brightness.light,
          systemNavigationBarColor: Color(0xFF17141F),
        ));
        return MaterialApp(
          title: 'VIDORA',
          debugShowCheckedModeBanner: false,
          theme: buildTheme(Settings.i.theme),
          home: const Shell(),
        );
      },
    );
  }
}

class Shell extends StatelessWidget {
  const Shell({super.key});

  static const _pages = <Widget>[HomeScreen(), PlatformsScreen(), DownloadsScreen(), HistoryScreen(), SettingsScreen()];

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<int>(
      valueListenable: navIndex,
      builder: (_, i, __) => PopScope(
        canPop: i == 0,
        onPopInvoked: (didPop) {
          if (!didPop) navIndex.value = 0;
        },
        child: Scaffold(
          body: AnimatedSwitcher(
            duration: const Duration(milliseconds: 260),
            switchInCurve: Curves.easeOut,
            transitionBuilder: (c, a) => FadeTransition(
              opacity: a,
              child: SlideTransition(position: Tween(begin: const Offset(0.02, 0), end: Offset.zero).animate(a), child: c),
            ),
            child: KeyedSubtree(key: ValueKey(i), child: _pages[i]),
          ),
          bottomNavigationBar: ListenableBuilder(
            listenable: DownloadManager.i,
            builder: (_, __) {
              final n = DownloadManager.i.runningCount;
              return NavigationBar(
                selectedIndex: i,
                onDestinationSelected: (v) => navIndex.value = v,
                destinations: [
                  const NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home_rounded, color: kPurpleLight), label: 'Home'),
                  const NavigationDestination(icon: Icon(Icons.grid_view_outlined), selectedIcon: Icon(Icons.grid_view_rounded, color: kPurpleLight), label: 'Platforms'),
                  NavigationDestination(
                    icon: Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.download_outlined)),
                    selectedIcon: Badge(isLabelVisible: n > 0, label: Text('$n'), child: const Icon(Icons.download_rounded, color: kPurpleLight)),
                    label: 'Downloads',
                  ),
                  const NavigationDestination(icon: Icon(Icons.history_outlined), selectedIcon: Icon(Icons.history_rounded, color: kPurpleLight), label: 'History'),
                  const NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings_rounded, color: kPurpleLight), label: 'Settings'),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
