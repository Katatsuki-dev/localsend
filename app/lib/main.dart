import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:localsend_app/config/glass.dart';
import 'package:localsend_app/config/init.dart';
import 'package:localsend_app/config/init_error.dart';
import 'package:localsend_app/config/theme.dart';
import 'package:localsend_app/gen/strings.g.dart';
import 'package:localsend_app/model/persistence/color_mode.dart';
import 'package:localsend_app/pages/home_page.dart';
import 'package:localsend_app/provider/local_ip_provider.dart';
import 'package:localsend_app/provider/network/server/server_provider.dart';
import 'package:localsend_app/provider/settings_provider.dart';
import 'package:localsend_app/provider/tv_provider.dart';
import 'package:localsend_app/util/native/platform_check.dart';
import 'package:localsend_app/util/ui/dynamic_colors.dart';
import 'package:localsend_app/widget/glass/glass_backdrop.dart';
import 'package:localsend_app/widget/watcher/life_cycle_watcher.dart';
import 'package:localsend_app/widget/watcher/shortcut_watcher.dart';
import 'package:localsend_app/widget/watcher/tray_watcher.dart';
import 'package:localsend_app/widget/watcher/window_brightness_watcher.dart';
import 'package:localsend_app/widget/watcher/window_watcher.dart';
import 'package:localsend_isolates/isolate.dart';
import 'package:refena_flutter/addons.dart';
import 'package:refena_flutter/refena_flutter.dart';
import 'package:routerino/routerino.dart';
import 'package:system_date_time_format/system_date_time_format.dart';

Future<void> main(List<String> args) async {
  // Paint the stage before anything is loaded. [preInit] loads the Rust library,
  // spawns the isolates and reads the persisted settings, and none of that needs
  // to be done before the first frame: while it runs the window used to show the
  // launch colour and then a white frame. The launch window is the same
  // `#05060A` (see android/app/src/main/res/.../launch_background.xml), so the
  // hand-off is invisible; this root widget is replaced by the real app below.
  WidgetsFlutterBinding.ensureInitialized();
  // Registers the liquid-glass shader assets before the first pane is built.
  // On Android the library deliberately skips eager shader preloading (Impeller
  // compiles lazily and eager preload stalls frames on some GLES drivers), so
  // this returns quickly and does not delay the splash below.
  await LiquidGlassWidgets.initialize();
  runApp(const _BootSplash());

  final RefenaContainer container;
  try {
    container = await preInit(args);
  } catch (e, stackTrace) {
    showInitErrorApp(
      error: e,
      stackTrace: stackTrace,
    );
    return;
  }

  runApp(
    // One global glass theme for the whole app. Pinned to dark: the stage in
    // config/glass.dart is always dark, and the library resolves its light/dark
    // optics from the Material theme, which this widget sits above.
    LiquidGlassWidgets.wrap(
      theme: const GlassThemeData.ios26(brightness: Brightness.dark),
      child: RefenaScope.withContainer(
        container: container,
        child: SDTFScope(
          child: TranslationProvider(
            child: const LocalSendApp(),
          ),
        ),
      ),
    ),
  );
}

class LocalSendApp extends StatelessWidget {
  const LocalSendApp();

  @override
  Widget build(BuildContext context) {
    final ref = context.ref;
    final (themeMode, colorMode, customColor) = ref.watch(
      settingsProvider.select((settings) => (settings.theme, settings.colorMode, settings.customColor)),
    );
    final dynamicColors = ref.watch(dynamicColorsProvider);
    final isTv = ref.watch(tvProvider);
    return TrayWatcher(
      child: WindowWatcher(
        child: LifeCycleWatcher(
          onChangedState: (AppLifecycleState state) {
            switch (state) {
              case AppLifecycleState.resumed:
                ref.redux(localIpProvider).dispatch(InitLocalIpAction());
                if (checkPlatform([TargetPlatform.iOS, TargetPlatform.android])) {
                  // The OS may have invalidated the sockets of the suspended app without any error ever reaching the accept loop.
                  // ignore: discarded_futures
                  ref.notifier(serverProvider).ensureRunning();
                }
                if (checkPlatform([TargetPlatform.iOS])) {
                  // The multicast sockets die the same silent way but cannot be probed, so always rebind them.
                  ref.redux(parentIsolateProvider).dispatch(IsolateDiscoveryRestartAction());
                }
                break;
              case AppLifecycleState.detached:
                // The main isolate is only exited when all child isolates are exited.
                // https://github.com/localsend/localsend/issues/1568
                ref.redux(parentIsolateProvider).dispatch(IsolateDisposeAction());
                break;
              default:
                break;
            }
          },
          child: ShortcutWatcher(
            child: MaterialApp(
              title: t.appName,
              locale: TranslationProvider.of(context).flutterLocale,
              supportedLocales: AppLocaleUtils.supportedLocales,
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              debugShowCheckedModeBanner: false,
              theme: getTheme(colorMode, customColor, Brightness.light, dynamicColors, isTv: isTv),
              darkTheme: getTheme(colorMode, customColor, Brightness.dark, dynamicColors, isTv: isTv),
              themeMode: colorMode == ColorMode.oled ? ThemeMode.dark : themeMode,
              // One stage for the whole app, not just the home page: every
              // pushed route (progress, receive, settings sub pages, web share)
              // sits on the same aurora and grid, so their panes have something
              // to refract instead of flat black.
              builder: (context, child) => GlassBackdrop(child: WindowBrightnessWatcher(child: child!)),
              navigatorKey: context.read(navigationProvider).key,
              home: RouterinoHome(
                builder: () => const HomePage(
                  initialTab: HomeTab.receive,
                  appStart: true,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Shown between `runApp` and the first frame of [LocalSendApp].
///
/// Deliberately dependency-free — no theme, no localisation, no providers — so it
/// can be built while [preInit] is still running. Its only job is to be dark and
/// to prove the app is alive.
class _BootSplash extends StatelessWidget {
  const _BootSplash();

  @override
  Widget build(BuildContext context) {
    return const ColoredBox(
      color: Glass.stage,
      child: Center(
        child: Directionality(
          textDirection: TextDirection.ltr,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                width: 76,
                height: 76,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(colors: [Glass.aurora, Glass.auroraAlt]),
                    borderRadius: BorderRadius.all(Radius.circular(22)),
                  ),
                  child: Icon(Icons.arrow_upward_rounded, size: 40, color: Colors.white),
                ),
              ),
              SizedBox(height: 18),
              Text(
                'LocalSend',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Glass.ink, letterSpacing: 0.4),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
