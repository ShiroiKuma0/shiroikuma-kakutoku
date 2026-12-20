// shiroikuma-kakutoku fork: the app's language — the short list the fork
// offers, and its picker.
//
// The list is written once, here. The picker of the 白い熊 獲得 UI page,
// upstream's own dropdown on the Settings screen and the Android declaration
// (android/app/src/main/res/xml/locales_config.xml) all follow it: Japanese
// and English first, then only the languages the app is fully or mostly
// translated into — four fifths or more of upstream's strings, measured
// against en.json on each sync — sorted by name. Every translation stays in
// the package; a language chosen earlier that is no longer listed stays in
// force and is shown as the current row.
//
// The picker is the dialog settled on 2026-11-27: 日本語 and English as two
// pills that never scroll, under them one framed box that scrolls by itself
// — “System default” first, then the rest by their own name — and Cancel.
// Every pill and row carries a flag: a bundled image (Noto Color Emoji,
// assets/graphics/sk_flag_<country>.png), never emoji text. The app's
// locales carry no region, so the country of each language — its flag, its
// country line and the tag shown — is written in the list beside the name;
// what is stored and applied stays the bare locale.
//
// Both pickers set the one stored value, SettingsProvider.forcedLocale, which
// upstream re-asserts at every start (lib/main.dart) and uses for the strings
// that leave the app (lib/utils/translation_loader.dart).

import 'package:easy_localization/easy_localization.dart' hide TextDirection;
import 'package:obtainium/main.dart' show supportedLocales;
import 'package:obtainium/providers/settings_provider.dart';
import 'package:obtainium/providers/sk_ui_provider.dart';
import 'package:obtainium/sk_material.dart';
import 'package:obtainium/sk_strings.dart';
import 'package:obtainium/sk_theme.dart';
import 'package:provider/provider.dart';

/// One language of the list: its name and its country in its own language,
/// the tag shown at the row's end, and the country whose flag it carries
/// (null: the globe).
class SkLanguage {
  const SkLanguage(this.locale, this.name, this.region, this.tag, [this.flag]);
  final Locale locale;
  final String name;
  final String region;
  final String tag;
  final String? flag;
}

/// The short list, in the order shown: the pinned pair, then the rest by
/// their own name.
const List<SkLanguage> skLanguages = [
  SkLanguage(Locale('ja'), '日本語', '日本', 'ja-JP', 'jp'),
  SkLanguage(Locale('en'), 'English', 'United States', 'en-US', 'us'),
  SkLanguage(Locale('es'), 'Español', 'España', 'es-ES', 'es'),
  SkLanguage(Locale('fr'), 'Français', 'France', 'fr-FR', 'fr'),
  SkLanguage(Locale('hu'), 'Magyar', 'Magyarország', 'hu-HU', 'hu'),
  SkLanguage(Locale('el'), 'Ελληνικά', 'Ελλάδα', 'el-GR', 'gr'),
  SkLanguage(Locale('ru'), 'Русский', 'Россия', 'ru-RU', 'ru'),
  // Arabic carries the flag of its likely country, Egypt (ar → ar-EG).
  SkLanguage(Locale('ar'), 'العربية', 'مصر', 'ar-EG', 'eg'),
  SkLanguage(Locale('zh'), '简体中文', '中国', 'zh-CN', 'cn'),
  // Upstream's own spelling of this locale (lib/main.dart), so the pickers
  // and the stored value match it.
  SkLanguage(Locale('zh', 'Hant_TW'), '繁體中文', '臺灣', 'zh-TW', 'tw'),
];

// Portuguese, whenever it is listed again, is Portugal's: pt-PT, flag `pt`
// (白い熊, 2026-11-27), whatever the likely country of a bare `pt`.

/// How many languages stand on top as pills: 日本語, then English.
const int skPinnedLanguages = 2;

/// The bundled image of a flag; the globe for null.
String skFlagAsset(String? country) =>
    'assets/graphics/sk_flag_${country ?? 'globe'}.png';

/// The languages a picker offers: the short list, and — after it — the
/// language in force when it is not one of them.
List<SkLanguage> skOfferedLanguages(Locale? current) {
  if (current == null || skLanguages.any((l) => l.locale == current)) {
    return skLanguages;
  }
  final name = supportedLocales
      .where((e) => e.key == current)
      .map((e) => e.value)
      .firstOrNull;
  return [
    ...skLanguages,
    SkLanguage(
      current,
      name ?? current.toLanguageTag(),
      '',
      current.toLanguageTag(),
    ),
  ];
}

/// What the “Language: …” row shows.
String skLanguageName(Locale? current) => current == null
    ? SkStr.languageSystem.t
    : skOfferedLanguages(current).firstWhere((l) => l.locale == current).name;

/// Sets the app's language, at once and for this app only; null follows the
/// system.
void skSetLanguage(BuildContext context, Locale? locale) {
  final settings = context.read<SettingsProvider>();
  settings.forcedLocale = locale;
  if (locale != null) {
    context.setLocale(locale);
  } else {
    settings.resetLocaleSafe(context);
  }
}

