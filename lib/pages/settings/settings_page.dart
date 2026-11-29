library pica_settings;

import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:file_picker_ohos/file_picker_ohos.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_displaymode/flutter_displaymode.dart';
import 'package:flutter_reorderable_grid_view/widgets/reorderable_builder.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pica_comic/base.dart';
import 'package:pica_comic/foundation/comic_source/built_in/picacg.dart';
import 'package:pica_comic/foundation/app_page_route.dart';
import 'package:pica_comic/foundation/js_engine.dart';
import 'package:pica_comic/foundation/comic_source/built_in/jm.dart';
import 'package:pica_comic/foundation/log.dart';
import 'package:pica_comic/foundation/image_enhance_shader.dart';
import 'package:pica_comic/pages/settings/image_enhance_preview.dart';
import 'package:pica_comic/foundation/cache_manager.dart';
import 'package:pica_comic/foundation/ui_mode.dart';
import 'package:pica_comic/main.dart';
import 'package:pica_comic/network/app_dio.dart';
import 'package:pica_comic/pages/about/about_page.dart';
import 'package:pica_comic/pages/guide_page.dart';
import 'package:pica_comic/pages/disclaimer.dart';
import 'package:pica_comic/components/components.dart' as components;
import 'package:pica_comic/components/components.dart' hide Select;
import 'package:pica_comic/utils/extensions.dart';
import 'package:pica_comic/utils/app_url_launcher.dart';
import 'package:pica_comic/utils/io_tools.dart';
import '../../foundation/comic_source/comic_source.dart';
import '../../foundation/app.dart';
import '../../foundation/local_favorites.dart';
import '../../foundation/platform_utils.dart';
import '../../network/cookie_jar.dart';
import '../../network/download.dart';
import '../../network/eh_network/eh_main_network.dart';
import '../../network/http_client.dart';
import '../../network/http_proxy.dart';
import '../../network/jm_network/jm_network.dart';
import '../../network/nhentai_network/nhentai_main_network.dart';
import '../../network/update.dart';
import 'package:pica_comic/pages/settings/app_updater.dart';
import 'package:pica_comic/pages/settings/app_updater_history.dart';
import '../../network/webdav.dart';
import '../../utils/background_service.dart';
import '../../utils/io.dart';
import '../welcome_page.dart';
import '../logs_page.dart';
import 'package:pica_comic/utils/translations.dart';
import 'package:pica_comic/utils/font_manager.dart';
import 'package:pica_comic/pages/settings/font_management_page.dart';
import 'package:pica_comic/pages/settings/file_manager_page.dart';
import 'user_comments_page.dart';
import 'pikacg_leavemsg_page.dart';
import 'package:fluent_ui/fluent_ui.dart' as fluent;
import 'package:uuid/uuid.dart';
import 'package:pica_comic/foundation/image_translation/llm_translator.dart';
import 'package:pica_comic/foundation/image_translation/pre_translation_tasks.dart';
import 'package:pica_comic/foundation/image_translation/script_translator.dart';
import 'package:pica_comic/foundation/image_translation/translation_config.dart';
import 'package:pica_comic/foundation/image_translation/translation_models.dart';
import 'package:pica_comic/foundation/image_translation/translation_performance_config.dart';
import 'package:pica_comic/foundation/image_translation/translation_service.dart';
import 'package:pica_comic/foundation/image_translation/translation_sources.dart';
import 'package:pica_comic/foundation/image_translation/translation_targets.dart';
import 'package:pica_comic/foundation/image_translation/translation_worker.dart';

part "reading_settings.dart";
part "picacg_settings.dart";
part "network_setting.dart";
part "multi_pages_filter.dart";
part "local_favorite_settings.dart";
part "jm_settings.dart";
part "hi_settings.dart";
part "ht_settings.dart";
part "explore_settings.dart";
part "eh_settings.dart";
part "nh_settings.dart";
part "comic_source_settings.dart";
part "blocking_keyword_page.dart";
part "app_settings.dart";
part 'components.dart';
part 'debug.dart';
part 'chapter_comments_manager_page.dart';
part 'comic_comments_manager_page.dart';
part 'translation_models_settings.dart';
part 'llm_providers_settings.dart';
part 'translation_script_settings.dart';
part 'translation_prompt_settings.dart';
part 'translation_languages_settings.dart';
part 'ai_translation_settings.dart';
part 'about.dart';
part 'settings_search.dart';

Future<void> _launchGroup() async {
  try {
    final response = await logDio().get<String>(kGroupUrl);
    final groupUrl = response.data?.trim();
    if (groupUrl == null || groupUrl.isEmpty) {
      throw const FormatException("Group URL is empty");
    }
    await AppUrlLauncher.launchExternalUrl(groupUrl);
  } catch (e) {
    showToast(message: "${"获取群聊地址失败".tl}: $e");
  }
}

const categories = <String>[
  "浏览",
  "漫画源",
  "阅读",
  "AI 翻译",
  "图片处理 / 增强",
  "外观",
  "本地收藏",
  "APP",
  "网络",
  "关于与帮助",
  "历史版本",
  "文件管理器",
  "Debug",
];

const icons = <IconData>[
  Icons.explore,
  Icons.source,
  Icons.book,
  Icons.translate,
  Icons.auto_fix_high,
  Icons.color_lens,
  Icons.collections_bookmark_rounded,
  Icons.apps,
  Icons.public,
  Icons.info,
  Icons.history,
  Icons.folder_open,
  Icons.bug_report,
];

class SettingsPage extends StatefulWidget {
  static void open([int initialPage = -1, VoidCallback? onPop]) {
    App.globalTo(() => SettingsPage(initialPage: initialPage, onPop: onPop));
  }

  const SettingsPage({this.initialPage = -1, this.onPop, super.key});

  final int initialPage;
  final VoidCallback? onPop;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> implements PopEntry {
  static const int _aiTranslationPageIndex = 3;
  static const int _imageEnhancePageIndex = 4;
  static const int _aboutPageIndex = 9;
  static const int _appUpdaterHistoryIndex = 10;
  static const int _fileManagerIndex = 11;
  static const int _debugPageIndex = 12;

  int currentPage = -1;

  final _settingsNavigators = <String, GlobalKey<NavigatorState>>{};

  Widget _secondarySettingsNavigation(
    String destination,
    WidgetBuilder builder,
  ) {
    final navigatorKey = _settingsNavigators.putIfAbsent(
      destination,
      GlobalKey<NavigatorState>.new,
    );
    void onEscape() {
      final navigator = navigatorKey.currentState;
      if (navigator?.canPop() == true) {
        navigator!.maybePop();
        return;
      }
      // Keep the previous top-level Escape behaviour on the initial settings
      // page, but never bypass a secondary page when one is open.
      final globalNavigator = App.navigatorKey.currentState;
      if (globalNavigator?.canPop() == true) {
        globalNavigator!.maybePop();
      } else {
        App.mainNavigatorKey?.currentState?.maybePop();
      }
    }

    return Shortcuts(
      shortcuts: {
        const SingleActivator(LogicalKeyboardKey.escape):
            VoidCallbackIntent(onEscape),
      },
      child: NavigatorPopHandler(
        enabled: App.isDesktop,
        onPopWithResult: (_) => navigatorKey.currentState?.maybePop(),
        child: RouteDisplayInsets(
          padding: EdgeInsets.zero,
          child: Navigator(
            key: navigatorKey,
            onGenerateRoute: (_) => PageRouteBuilder(
              pageBuilder: (context, animation, secondaryAnimation) =>
                  builder(context),
              transitionDuration: Duration.zero,
              reverseTransitionDuration: Duration.zero,
            ),
          ),
        ),
      ),
    );
  }

  ColorScheme get colors => Theme.of(context).colorScheme;

  bool get enableTwoViews => !UiMode.m1(context);

  bool get enableLiquidGlassSettingsUi =>
      appdata.settings.length > 103 && appdata.settings[103] == "1";

  final _categoryDescriptions = <String>[
    "漫画列表、内容源与筛选",
    "管理漫画源插件",
    "页面布局、手势与阅读显示",
    "翻译服务、语言与模型",
    "图片增强、锐化与色彩调整",
    "主题、语言与界面",
    "收藏文件夹与本地内容",
    "应用设置与数据管理",
    "代理与网络连接",
    "版本、更新与帮助",
    "查看历史版本更新",
    "本地文件管理",
    "日志与调试工具",
  ];

  final _clusters = <(String, List<int>)>[
    ("浏览", [0, 1, 2, 3, 4]),
    ("外观与数据", [5, 6, 7, 8]),
    ("更多", [9, 10, 11, 12]),
  ];

  final _searchController = TextEditingController();
  String _searchQuery = '';

  double offset = 0;

  late final HorizontalDragGestureRecognizer gestureRecognizer;

  ModalRoute? _route;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final ModalRoute<dynamic>? nextRoute = ModalRoute.of(context);
    if (nextRoute != _route) {
      _route?.unregisterPopEntry(this);
      _route = nextRoute;
      _route?.registerPopEntry(this);
    }
  }

