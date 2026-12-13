import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/ads/hint_ad_controller.dart';
import '../core/audio/audio_service.dart';
import '../core/audio/tts_service.dart';
import '../core/theme/app_theme.dart';
import '../features/daily/daily_notifier.dart';
import '../features/home/progress_notifier.dart';
import '../features/settings/settings_notifier.dart';
import 'routes.dart';

class TwistWordApp extends ConsumerStatefulWidget {
  const TwistWordApp({super.key});

  @override
  ConsumerState<TwistWordApp> createState() => _TwistWordAppState();
}

class _TwistWordAppState extends ConsumerState<TwistWordApp>
    with WidgetsBindingObserver {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (ref.read(hintAdControllerProvider).adShowing) {
      return;
    }
    final audio = ref.read(audioServiceProvider);
    final tts = ref.read(ttsServiceProvider);
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
      case AppLifecycleState.hidden:
      case AppLifecycleState.detached:
        unawaited(tts.stop());
        unawaited(audio.pauseMusic());
      case AppLifecycleState.resumed:
        unawaited(audio.resumeMusic());
        unawaited(ref.read(dailyNotifierProvider.notifier).syncClock());
    }
  }

  @override
  Widget build(BuildContext context) {
    final themeMode = ref.watch(
      settingsNotifierProvider.select((s) => s.themeMode),
    );
    final selectedTheme = ref.watch(
      progressNotifierProvider.select((p) => p.selectedTheme),
    );
    final router = ref.watch(routerProvider);

    return MaterialApp.router(
      title: 'TwistWord',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.lightFor(selectedTheme),
      darkTheme: AppTheme.darkFor(selectedTheme),
      themeMode: themeMode,
      routerConfig: router,
    );
  }
}
