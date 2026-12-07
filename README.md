# VIDORA (Flutter / Android)

## Build the APK
1. Install Flutter (stable) + Android SDK.
2. In this folder run:  `./setup.sh`
3. APK: `build/app/outputs/flutter-apk/app-release.apk`

For testing on a phone: `flutter run` (USB debugging on).

## What's inside
- Home, Platforms, Downloads, History, Settings (bottom navigation)
- In-app browsing of YouTube, Instagram, Facebook, TikTok, X (WebView; app-scheme redirects are blocked so nothing opens another app)
- Search: YouTube Data API (optional key in Settings) + in-app web search on every platform; recent searches, history, clear
- Download manager: direct video links (MP4 etc.) you own / are authorized to download; quality selection, % progress, speed, pause / resume / cancel
- My Downloads: in-app player, share, delete, group by date or platform
- Settings: download location, default quality, theme (Purple Dark / AMOLED), YouTube API key, storage info

## Limits (by design)
- YouTube/Instagram/Facebook/TikTok/X links are blocked from downloading (platform terms). VIDORA tells the user instead of failing silently.
- Google may block sign-in inside embedded WebViews; browsing public content works.
- Files are saved in app-specific storage (no storage permission needed).