  @override
  void initState() {
    currentPage = widget.initialPage;
    gestureRecognizer = HorizontalDragGestureRecognizer(debugOwner: this)
      ..onUpdate = ((details) => setState(() => offset += details.delta.dx))
      ..onEnd = (details) async {
        if (details.velocity.pixelsPerSecond.dx.abs() > 1 &&
            details.velocity.pixelsPerSecond.dx >= 0) {
          setState(() {
            Future.delayed(const Duration(milliseconds: 300), () => offset = 0);
            currentPage = -1;
          });
        } else if (offset > MediaQuery.of(context).size.width / 2) {
          setState(() {
            Future.delayed(const Duration(milliseconds: 300), () => offset = 0);
            currentPage = -1;
          });
        } else {
          int i = 10;
          while (offset != 0) {
            setState(() {
              offset -= i;
              i *= 10;
              if (offset < 0) {
                offset = 0;
              }
            });
            await Future.delayed(const Duration(milliseconds: 10));
          }
        }
      }
      ..onCancel = () async {
        int i = 10;
        while (offset != 0) {
          setState(() {
            offset -= i;
            i *= 10;
            if (offset < 0) {
              offset = 0;
            }
          });
          await Future.delayed(const Duration(milliseconds: 10));
        }
      };
    super.initState();
  }

  @override
  dispose() {
    _searchController.dispose();
    super.dispose();
    gestureRecognizer.dispose();
    App.temporaryDisablePopGesture = false;
    _route?.unregisterPopEntry(this);
  }

  @override
  Widget build(BuildContext context) {
    if (currentPage != -1 && !enableTwoViews) {
      canPop.value = false;
      App.temporaryDisablePopGesture = true;
    } else {
      canPop.value = true;
      App.temporaryDisablePopGesture = false;
    }
    if (App.isFluent) {
      return buildFluent(context);
    }
    return Material(
      child: buildBody(),
    );
  }