/// The language dialog: the title with the globe, the pinned pair, the box,
/// and Cancel. Choosing a pill or a row applies it at once and closes.
Future<void> showSkLanguagePicker(BuildContext context) {
  final current = context.read<SettingsProvider>().forcedLocale;
  return showDialog<void>(
    context: context,
    builder: (ctx) {
      final p = SkPalette.of(ctx);
      return AlertDialog(
        title: Row(
          children: [
            Icon(Icons.language, color: p[SkRole.sectionWords]),
            const SizedBox(width: 10),
            Expanded(child: Text(SkSection.language.title)),
          ],
        ),
        contentPadding: const EdgeInsets.fromLTRB(12, 12, 12, 0),
        content: SizedBox(
          width: 340,
          child: SkLanguageList(
            current: current,
            onPick: (locale) {
              Navigator.of(ctx).pop();
              skSetLanguage(context, locale);
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(tr('cancel')),
          ),
        ],
      );
    },
  );
}

/// The body of the dialog: 日本語 and English as two full-width pills that
/// never scroll, and under them the framed box, which scrolls by itself.
class SkLanguageList extends StatefulWidget {
  const SkLanguageList({
    super.key,
    required this.current,
    required this.onPick,
  });
  final Locale? current;
  final ValueChanged<Locale?> onPick;

  @override
  State<SkLanguageList> createState() => _SkLanguageListState();
}

class _SkLanguageListState extends State<SkLanguageList> {
  final _currentRow = GlobalKey();

  @override
  void initState() {
    super.initState();
    // The dialog opens with the current row of the box in view.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final row = _currentRow.currentContext;
      if (row != null) Scrollable.ensureVisible(row, alignment: 0.5);
    });
  }

  @override
  Widget build(BuildContext context) {
    final p = SkPalette.of(context);
    final current = widget.current;
    final offered = skOfferedLanguages(current);
    final pinned = offered.take(skPinnedLanguages).toList();
    // In the box: “System default” first, then every other language.
    final boxed = <SkLanguage?>[null, ...offered.skip(skPinnedLanguages)];
    final chosen = boxed.indexWhere((l) => l?.locale == current);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final l in pinned) ...[
          _SkLanguageRow(
            language: l,
            chosen: l.locale == current,
            pill: true,
            onTap: () => widget.onPick(l.locale),
          ),
          const SizedBox(height: 6),
        ],
        const SizedBox(height: 4),
        Flexible(
          child: Container(
            key: const ValueKey('skLanguageBox'),
            clipBehavior: Clip.antiAlias,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(_boxRadius),
              border: Border.all(color: p[SkRole.dialogFrame], width: 1),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(4),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < boxed.length; i++) ...[
                    // A hairline between rows, inset to the box; none
                    // directly above or below the current row's pill.
                    if (i > 0 && i != chosen && i - 1 != chosen)
                      Container(
                        height: 1,
                        margin: const EdgeInsets.symmetric(horizontal: 10),
                        color: p[SkRole.menuDivider],
                      ),
                    _SkLanguageRow(
                      key: i == chosen ? _currentRow : null,
                      language: boxed[i],
                      chosen: i == chosen,
                      pill: i == chosen,
                      onTap: () => widget.onPick(boxed[i]?.locale),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

const double _boxRadius = 18;

/// One language: a pill (the pinned pair, and the current row of the box) or
/// a plain row. Left to right: the selection mark, the flag, the name with
/// the country beneath, and the tag in a column of its own.
class _SkLanguageRow extends StatelessWidget {
  const _SkLanguageRow({
    super.key,
    required this.language,
    required this.chosen,
    required this.pill,
    required this.onTap,
  });

  /// Null: “System default”, which has a globe, no country line and no tag.
  final SkLanguage? language;
  final bool chosen;
  final bool pill;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final p = SkPalette.of(context);
    final ink = p[SkRole.dialogBody];
    final gold = p[SkRole.pageNote];
    final mark = chosen ? p[SkRole.radioOn] : p[SkRole.switchOffOutline];
    final name = theme.textTheme.bodyLarge?.copyWith(
      color: ink,
      fontWeight: chosen ? FontWeight.bold : FontWeight.normal,
    );
    final small = theme.textTheme.bodySmall?.copyWith(color: gold);
    final region = language?.region ?? '';
    final flagHeight = 1.25 * (name?.fontSize ?? 16);
    return Material(
      type: MaterialType.transparency,
      shape: pill
          ? StadiumBorder(
              side: BorderSide(
                color: p[SkRole.dialogButtonFrame],
                width: chosen ? skPillMainWidth : skPillRegularWidth,
              ),
            )
          : null,
      clipBehavior: pill ? Clip.antiAlias : Clip.none,
      child: InkWell(
        onTap: onTap,
        customBorder: pill ? const StadiumBorder() : null,
        splashColor: ink.withValues(alpha: 0.3),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
          // The name stays at the row's start side and the tag in its own
          // column at the right, whatever the direction of the language.
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Row(
              children: [
                // The selection mark: a ring, with a dot on the current row.
                Container(
                  width: 20,
                  height: 20,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(color: mark, width: 2),
                  ),
                  child: chosen
                      ? Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: mark,
                          ),
                        )
                      : null,
                ),
                const SizedBox(width: 10),
                Image.asset(
                  skFlagAsset(language?.flag),
                  height: flagHeight,
                  filterQuality: FilterQuality.medium,
                  excludeFromSemantics: true,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        language?.name ?? SkStr.languageSystem.t,
                        style: name,
                      ),
                      if (region.isNotEmpty) Text(region, style: small),
                    ],
                  ),
                ),
                if (language != null) ...[
                  const SizedBox(width: 8),
                  Text(
                    language!.tag,
                    style: small?.copyWith(fontFamily: skMonospaceFamily),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