  Widget buildFluent(BuildContext context) {
    if (UiMode.m1(context)) {
      if (currentPage == -1) {
        return fluent.ScaffoldPage(
          header: fluent.PageHeader(
            leading: fluent.IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () => Navigator.of(context).pop(),
            ),
            title: Text("设置".tl),
          ),
          content: ListView.builder(
            itemCount: categories.length,
            itemBuilder: (context, index) {
              return fluent.ListTile(
                leading: Icon(icons[index]),
                title: Text(categories[index].tl),
                trailing: const Icon(Icons.arrow_right),
                onPressed: () => setState(() => currentPage = index),
              );
            },
          ),
        );
      } else {
        return fluent.ScaffoldPage(
          header: fluent.PageHeader(
            leading: fluent.IconButton(
              icon: const Icon(Icons.arrow_back),
              onPressed: () {
                setState(() {
                  currentPage = -1;
                });
              },
            ),
            title: Text(categories[currentPage].tl),
          ),
          content: _buildFluentPane(currentPage),
        );
      }
    }
    return fluent.NavigationView(
      pane: fluent.NavigationPane(
        selected: currentPage == -1 ? 0 : currentPage,
        onChanged: (i) => setState(() => currentPage = i),
        displayMode: fluent.PaneDisplayMode.open,
        items: List.generate(categories.length, (index) {
          return fluent.PaneItem(
            icon: Icon(icons[index]),
            title: Text(categories[index].tl),
            body: _buildFluentPane(index),
          );
        }),
      ),
    );
  }

  /// Fluent 模式的面板包装: 完整 Scaffold 页面 (漫画源/文件管理器) 不能放入
  /// scrollable (ListView 给子项无界高度, 会导致 infinite size 崩溃),
  /// 需改用有界约束的 ScaffoldPage.content
  Widget _buildFluentPane(int index) => _secondarySettingsNavigation(
    'fluent-$index',
    (context) {
      final content = buildFluentRight(index, context);
      if (index == 1 || index == _fileManagerIndex) {
        return fluent.ScaffoldPage(content: content);
      }
      return fluent.ScaffoldPage.scrollable(children: [content]);
    },
  );

  Widget buildFluentRight(int index, BuildContext context) {
    switch (index) {
      case 0:
        return buildExploreSettings(context, false);
      case 1:
        return const ComicSourceSettings(showHeader: false);
      case 2:
        return const ReadingSettings(false);
      case _debugPageIndex:
        return const DebugPage();
      case _aiTranslationPageIndex:
        return const AiTranslationSettingsPage(embedded: true);
      case _imageEnhancePageIndex:
        return const ImageEnhanceSettings();
      case 5:
        return buildFluentAppearanceSettings(context);
      case 6:
        return const LocalFavoritesSettings();
      case 7:
        return buildFluentAppSettings(context);
      case 8:
        return const NetworkSettings();
      case _aboutPageIndex:
        return buildFluentAbout();
      case _appUpdaterHistoryIndex:
        return const AppUpdaterHistoryPage(embedded: true);
      case _fileManagerIndex:
        return const FileManagerPage();
      default:
        return const SizedBox();
    }
  }

  Widget buildFluentAppSettings(BuildContext context) {
    return Column(
      children: [
        fluent.ListTile(
          title: Text("数据".tl),
          leading: const Icon(Icons.storage),
        ),
        fluent.ListTile(
          title: Text("本地漫画的存储路径".tl),
          subtitle: Text(DownloadManager().path ?? "", softWrap: false),
          trailing: fluent.IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () {
              Clipboard.setData(
                  ClipboardData(text: DownloadManager().path ?? ""));
              context.showMessage(message: "路径已复制到剪贴板".tl);
            },
          ),
        ),
        if (App.isDesktop || App.isAndroid)
          fluent.ListTile(
            title: Text("设置下载目录".tl),
            onPressed: () => setDownloadFolder(),
            trailing: fluent.Button(
              onPressed: () => setDownloadFolder(),
              child: Text('设置'.tl),
            ),
          ),
        fluent.ListTile(
          title: Text("缓存大小".tl),
          subtitle: Text(bytesToReadableString(CacheManager().currentSize)),
        ),
        fluent.ListTile(
          title: Text("清除缓存".tl),
          onPressed: () async {
            var loadingDialog = showLoadingDialog(
              context,
              barrierDismissible: false,
              allowCancel: false,
            );
            await CacheManager().clear();
            loadingDialog.close();
            context.showMessage(message: "Cache cleared".tl);
            setState(() {});
          },
          trailing: fluent.Button(
            onPressed: () async {
              var loadingDialog = showLoadingDialog(
                context,
                barrierDismissible: false,
                allowCancel: false,
              );
              await CacheManager().clear();
              loadingDialog.close();
              context.showMessage(message: "Cache cleared".tl);
              setState(() {});
            },
            child: Text("清除".tl),
          ),
        ),
        fluent.ListTile(
            title: Text("缓存限制".tl),
            subtitle:
                Text('${bytesLengthToReadableSize(CacheManager().limitSize)}'),
            onPressed: setCacheLimit,
            trailing: fluent.Button(
              onPressed: setCacheLimit,
              child: Text('设置'.tl),
            )),
        fluent.ListTile(
          title: Text("删除所有数据".tl),
          onPressed: () => clearUserData(context),
          trailing: fluent.Button(
            onPressed: () => clearUserData(context),
            child: Text('删除'.tl),
          ),
        ),
        fluent.ListTile(
          title: Text("导出用户数据".tl),
          onPressed: () => exportDataSetting(context),
          trailing: fluent.Button(
            onPressed: () => exportDataSetting(context),
            child: Text('导出'.tl),
          ),
        ),
        fluent.ListTile(
          title: Text("导入用户数据".tl),
          onPressed: () => importDataSetting(context),
          trailing: fluent.Button(
            onPressed: () => importDataSetting(context),
            child: Text('导入'.tl),
          ),
        ),
        fluent.ListTile(
          title: Text("数据同步".tl),
          onPressed: () => syncDataSettings(context),
          trailing: fluent.Button(
            onPressed: () => syncDataSettings(context),
            child: Text('同步'.tl),
          ),
        ),
        fluent.ListTile(
          title: Text("用户".tl),
          leading: const Icon(Icons.person_outline),
        ),
        fluent.ListTile(
          title: Text("语言".tl),
          trailing: fluent.ComboBox<int>(
            value: ["", "cn", "tw", "en"].indexOf(appdata.settings[50]),
            items: const [
              fluent.ComboBoxItem(value: 0, child: Text("System")),
              fluent.ComboBoxItem(value: 1, child: Text("中文(简体)")),
              fluent.ComboBoxItem(value: 2, child: Text("中文(繁體)")),
              fluent.ComboBoxItem(value: 3, child: Text("English")),
            ],
            onChanged: (value) {
              if (value == null) return;
              appdata.settings[50] = ["", "cn", "tw", "en"][value];
              appdata.updateSettings();
              MyApp.updater?.call();
            },
            placeholder: const Text("Select"),
          ),
        ),
        fluent.ListTile(
          title: Text("需要身份验证".tl),
          subtitle: Text("如果系统中未设置任何认证方法请勿开启".tl),
          trailing: fluent.ToggleSwitch(
            checked: appdata.settings[13] == "1",
            onChanged: (b) {
              setState(() {
                appdata.settings[13] = b ? "1" : "0";
              });
              appdata.updateSettings();
            },
          ),
        ),
      ],
    );
  }

  Widget buildFluentAbout() {
    return Column(
      children: [
        SizedBox(
          height: 130,
          width: double.infinity,
          child: Center(
            child: Container(
              width: 156,
              height: 156,
              decoration:
                  BoxDecoration(borderRadius: BorderRadius.circular(20)),
              child: const Image(
                image: AssetImage("images/app_icon_no_bg.png"),
                filterQuality: FilterQuality.medium,
              ),
            ),
          ),
        ),
        const Text(
          "V$appVersion",
          style: TextStyle(fontSize: 16),
        ),
        Text("Pica Comic是一个免费的开源漫画阅读应用。".tl),
        const SizedBox(
          height: 16,
        ),
        fluent.ListTile(
          title: Text("检查更新".tl),
          trailing: fluent.Button(
            child: Text("检查".tl),
            onPressed: () => findUpdate(context),
          ),
        ),
        fluent.ListTile(
          title: Text("启动时检查更新".tl),
          trailing: fluent.ToggleSwitch(
            checked: appdata.settings[2] == "1",
            onChanged: (value) {
              appdata.settings[2] = value ? "1" : "0";
              appdata.updateSettings();
              setState(() {});
            },
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.code),
          title: Text("项目地址".tl),
          onPressed: () => AppUrlLauncher.launchExternalUrl(kProjectRepoUrl),
          trailing: const Icon(Icons.open_in_new),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.comment_outlined),
          title: Text("问题反馈 (Github)".tl),
          onPressed: () => AppUrlLauncher.launchExternalUrl(kProjectIssuesUrl),
          trailing: const Icon(Icons.open_in_new),
        ),
         fluent.ListTile(
           leading: const Icon(Icons.telegram),
           title: Text("加入群组群聊".tl),
           onPressed: _launchGroup,
           trailing: const Icon(Icons.open_in_new),
         ),
      ],
    );
  }

  Widget buildBody() {
    if (enableLiquidGlassSettingsUi) {
      return buildGlassBody();
    }
    if (enableTwoViews) {
      return Row(
        children: [
          SizedBox(
            width: 280,
            height: double.infinity,
            child: buildLeft(),
          ),
          Container(
            height: double.infinity,
            decoration: BoxDecoration(
              border: Border(
                left: BorderSide(
                  color: context.colorScheme.outlineVariant,
                  width: 0.6,
                ),
              ),
            ),
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              transitionBuilder: (child, animation) {
                return LayoutBuilder(
                  builder: (context, constrains) {
                    return AnimatedBuilder(
                      animation: animation,
                      builder: (context, _) {
                        var width = constrains.maxWidth;
                        var value = animation.isForwardOrCompleted
                            ? 1 - animation.value
                            : 1;
                        var left = width * value;
                        return Stack(
                          children: [
                            Positioned(
                              top: 0,
                              bottom: 0,
                              left: left,
                              width: width,
                              child: child,
                            ),
                          ],
                        );
                      },
                    );
                  },
                );
              },
              child: buildRight(),
            ),
          )
        ],
      );
    } else {
      return Stack(
        children: [
          Positioned.fill(child: buildLeft()),
          Positioned(
            left: offset,
            width: MediaQuery.of(context).size.width,
            height: MediaQuery.of(context).size.height,
            child: Listener(
              onPointerDown: handlePointerDown,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                reverseDuration: const Duration(milliseconds: 300),
                switchInCurve: Curves.fastOutSlowIn,
                switchOutCurve: Curves.fastOutSlowIn,
                transitionBuilder: (child, animation) {
                  var tween = Tween<Offset>(
                      begin: const Offset(1, 0), end: const Offset(0, 0));

                  return SlideTransition(
                    position: tween.animate(animation),
                    child: child,
                  );
                },
                child: currentPage == -1
                    ? const SizedBox(
                        key: Key("1"),
                      )
                    : buildRight(),
              ),
            ),
          )
        ],
      );
    }
  }

  Widget buildGlassBody() {
    if (enableTwoViews) {
      return Stack(
        children: [
          Positioned.fill(child: _buildGlassBackground()),
          Padding(
            padding: const EdgeInsets.all(12),
            child: Row(
              children: [
                SizedBox(
                  width: 304,
                  child: buildLeft(),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 220),
                    switchInCurve: Curves.easeOutCubic,
                    switchOutCurve: Curves.easeInCubic,
                    child: currentPage == -1
                        ? _buildGlassPlaceholderPane()
                        : buildRight(),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
    }

    return Stack(
      children: [
        Positioned.fill(child: _buildGlassBackground()),
        Positioned.fill(
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: buildLeft(),
          ),
        ),
        Positioned(
          left: offset,
          width: MediaQuery.of(context).size.width,
          height: MediaQuery.of(context).size.height,
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Listener(
              onPointerDown: handlePointerDown,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 300),
                reverseDuration: const Duration(milliseconds: 300),
                switchInCurve: Curves.fastOutSlowIn,
                switchOutCurve: Curves.fastOutSlowIn,
                transitionBuilder: (child, animation) {
                  var tween = Tween<Offset>(
                      begin: const Offset(1, 0), end: const Offset(0, 0));

                  return SlideTransition(
                    position: tween.animate(animation),
                    child: child,
                  );
                },
                child: currentPage == -1
                    ? const SizedBox(
                        key: Key("glass-left"),
                      )
                    : buildRight(),
              ),
            ),
          ),
        )
      ],
    );
  }

  Widget _buildGlassBackground() {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: scheme.surface,
      ),
    );
  }

  Widget _buildGlassPane({
    required Widget child,
    Key? key,
  }) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    return GlassContainerLiteSettings(
      key: key,
      width: double.infinity,
      height: double.infinity,
      useOwnLayer: false,
      quality: GlassQuality.minimal,
      shape: const LiquidRoundedSuperellipse(borderRadius: 32),
      settings: LiquidGlassSettings(
        blur: 0,
        glassColor: isDark
            ? const Color.fromRGBO(24, 24, 28, 1)
            : const Color.fromRGBO(255, 255, 255, 1),
        ambientStrength: isDark ? 0.34 : 0.52,
        saturation: 1.16,
        thickness: 8,
      ),
      child: Material(
        color: isDark
            ? const Color.fromRGBO(24, 24, 28, 1)
            : const Color.fromRGBO(255, 255, 255, 1),
        child: child,
      ),
    );
  }

  Widget _buildGlassHeader({
    required String title,
    required VoidCallback onBack,
    bool showBack = true,
  }) {
    final titleStyle = Theme.of(context).textTheme.titleLarge?.copyWith(
          fontWeight: FontWeight.w600,
        );
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
      child: Row(
        children: [
          if (showBack) ...[
            GlassIconActionButton(
              icon: Icons.arrow_back,
              tooltip: "Back",
              onTap: onBack,
            ),
            const SizedBox(width: 12),
          ],
          Expanded(
            child: Text(
              title,
              style: titleStyle,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGlassPlaceholderPane() {
    final scheme = Theme.of(context).colorScheme;
    return _buildGlassPane(
      key: const ValueKey("glass-placeholder"),
      child: Column(
        children: [
          SizedBox(height: MediaQuery.of(context).padding.top + 16),
          _buildGlassHeader(
            title: "设置".tl,
            showBack: false,
            onBack: () {},
          ),
          Expanded(
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.tune,
                    size: 48,
                    color: scheme.primary,
                  ),
                  const SizedBox(height: 16),
                  Text(
                    "选择左侧分类查看详细设置".tl,
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  void handlePointerDown(PointerDownEvent event) {
    if (event.position.dx < 20) {
      gestureRecognizer.addPointer(event);
    }
  }

  Widget buildLeft() {
    if (enableLiquidGlassSettingsUi) {
      return _buildGlassPane(
        key: const ValueKey("glass-left-pane"),
        child: Column(
          children: [
            SizedBox(
              height: MediaQuery.of(context).padding.top + 8,
            ),
            _buildGlassHeader(
              title: "设置".tl,
              onBack: () {
                if (currentPage != -1 && !enableTwoViews) {
                  setState(() => currentPage = -1);
                } else if (currentPage == -1 && !enableTwoViews) {
                  widget.onPop?.call();
                  Navigator.of(context).pop();
                } else {
                  setState(() => currentPage = -1);
                  widget.onPop?.call();
                  Navigator.of(context).pop();
                }
              },
            ),
            Expanded(
              child: buildCategories(),
            ),
          ],
        ),
      );
    }
    return Material(
      child: Column(
        children: [
          SizedBox(
            height: MediaQuery.of(context).padding.top,
          ),
          SizedBox(
            height: 56,
            child: Row(children: [
              const SizedBox(
                width: 8,
              ),
              Tooltip(
                message: "Back",
                child: IconButton(
                  icon: const Icon(Icons.arrow_back),
                  onPressed: () {
                    // 检查是否在移动端的子设置页面中
                    if (currentPage != -1 && !enableTwoViews) {
                      // 如果在子设置页面，返回上一级
                      setState(() => currentPage = -1);
                    } else if (currentPage == -1 && !enableTwoViews) {
                      // 如果在主设置页面且是移动端模式，执行原有逻辑
                      widget.onPop?.call();
                      Navigator.of(context).pop();
                    } else {
                      // 双视图模式下或其他情况
                      setState(() => currentPage = -1);
                      widget.onPop?.call();
                      Navigator.of(context).pop();
                    }
                  },
                ),
              ),
              const SizedBox(
                width: 24,
              ),
              Text(
                "设置".tl,
                style: Theme.of(context).textTheme.headlineSmall,
              )
            ]),
          ),
          const SizedBox(
            height: 4,
          ),
          buildSearchField(),
          Expanded(
            child: _searchQuery.trim().isEmpty
                ? buildCategories()
                : _buildSettingsSearchResults(
                    context,
                    _searchQuery,
                    _openSettingsResult,
                  ),
          )
        ],
      ),
    );
  }

  Widget buildSearchField() => Padding(
    padding: EdgeInsets.fromLTRB(
      enableTwoViews ? 12 : 20,
      4,
      enableTwoViews ? 12 : 20,
      0,
    ),
    child: TextField(
      controller: _searchController,
      style: const TextStyle(fontSize: 14),
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: "搜索设置".tl,
        prefixIcon: const Icon(Icons.search, size: 20),
        filled: true,
        fillColor: colors.surfaceContainerHighest,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 14,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(10),
          borderSide: enableTwoViews
              ? BorderSide(color: colors.outlineVariant)
              : BorderSide.none,
        ),
        suffixIcon: _searchQuery.isEmpty
            ? null
            : IconButton(
                tooltip: "清除".tl,
                icon: const Icon(Icons.close, size: 18),
                onPressed: () {
                  _searchController.clear();
                  setState(() => _searchQuery = '');
                },
              ),
      ),
      onChanged: (value) => setState(() => _searchQuery = value),
    ),
  );

  void _openSettingsResult(_SettingsSearchEntry entry) {
    final target = _picaCategory(entry.category);
    _searchController.clear();
    setState(() {
      _searchQuery = '';
      currentPage = target;
    });
  }

  Widget buildCategories() {
    if (enableLiquidGlassSettingsUi) {
      return ListView.builder(
        padding: EdgeInsets.fromLTRB(
          8,
          4,
          8,
          MediaQuery.of(context).padding.bottom + 12,
        ),
        itemCount: categories.length,
        itemBuilder: (context, index) => _GlassSettingsCategoryItem(
          selected: index == currentPage,
          icon: icons[index],
          label: categories[index].tl,
          onTap: () => setState(() => currentPage = index),
        ),
      );
    }

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        enableTwoViews ? 12 : 20,
        0,
        enableTwoViews ? 12 : 20,
        24,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (final (title, ids) in _clusters) ...[
            Padding(
              padding: EdgeInsets.fromLTRB(
                8,
                !enableTwoViews && title == _clusters.first.$1 ? 8 : 20,
                8,
                9,
              ),
              child: Text(
                title.tl,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
            ),
            Material(
              color: enableTwoViews ? Colors.transparent : colors.surface,
              borderRadius: BorderRadius.circular(12),
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  for (var i = 0; i < ids.length; i++) ...[
                    if (!enableTwoViews && i > 0)
                      Divider(
                        height: 1,
                        thickness: 0.6,
                        indent: 48,
                        color: colors.outlineVariant,
                      ),
                    _categoryTile(ids[i]),
                  ],
                ],
              ),
            ),
          ],
          Padding(
            padding: const EdgeInsets.fromLTRB(8, 28, 8, 8),
            child: Text(
              'Pica Comic V$appVersion',
              style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
            ),
          ),
        ],
      ),
    );
  }

  Widget _categoryTile(int id) {
    final selected = enableTwoViews && id == currentPage;
    return Padding(
      padding: EdgeInsets.symmetric(vertical: enableTwoViews ? 2 : 0),
      child: ListTile(
        key: ValueKey('settings-category-$id'),
        dense: enableTwoViews,
        minTileHeight: enableTwoViews ? 44 : 68,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12),
        selected: selected,
        selectedTileColor: colors.primaryContainer.withValues(alpha: 0.45),
        leading: Icon(icons[id], size: 21),
        minLeadingWidth: 21,
        horizontalTitleGap: 11,
        title: Text(
          categories[id].tl,
          style: const TextStyle(fontSize: 14),
        ),
        subtitle: enableTwoViews
            ? null
            : Text(
                _categoryDescriptions[id].tl,
                style: TextStyle(fontSize: 12, color: colors.onSurfaceVariant),
              ),
        trailing: enableTwoViews
            ? null
            : const Icon(Icons.chevron_right, size: 18),
        onTap: () => setState(() => currentPage = id),
      ),
    );
  }

  Widget buildReadingSettings() {
    return const Placeholder();
  }

  Future<FilePickerResult?> _pickFontFile() async {
    PlatformException? lastError;

    Future<FilePickerResult?> pick({
      required FileType type,
      List<String>? allowedExtensions,
    }) async {
      try {
        return await FilePicker.platform.pickFiles(
          type: type,
          allowedExtensions: allowedExtensions,
          withData: true,
          allowMultiple: false,
        );
      } on PlatformException catch (e) {
        if (e.code == 'unknown_activity' ||
            e.code == 'unknown_activity_error') {
          return null;
        }
        lastError = e;
        return null;
      }
    }

    final filtered = await pick(
      type: FileType.custom,
      allowedExtensions: const ['ttf', 'otf'],
    );
    if (filtered != null) {
      return filtered;
    }

    final unfiltered = await pick(type: FileType.any);
    if (unfiltered != null) {
      return unfiltered;
    }

    if (lastError != null &&
        lastError!.code != 'unknown_path' &&
        lastError!.code != 'unknown_activity' &&
        lastError!.code != 'unknown_activity_error') {
      throw lastError!;
    }
    return null;
  }

  Future<String?> _fontImportPath(PlatformFile file) async {
    final lowerName = file.name.toLowerCase();
    if (!(lowerName.endsWith('.ttf') || lowerName.endsWith('.otf'))) {
      if (mounted) {
        context.showMessage(message: "仅支持 .ttf / .otf 字体文件".tl);
      }
      return null;
    }

    final path = file.path;
    if (path != null && path.isNotEmpty && File(path).existsSync()) {
      return path;
    }

    final bytes = file.bytes;
    if (bytes == null || bytes.isEmpty) {
      if (mounted) {
        context.showMessage(message: "无法读取字体文件".tl);
      }
      return null;
    }

    final tempDir = await getTemporaryDirectory();
    final safeName = file.name.replaceAll(RegExp(r'[\\/:*?"<>|]'), '_');
    final tempFile = File(
      "${tempDir.path}${pathSep}font_import_${DateTime.now().millisecondsSinceEpoch}_$safeName",
    );
    await tempFile.create(recursive: true);
    await tempFile.writeAsBytes(bytes, flush: true);
    return tempFile.path;
  }

  Future<void> _importFont() async {
    try {
      final result = await _pickFontFile();
      if (result == null || result.files.isEmpty) {
        return;
      }

      final path = await _fontImportPath(result.files.single);
      if (path == null) {
        return;
      }

      final name = await FontManager().addFont(path);
      if (name == null) {
        if (mounted) {
          context.showMessage(message: "导入字体失败".tl);
        }
        return;
      }

      if (mounted) {
        setState(() {});
        context.showMessage(message: "已导入".tl);
      }
      MyApp.updater?.call();
    } on PlatformException catch (e) {
      if (e.code == 'unknown_activity' || e.code == 'unknown_activity_error') {
        return;
      }
      if (mounted) {
        context.showMessage(message: "导入字体失败: ${e.code}".tl);
      }
    } catch (e, s) {
      LogManager.addLog(LogLevel.error, "Settings.importFont", "$e\n$s");
      if (mounted) {
        context.showMessage(message: "导入字体失败".tl);
      }
    }
  }

  Widget buildFluentAppearanceSettings(BuildContext context) {
    return Column(
      children: [
        fluent.ListTile(
          leading: const Icon(Icons.color_lens),
          title: Text("主题选择".tl),
          trailing: fluent.ComboBox<int>(
            value: int.parse(appdata.settings[27]),
            items: const [
              fluent.ComboBoxItem(value: 0, child: Text("dynamic")),
              fluent.ComboBoxItem(value: 1, child: Text("red")),
              fluent.ComboBoxItem(value: 2, child: Text("pink")),
              fluent.ComboBoxItem(value: 3, child: Text("purple")),
              fluent.ComboBoxItem(value: 4, child: Text("indigo")),
              fluent.ComboBoxItem(value: 5, child: Text("blue")),
              fluent.ComboBoxItem(value: 6, child: Text("cyan")),
              fluent.ComboBoxItem(value: 7, child: Text("teal")),
              fluent.ComboBoxItem(value: 8, child: Text("green")),
              fluent.ComboBoxItem(value: 9, child: Text("lime")),
              fluent.ComboBoxItem(value: 10, child: Text("yellow")),
              fluent.ComboBoxItem(value: 11, child: Text("amber")),
              fluent.ComboBoxItem(value: 12, child: Text("orange")),
            ],
            onChanged: (i) {
              if (i == null) return;
              appdata.settings[27] = i.toString();
              appdata.updateSettings();
              MyApp.updater?.call();
            },
            placeholder: const Text("Select"),
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.font_download),
          title: Text("字体".tl),
          trailing: fluent.ComboBox<int>(
            value: (() {
              while (appdata.settings.length <= 95) {
                appdata.settings.add("");
              }
              var font = appdata.settings[95];
              if (font.isEmpty) return 0;
              var index = FontManager().availableFonts.indexOf(font);
              return index == -1 ? 0 : index + 1;
            })(),
            items: [
              const fluent.ComboBoxItem(value: 0, child: Text("Default")),
              ...List.generate(FontManager().availableFonts.length, (index) {
                return fluent.ComboBoxItem(
                  value: index + 1,
                  child: Text(FontManager().availableFonts[index]),
                );
              })
            ],
            onChanged: (i) {
              if (i == null) return;
              while (appdata.settings.length <= 95) {
                appdata.settings.add("");
              }
              if (i == 0) {
                appdata.settings[95] = "";
              } else {
                appdata.settings[95] = FontManager().availableFonts[i - 1];
              }
              appdata.updateSettings();
              MyApp.updater?.call();
            },
            placeholder: const Text("Select"),
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.add_circle_outline),
          title: Text("导入字体".tl),
          onPressed: _importFont,
        ),
        fluent.ListTile(
          leading: const Icon(Icons.folder_open),
          title: Text("字体管理器".tl),
          onPressed: () {
            App.to(context, () => const FontManagementPage());
          },
        ),
        fluent.ListTile(
          leading: const Icon(Icons.dark_mode),
          title: Text("深色模式".tl),
          trailing: fluent.ComboBox<int>(
            value: int.parse(appdata.settings[32]),
            items: [
              fluent.ComboBoxItem(value: 0, child: Text("跟随系统".tl)),
              fluent.ComboBoxItem(value: 1, child: Text("禁用".tl)),
              fluent.ComboBoxItem(value: 2, child: Text("启用".tl)),
            ],
            onChanged: (i) {
              if (i == null) return;
              appdata.settings[32] = i.toString();
              appdata.updateSettings();
              MyApp.updater?.call();
            },
            placeholder: const Text("Select"),
          ),
        ),
        if (appdata.settings[32] == "0" || appdata.settings[32] == "2")
          fluent.ListTile(
            leading: const Icon(Icons.window),
            title: const Text("Fluent UI"),
            subtitle: Text("实验性功能,注目前这ui比较多bug，而且对手机不太友好".tl),
            trailing: fluent.ToggleSwitch(
              checked: (() {
                while (appdata.settings.length <= 103) {
                  appdata.settings.add("0");
                }
                final fluentEnabled = appdata.settings[91] == "1";
                if (fluentEnabled && appdata.settings[103] == "1") {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      appdata.settings[103] = "0";
                    });
                    appdata.updateSettings();
                    MyApp.updater?.call();
                  });
                }
                return fluentEnabled;
              })(),
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 103) {
                    appdata.settings.add("0");
                  }
                  appdata.settings[91] = b ? "1" : "0";
                  if (b) {
                    appdata.settings[103] = "0";
                  }
                });
                appdata.updateSettings();
                MyApp.updater?.call();
              },
            ),
          ),
        fluent.ListTile(
          leading: const Icon(Icons.remove_red_eye),
          title: Text("纯黑色模式".tl),
          trailing: fluent.ToggleSwitch(
            checked: appdata.settings[84] == "1",
            onChanged: (i) {
              setState(() {
                appdata.settings[84] = i ? "1" : "0";
              });
              appdata.updateSettings();
              MyApp.updater?.call();
            },
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.water_drop_outlined),
          title: Text("液态玻璃效果和导航栏".tl),
          subtitle: Text("实验性功能,可能存在性能或点击区域问题".tl),
          trailing: AdaptiveSwitch(
            value: (() {
              while (appdata.settings.length <= 103) {
                appdata.settings.add("0");
              }
              final fluentEnabled =
                  appdata.settings.length > 91 && appdata.settings[91] == "1";
              if (fluentEnabled && appdata.settings[103] == "1") {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!mounted) return;
                  setState(() {
                    appdata.settings[103] = "0";
                  });
                  appdata.updateSettings();
                  MyApp.updater?.call();
                });
                return false;
              }
              return appdata.settings[103] == "1";
            })(),
            onChanged: (b) {
              setState(() {
                while (appdata.settings.length <= 103) {
                  appdata.settings.add("0");
                }
                appdata.settings[103] = b ? "1" : "0";
                if (b &&
                    appdata.settings.length > 91 &&
                    appdata.settings[91] == "1") {
                  appdata.settings[91] = "0";
                }
              });
              appdata.updateSettings();
              MyApp.updater?.call();
            },
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.comment),
          title: Text("显示章节评论".tl),
          trailing: AdaptiveSwitch(
            value: appdata.settings.length > 92
                ? appdata.settings[92] == "1"
                : true,
            onChanged: (b) {
              setState(() {
                while (appdata.settings.length <= 92) {
                  appdata.settings.add("1");
                }
                appdata.settings[92] = b ? "1" : "0";
              });
              appdata.updateSettings();
            },
          ),
        ),
        fluent.ListTile(
          leading: const Icon(Icons.save),
          title: Text("下载时保存章节评论".tl),
          subtitle: Text("断网时也可查看已保存的章节评论".tl),
          trailing: AdaptiveSwitch(
            value: appdata.settings.length > 102
                ? appdata.settings[102] == "1"
                : false,
            onChanged: (b) {
              setState(() {
                while (appdata.settings.length <= 102) {
                  appdata.settings.add("0");
                }
                appdata.settings[102] = b ? "1" : "0";
              });
              appdata.updateSettings();
            },
          ),
        ),
      ],
    );
  }

  Widget _themeSample(bool dark) {
    final ink = dark ? const Color(0xFFAAA5B7) : const Color(0xFFDAD6E4);
    return Container(
      height: 56,
      decoration: BoxDecoration(
        color: dark ? const Color(0xFF24232A) : Colors.white,
        borderRadius: BorderRadius.circular(5),
        border: Border.all(color: ink.withValues(alpha: 0.5)),
      ),
      clipBehavior: Clip.antiAlias,
      child: Row(
        children: [
          Container(width: 8, color: ink.withValues(alpha: 0.2)),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(height: 5, color: ink),
                  const SizedBox(height: 6),
                  Container(height: 9, color: ink.withValues(alpha: 0.3)),
                  const SizedBox(height: 4),
                  Container(height: 9, color: ink.withValues(alpha: 0.3)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _themeModes() {
    final colors = context.colorScheme;
    const modes = {0: '跟随系统', 1: '浅色', 2: '深色'};
    final selected = int.tryParse(appdata.settings[32]) ?? 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          '主题模式'.tl,
          style: TextStyle(fontSize: 13, color: colors.onSurfaceVariant),
        ),
        const SizedBox(height: 9),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              for (final mode in modes.entries) ...[
                if (mode.key != modes.keys.first) const SizedBox(width: 10),
                Expanded(
                  child: Semantics(
                    selected: selected == mode.key,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.all(10),
                        foregroundColor: colors.onSurface,
                        backgroundColor: selected == mode.key
                            ? colors.primaryContainer.withValues(alpha: 0.4)
                            : colors.surfaceContainerLow,
                        side: BorderSide(
                          color: selected == mode.key
                              ? colors.primary
                              : colors.outlineVariant,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          appdata.settings[32] = mode.key.toString();
                        });
                        appdata.updateSettings();
                        MyApp.updater?.call();
                      },
                      child: Column(
                        children: [
                          ExcludeSemantics(
                            child: mode.key == 0
                                ? Row(
                                    children: [
                                      Expanded(child: _themeSample(false)),
                                      const SizedBox(width: 2),
                                      Expanded(child: _themeSample(true)),
                                    ],
                                  )
                                : _themeSample(mode.key == 2),
                          ),
                          const SizedBox(height: 8),
                          Text(
                            mode.value.tl,
                            textAlign: TextAlign.center,
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget buildAppearanceSettings(BuildContext context) => Column(
        children: [
          ListTile(
            leading: const Icon(Icons.color_lens),
            title: Text("主题选择".tl),
            trailing: components.Select(
              initialValue: int.parse(appdata.settings[27]),
              values: const [
                "dynamic",
                "red",
                "pink",
                "purple",
                "indigo",
                "blue",
                "cyan",
                "teal",
                "green",
                "lime",
                "yellow",
                "amber",
                "orange",
              ],
              onChange: (i) {
                appdata.settings[27] = i.toString();
                appdata.updateSettings();
                MyApp.updater?.call();
              },
              width: 140,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.font_download),
            title: Text("字体".tl),
            trailing: components.Select(
              initialValue: (() {
                while (appdata.settings.length <= 95) {
                  appdata.settings.add("");
                }
                var font = appdata.settings[95];
                if (font.isEmpty) return 0;
                var index = FontManager().availableFonts.indexOf(font);
                return index == -1 ? 0 : index + 1;
              })(),
              values: ["Default"] + FontManager().availableFonts,
              onChange: (i) {
                while (appdata.settings.length <= 95) {
                  appdata.settings.add("");
                }
                if (i == 0) {
                  appdata.settings[95] = "";
                } else {
                  appdata.settings[95] = FontManager().availableFonts[i - 1];
                }
                appdata.updateSettings();
                MyApp.updater?.call();
              },
              width: 140,
            ),
          ),
          ListTile(
            leading: const Icon(Icons.add_circle_outline),
            title: Text("导入字体".tl),
            onTap: _importFont,
          ),
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: Text("字体管理器".tl),
            //  subtitle: FutureBuilder<String?>(
            //  future: FontManager().getFontsDir(),
            //  builder: (context, snapshot) {
            //  return Text(snapshot.data ?? "");
            //   },
            // ),
            onTap: () {
              App.to(context, () => const FontManagementPage());
            },
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: _themeModes(),
          ),
          ListTile(
            leading: const Icon(Icons.window),
            title: const Text("Fluent UI"),
            subtitle: Text("实验性功能,注目前这ui比较多bug，而且对手机不太友好".tl),
            trailing: AdaptiveSwitch(
              value: appdata.settings.length > 91
                  ? appdata.settings[91] == "1"
                  : false,
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 91) {
                    appdata.settings.add("0");
                  }
                  appdata.settings[91] = b ? "1" : "0";
                  if (b) {
                    while (appdata.settings.length <= 103) {
                      appdata.settings.add("0");
                    }
                    appdata.settings[103] = "0";
                  }
                });
                appdata.updateSettings();
                MyApp.updater?.call();
              },
            ),
          ),
          //if (PlatformUtils.isOhos)
          ListTile(
            leading: const Icon(Icons.water_drop_outlined),
            title: Text("液态玻璃效果和导航栏".tl),
            subtitle: Text("实验性功能,可能存在性能或点击区域问题".tl),
            trailing: AdaptiveSwitch(
              value: (() {
                while (appdata.settings.length <= 103) {
                  appdata.settings.add("0");
                }
                final fluentEnabled =
                    appdata.settings.length > 91 && appdata.settings[91] == "1";
                if (fluentEnabled && appdata.settings[103] == "1") {
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (!mounted) return;
                    setState(() {
                      appdata.settings[103] = "0";
                    });
                    appdata.updateSettings();
                    MyApp.updater?.call();
                  });
                  return false;
                }
                return appdata.settings[103] == "1";
              })(),
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 103) {
                    appdata.settings.add("0");
                  }
                  appdata.settings[103] = b ? "1" : "0";
                  if (b &&
                      appdata.settings.length > 91 &&
                      appdata.settings[91] == "1") {
                    appdata.settings[91] = "0";
                  }
                });
                appdata.updateSettings();
                MyApp.updater?.call();
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.comment),
            title: Text("显示章节评论".tl),
            trailing: AdaptiveSwitch(
              value: appdata.settings.length > 92
                  ? appdata.settings[92] == "1"
                  : true,
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 92) {
                    appdata.settings.add("1");
                  }
                  appdata.settings[92] = b ? "1" : "0";
                });
                appdata.updateSettings();
              },
            ),
          ),

          ListTile(
            leading: const Icon(Icons.save),
            title: Text("下载时保存章节评论".tl),
            subtitle: Text("断网时也可查看已保存的章节评论".tl),
            trailing: AdaptiveSwitch(
              value: appdata.settings.length > 102
                  ? appdata.settings[102] == "1"
                  : false,
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 102) {
                    appdata.settings.add("0");
                  }
                  appdata.settings[102] = b ? "1" : "0";
                });
                appdata.updateSettings();
              },
            ),
          ),
          ListTile(
            leading: const Icon(Icons.comment_bank),
            title: Text("下载漫画时保存普通评论".tl),
            subtitle: Text("断网时也可查看已保存的漫画评论, 联网时会自动更新".tl),
            trailing: AdaptiveSwitch(
              value: appdata.settings.length > 104
                  ? appdata.settings[104] == "1"
                  : false,
              onChanged: (b) {
                setState(() {
                  while (appdata.settings.length <= 104) {
                    appdata.settings.add("0");
                  }
                  appdata.settings[104] = b ? "1" : "0";
                });
                appdata.updateSettings();
              },
            ),
          ),
          if (appdata.settings[32] == "0" || appdata.settings[32] == "2")
            ListTile(
              leading: const Icon(Icons.remove_red_eye),
              title: Text("纯黑色模式".tl),
              trailing: AdaptiveSwitch(
                value: appdata.settings[84] == "1",
                onChanged: (i) {
                  setState(() {
                    appdata.settings[84] = i ? "1" : "0";
                  });
                  appdata.updateSettings();
                  MyApp.updater?.call();
                },
              ),
            ),
          if (App.isAndroid)
            ListTile(
              leading: const Icon(Icons.smart_screen_outlined),
              title: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("高刷新率模式".tl),
                  const SizedBox(
                    width: 2,
                  ),
                  InkWell(
                    borderRadius: const BorderRadius.all(Radius.circular(18)),
                    onTap: () => showDialogMessage(context, "高刷新率模式".tl,
                        "${"尝试强制设置高刷新率".tl}\n${"可能不起作用".tl}"),
                    child: const Icon(
                      Icons.info_outline,
                      size: 18,
                    ),
                  )
                ],
              ),
              trailing: AdaptiveSwitch(
                value: appdata.settings[38] == "1",
                onChanged: (b) {
                  setState(() {
                    appdata.settings[38] = b ? "1" : "0";
                  });
                  appdata.updateSettings();
                  if (b) {
                    try {
                      FlutterDisplayMode.setHighRefreshRate();
                    } catch (e) {
                      // ignore
                    }
                  } else {
                    try {
                      FlutterDisplayMode.setLowRefreshRate();
                    } catch (e) {
                      // ignore
                    }
                  }
                },
              ),
            )
        ],
      );

  Widget buildAppSettings(BuildContext context) {
    return Column(
      children: [
        ListTile(
          title: Text("数据".tl),
          leading: const Icon(Icons.storage),
        ),
        ListTile(
          title: Text("本地漫画的存储路径".tl),
          subtitle: Text(DownloadManager().path ?? "", softWrap: false),
          trailing: IconButton(
            icon: const Icon(Icons.copy),
            onPressed: () {
              Clipboard.setData(
                  ClipboardData(text: DownloadManager().path ?? ""));
              context.showMessage(message: "路径已复制到剪贴板".tl);
            },
          ),
        ),

        if (App.isDesktop || App.isAndroid)
          ListTile(
            // leading: const Icon(Icons.folder),
            title: Text("设置下载目录".tl),
            onTap: () => setDownloadFolder(),
            trailing: TextButton(
              onPressed: () => setDownloadFolder(),
              child: Text('设置'.tl),
            ),
          ),
        ListTile(
          title: Text("缓存大小".tl),
          subtitle: Text(bytesToReadableString(CacheManager().currentSize)),
        ),
        _CallbackSetting(
          title: "清除缓存".tl,
          actionTitle: "清除".tl,
          callback: () async {
            var loadingDialog = showLoadingDialog(
              context,
              barrierDismissible: false,
              allowCancel: false,
            );
            await CacheManager().clear();
            loadingDialog.close();
            context.showMessage(message: "Cache cleared".tl);
            setState(() {});
          },
        ),
        if (App.isMobile || App.isDesktop)
          ListTile(
            leading: const Icon(Icons.folder_open),
            title: Text("文件管理器".tl),
            subtitle: Text("浏览应用私有目录".tl),
            onTap: () => context.to(() => const FileManagerPage()),
            trailing: const Icon(Icons.arrow_right),
          ),
        ListTile(
            title: Text("缓存限制".tl),
            subtitle:
                Text('${bytesLengthToReadableSize(CacheManager().limitSize)}'),
            onTap: setCacheLimit,
            //trailing: const Icon(Icons.arrow_right),
            trailing: TextButton(
              onPressed: setCacheLimit,
              child: Text('设置'.tl),
            )),

        // ListTile(
        //   leading: const Icon(Icons.sd_storage_outlined),
        //   title: Text("设置缓存限制".tl),
        //   onTap: setCacheLimit,
        //   trailing: const Icon(Icons.arrow_right),
        // ),
        ListTile(
          //leading: const Icon(Icons.delete_forever),
          title: Text("删除所有数据".tl),
          // trailing: const Icon(Icons.arrow_right),
          onTap: () => clearUserData(context),
          trailing: TextButton(
            onPressed: () => clearUserData(context),
            child: Text('删除'.tl),
          ),
        ),

        ListTile(
          // leading: const Icon(Icons.sim_card_download),
          title: Text("导出用户数据".tl),
          onTap: () => exportDataSetting(context),
          trailing: TextButton(
            onPressed: () => exportDataSetting(context),
            child: Text('导出'.tl),
          ),
        ),
        ListTile(
          // leading: const Icon(Icons.data_object),
          title: Text("导入用户数据".tl),
          onTap: () => importDataSetting(context),
          trailing: TextButton(
            onPressed: () => importDataSetting(context),
            child: Text('导入'.tl),
          ),
        ),
        ListTile(
          // leading: const Icon(Icons.sync),
          title: Text("数据同步".tl),
          onTap: () => syncDataSettings(context),
          trailing: TextButton(
            onPressed: () => syncDataSettings(context),
            child: Text('同步'.tl),
          ),
        ),

        if (App.isAndroid)
          ListTile(
            //  leading: const Icon(Icons.screenshot),
            title: Text("阻止屏幕截图".tl),
            subtitle: Text("需要重启App以应用更改".tl),
            trailing: AdaptiveSwitch(
              value: appdata.settings[12] == "1",
              onChanged: (b) {
                b ? appdata.settings[12] = "1" : appdata.settings[12] = "0";
                setState(() {});
                appdata.writeData();
              },
            ),
          ),

        ListTile(
          title: Text("用户".tl),
          leading: const Icon(Icons.person_outline),
        ),

        if (App.isAndroid) const _BatteryOptimizationSetting(),

        ListTile(
          title: Text("语言".tl),
          //leading: const Icon(Icons.language),
          trailing: components.Select(
            initialValue: ["", "cn", "tw", "en"].indexOf(appdata.settings[50]),
            values: const ["System", "中文(简体)", "中文(繁體)", "English"],
            onChange: (value) {
              appdata.settings[50] = ["", "cn", "tw", "en"][value];
              appdata.updateSettings();
              MyApp.updater?.call();
            },
          ),
        ),

        SwitchListTile(
          title: Text("需要身份验证".tl),
          subtitle: Text("如果系统中未设置任何认证方法请勿开启".tl),
          value: appdata.settings[13] == "1",
          onChanged: (b) {
            setState(() {
              appdata.settings[13] = b ? "1" : "0";
            });
            appdata.updateSettings();
          },
          //icon: const Icon(Icons.security),
        ),

        if (App.isAndroid)
          ListTile(
            title: Text("应用链接".tl),
            subtitle: Text("在系统设置中管理APP支持的链接".tl),
            leading: const Icon(Icons.link),
            trailing: const Icon(Icons.arrow_right),
            onTap: () {
              const MethodChannel("pica_comic/settings").invokeMethod("link");
            },
          ),
        //if (kDebugMode)
        //  const ListTile(
        //   title: Text("De.bug"),
        //     onTap: debug,
        //   ),
        Padding(
            padding:
                EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom))
      ],
    );
  }

  Widget buildRight() => _secondarySettingsNavigation(
    'material-$currentPage',
    _buildRightPage,
  );

  Widget _buildRightPage(BuildContext context) {
    if (currentPage == _fileManagerIndex) {
      return const FileManagerPage();
    }

    // 漫画源设置自带 Scaffold + CustomScrollView, 不能嵌入 SliverToBoxAdapter
    // (无界高度约束会导致 "infinite size during layout" 崩溃)
    if (currentPage == 1) {
      return ComicSourceSettings(
        onBack: () => setState(() => currentPage = -1),
      );
    }

    // 关于页面自带 SmoothCustomScrollView + Appbar, 同样不能嵌入 SliverToBoxAdapter
    if (currentPage == _aboutPageIndex) {
      return AboutSettings(onBack: () => setState(() => currentPage = -1));
    }

    final Widget body = switch (currentPage) {
      -1 => const SizedBox(),
      0 => buildExploreSettings(context, false),
      1 => const SizedBox(),
      2 => const ReadingSettings(false),
      _imageEnhancePageIndex => const ImageEnhanceSettings(),
      5 => buildAppearanceSettings(context),
      6 => const LocalFavoritesSettings(),
      7 => buildAppSettings(context),
      8 => const NetworkSettings(),
      _appUpdaterHistoryIndex => const AppUpdaterHistoryPage(embedded: true),
      _debugPageIndex => const DebugPage(),
      _aiTranslationPageIndex =>
        const AiTranslationSettingsPage(embedded: true),
      _ => throw UnimplementedError()
    };

    if (enableLiquidGlassSettingsUi && currentPage != -1) {
      return _buildGlassPane(
        key: ValueKey("glass-right-$currentPage"),
        child: Column(
          children: [
            SizedBox(height: MediaQuery.of(context).padding.top + 8),
            _buildGlassHeader(
              title: categories[currentPage].tl,
              showBack: !enableTwoViews,
              onBack: () => setState(() => currentPage = -1),
            ),
            Expanded(
              child: CustomScrollView(
                primary: false,
                slivers: [
                  SliverToBoxAdapter(
                    child: body,
                  ),
                  SliverToBoxAdapter(
                    child: SizedBox(
                      height: MediaQuery.of(context).padding.bottom + 16,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    if (currentPage != -1) {
      return Material(
        child: CustomScrollView(
          primary: false,
          slivers: [
            SliverAppBar(
                title: Text(categories[currentPage].tl),
                automaticallyImplyLeading: false,
                scrolledUnderElevation: enableTwoViews ? 0 : null,
                leading: enableTwoViews
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.arrow_back),
                        onPressed: () {
                          // 检查是否在移动端模式下
                          if (!enableTwoViews) {
                            // 在移动端模式下，只返回到主设置页面
                            setState(() => currentPage = -1);
                          } else {
                            // 在双视图模式下，执行原有逻辑
                            setState(() => currentPage = -1);
                            widget.onPop?.call();
                            Navigator.of(context).pop();
                          }
                        },
                      )),
            SliverToBoxAdapter(
              child: body,
            )
          ],
        ),
      );
    }

    return body;
  }

  var canPop = ValueNotifier(true);

  @override
  ValueListenable<bool> get canPopNotifier => canPop;

  @override
  void onPopInvokedWithResult(bool didPop, result) {
    if (currentPage != -1) {
      setState(() {
        currentPage = -1;
      });
      // 调用onPop回调
      widget.onPop?.call();
    }
  }

  @override
  void onPopInvoked(bool didPop) {
    if (currentPage != -1) {
      setState(() {
        currentPage = -1;
      });
      // 调用onPop回调
      widget.onPop?.call();
    }
  }
}

class _BatteryOptimization {
  static const _channel = MethodChannel('pica_comic/battery_optimization');

  static Future<bool> isIgnoring() async {
    if (!App.isAndroid) return true;
    return await _invoke('isIgnoring') == true;
  }

  static Future<bool> request() async {
    if (!App.isAndroid) return true;
    return await _invoke('request') == true;
  }

  static Future<Object?> _invoke(String method) async {
    try {
      return await _channel.invokeMethod(method);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }
}

/// 电池优化豁免设置项（仅 Android）。回到前台时刷新状态。
class _BatteryOptimizationSetting extends StatefulWidget {
  const _BatteryOptimizationSetting();

  @override
  State<_BatteryOptimizationSetting> createState() =>
      _BatteryOptimizationSettingState();
}

class _BatteryOptimizationSettingState
    extends State<_BatteryOptimizationSetting> with WidgetsBindingObserver {
  bool? _ignoring;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refresh();
    }
  }

  Future<void> _refresh() async {
    final ignoring = await _BatteryOptimization.isIgnoring();
    if (mounted) {
      setState(() => _ignoring = ignoring);
    }
  }

  Future<void> _request() async {
    await _BatteryOptimization.request();
    await _refresh();
  }

  @override
  Widget build(BuildContext context) {
    final ignoring = _ignoring;
    final subtitle = ignoring == null
        ? '检查中'.tl
        : (ignoring ? '已关闭电池优化，后台任务可持续运行'.tl : '电池优化开启中，后台任务可能被系统冻结'.tl);
    return ListTile(
      title: Text('忽略电池优化'.tl),
      subtitle: Text(subtitle),
      isThreeLine: ignoring == false,
      trailing: ignoring == true
          ? Icon(Icons.check_circle, color: context.colorScheme.primary)
          : SizedBox(
              height: 28,
              child: TextButton(
                onPressed: _request,
                child: Text('允许'.tl),
              ),
            ),
      onTap: ignoring == true ? null : _request,
    );
  }
}

class _GlassSettingsCategoryItem extends StatefulWidget {
  const _GlassSettingsCategoryItem({
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  State<_GlassSettingsCategoryItem> createState() =>
      _GlassSettingsCategoryItemState();
}

class _GlassSettingsCategoryItemState
    extends State<_GlassSettingsCategoryItem> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final bool active = widget.selected || _pressed;
    final Color activeColor = scheme.primary;
    final Color restingColor = scheme.onSurface.withValues(alpha: 0.82);

    final content = Row(
      children: [
        Icon(
          widget.icon,
          color: active ? activeColor : restingColor,
        ),
        const SizedBox(width: 14),
        Expanded(
          child: Text(
            widget.label,
            style: TextStyle(
              fontSize: 15,
              fontWeight: active ? FontWeight.w600 : FontWeight.w500,
              color: active ? activeColor : null,
            ),
          ),
        ),
        Icon(
          Icons.arrow_right,
          color: active ? activeColor : restingColor.withValues(alpha: 0.7),
        ),
      ],
    );

    final child = AnimatedScale(
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOutCubic,
      scale: _pressed ? 1.02 : 1.0,
      child: active
          ? DecoratedBox(
              decoration: BoxDecoration(
                color: isDark
                    ? activeColor.withValues(alpha: 0.26)
                    : activeColor.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(22),
                border: Border.all(
                  color: Colors.white.withValues(alpha: isDark ? 0.08 : 0.25),
                  width: 0.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: isDark ? 0.3 : 0.08),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: SizedBox(
                width: double.infinity,
                height: 48,
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  child: content,
                ),
              ),
            )
          : AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: double.infinity,
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: isDark ? 0.02 : 0.08),
                borderRadius: BorderRadius.circular(22),
              ),
              child: content,
            ),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (_) => setState(() => _pressed = true),
        onTapCancel: () => setState(() => _pressed = false),
        onTapUp: (_) {
          setState(() => _pressed = false);
          widget.onTap();
        },
        child: child,
      ),
    );
  }
}
