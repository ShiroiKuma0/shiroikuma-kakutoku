// shiroikuma-kakutoku fork: the black-yellow look, checked where it is drawn —
// the role table's defaults, the theme built from it, the dialog buttons, and
// the real 白い熊 獲得 UI page from its top.

import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:obtainium/components/sk_language.dart';
import 'package:obtainium/components/sk_pills.dart';
import 'package:obtainium/components/sk_ui_widgets.dart';
import 'package:obtainium/pages/sk_ui_page.dart';
import 'package:obtainium/providers/settings_provider.dart';
import 'package:obtainium/providers/sk_hidden_package.dart';
import 'package:obtainium/providers/sk_our_release.dart';
import 'package:obtainium/providers/sk_ui_provider.dart';
import 'package:obtainium/sk_material.dart';
import 'package:obtainium/sk_strings.dart';
import 'package:obtainium/sk_theme.dart';
import 'package:provider/provider.dart';

const _noStates = <WidgetState>{};

void main() {
  group('role table', () {
    test('a fresh install shows the two primaries', () {
      final p = SkPalette(SkUiKnobs());
      expect(p.base(SkBase.background), skBlack);
      expect(p.base(SkBase.accent), skYellow);
      expect(p[SkRole.buttonMainFrame], skYellow);
      expect(p[SkRole.buttonGround], skBlack);
      expect(p[SkRole.dialogGround], skBlack);
      expect(p[SkRole.switchOnOutline], skYellow);
    });

    test('derived and meaning colours have their settled defaults', () {
      final p = SkPalette(SkUiKnobs());
      expect(p[SkRole.switchOffOutline].toARGB32(), 0xFF8C8C00);
      expect(p[SkRole.switchOffDot].toARGB32(), 0xFF8C8C00);
      expect(p[SkRole.menuDivider].toARGB32(), 0xFFB3B300);
      expect(p[SkRole.pageNote].toARGB32(), 0xFFC8C800);
      expect(p.icon(SkIconRole.call).toARGB32(), 0xFF00A550);
      expect(p.icon(SkIconRole.message).toARGB32(), 0xFF0066FF);
      expect(p.icon(SkIconRole.contact).toARGB32(), 0xFF00B0FF);
      expect(p.icon(SkIconRole.share).toARGB32(), 0xFFFF8000);
      expect(p.icon(SkIconRole.block).toARGB32(), 0xFFFF3D7F);
      expect(p.icon(SkIconRole.delete).toARGB32(), 0xFFFF0000);
      expect(p.icon(SkIconRole.view), skYellow);
    });

    test('a role follows its foundation colour until it has its own', () {
      final k = SkUiKnobs()..setBase(SkBase.border, const Color(0xFF123456));
      expect(SkPalette(k)[SkRole.cardFrame].toARGB32(), 0xFF123456);
      k.roles[SkRole.cardFrame.name] = 0xFF654321;
      expect(SkPalette(k)[SkRole.cardFrame].toARGB32(), 0xFF654321);
      expect(SkPalette(k)[SkRole.dialogFrame].toARGB32(), 0xFF123456);
    });

    test('roles, section order and fold state travel in the JSON', () {
      final k = SkUiKnobs()
        ..roles[SkRole.delete.name] = 0xFFAA0000
        ..sectionOrder = ['maintenance', 'buttons']
        ..sectionsOpen = ['buttons'];
      final back = SkUiKnobs.fromJson(k.toJson());
      expect(back.roles[SkRole.delete.name], 0xFFAA0000);
      expect(back.sectionOrder, ['maintenance', 'buttons']);
      expect(back.sectionsOpen, ['buttons']);
    });

    test('the filter measures and arrangement travel in the JSON', () {
      final k = SkUiKnobs()
        ..filterOnFrame = 4
        ..filterLayouts['apps'] = {
          'pins': ['state.update'],
          'groups': ['source', 'category'],
          'open': true,
        };
      final back = SkUiKnobs.fromJson(
        jsonDecode(jsonEncode(k.toJson())) as Map<String, dynamic>,
      );
      expect(back.filterOnFrame, 4);
      expect(back.filterLayouts['apps']?['pins'], ['state.update']);
      expect(back.filterLayouts['apps']?['open'], true);
      expect(SkUiKnobs().filterOffFrame, 1.25);
    });

    test('our build is published under the repository of its package', () {
      expect(skIsOurPackage('shiroikuma.mahojutan'), isTrue);
      expect(skIsOurPackage('dev.spiegl.flyingcarpet'), isFalse);
      expect(skIsOurPackage('shiroikuma.'), isFalse);
      expect(
        skOurRepoFor('shiroikuma.mahojutan'),
        'ShiroiKuma0/shiroikuma-mahojutan',
      );
    });

    test('a settings blob from before the roles still loads', () {
      final back = SkUiKnobs.fromJson({'accent': 0xFF00FF00, 'btnRev': 1});
      expect(back.accent.toARGB32(), 0xFF00FF00);
      expect(back.roles, isEmpty);
      expect(back.sectionsOpen, isEmpty);
    });

    test('every section but the plain ones has roles, each named once', () {
      final names = SkRole.values.map((r) => r.name).toSet();
      expect(names.length, SkRole.values.length);
      const plain = {
        SkSection.language,
        SkSection.eximport,
        SkSection.general,
        SkSection.foundation,
        SkSection.shape,
        SkSection.maintenance,
      };
      for (final s in SkSection.values) {
        expect(
          SkRole.inSection(s).isNotEmpty,
          !plain.contains(s),
          reason: s.name,
        );
      }
    });

    test('icons are told apart by what they do', () {
      expect(skIconRoleFor(Icons.delete_outline), SkIconRole.delete);
      expect(skIconRoleFor(Icons.import_export), SkIconRole.share);
      expect(skIconRoleFor(Icons.download_rounded), SkIconRole.call);
      expect(skIconRoleFor(Icons.edit), SkIconRole.message);
      expect(skIconRoleFor(Icons.palette_outlined), SkIconRole.contact);
      expect(skIconRoleFor(Icons.close), SkIconRole.block);
      expect(skIconRoleFor(Icons.settings_outlined), SkIconRole.view);
    });
  });

  group('section icons', () {
    final p = SkPalette(SkUiKnobs());

    test('seven colours, each with one meaning', () {
      expect(p.section(SkSection.general), skYellow);
      expect(p.section(SkSection.buttons).toARGB32(), 0xFF00A550);
      expect(p.section(SkSection.text).toARGB32(), 0xFF00B0FF);
      expect(p.section(SkSection.lists).toARGB32(), 0xFF0066FF);
      expect(p.section(SkSection.eximport).toARGB32(), 0xFFFF8000);
      expect(p.section(SkSection.maintenance).toARGB32(), 0xFFFF0000);
      expect(p.section(SkSection.messages).toARGB32(), 0xFFFF3D7F);
      // Every kind is used, and the brief flash by one section only.
      expect(
        SkSection.values.map((s) => s.kind).toSet(),
        SkSectionKind.values.toSet(),
      );
      expect(
        SkSection.values.where((s) => s.kind == SkSectionKind.flash).length,
        1,
      );
    });

    test('no two neighbours share a colour in the default order', () {
      void check(List<SkSection> order) {
        for (var i = 1; i < order.length; i++) {
          expect(
            order[i].kind,
            isNot(order[i - 1].kind),
            reason: '${order[i - 1].name} / ${order[i].name}',
          );
        }
      }

      check(SkSection.values);
      // What the page shows while the 白い熊 獲得 UI is switched off.
      check(const [
        SkSection.language,
        SkSection.eximport,
        SkSection.general,
        SkSection.maintenance,
      ]);
    });

    test('the seven colours are roles of their own', () {
      final k = SkUiKnobs()..roles[SkRole.sectionControls.name] = 0xFF112233;
      expect(SkPalette(k).section(SkSection.switches).toARGB32(), 0xFF112233);
      // Not the row icon roles: the menu's green stays where it was.
      expect(SkPalette(k).icon(SkIconRole.call).toARGB32(), 0xFF00A550);
      expect(SkRole.values.where((r) => r.isSectionIcon).length, 7);
    });
  });

  group('app language', () {
    test('it is the first section, a globe in the light blue of words', () {
      expect(SkSection.values.first, SkSection.language);
      expect(SkSection.language.kind, SkSectionKind.words);
      expect(skSectionIcon(SkSection.language), Icons.language);
      expect(SkSection.values[1].kind, isNot(SkSectionKind.words));
    });

    test('Japanese and English first, then the rest by name', () {
      expect(skLanguages[0].locale, const Locale('ja'));
      expect(skLanguages[1].locale, const Locale('en'));
      final rest = skLanguages.skip(2).map((l) => l.name).toList();
      expect(rest, [...rest]..sort());
    });

    test('the Android declaration holds the same short list', () {
      final xml = File(
        'android/app/src/main/res/xml/locales_config.xml',
      ).readAsStringSync();
      final declared = RegExp(
        'android:name="([^"]+)"',
      ).allMatches(xml).map((m) => m.group(1)).toSet();
      expect(
        declared,
        skLanguages
            .map((l) => l.locale.toLanguageTag().replaceAll('_', '-'))
            .toSet(),
      );
    });

    test('only languages translated four fifths or more are listed', () {
      // Every string counts, the forms of a plural each by itself.
      Map<String, String> load(String name) {
        final flat = <String, String>{};
        void walk(Map<String, dynamic> map, String prefix) {
          for (final e in map.entries) {
            if (e.value is Map<String, dynamic>) {
              walk(e.value as Map<String, dynamic>, '$prefix${e.key}.');
            } else {
              flat['$prefix${e.key}'] = '${e.value}';
            }
          }
        }

        walk(
          jsonDecode(File('assets/translations/$name.json').readAsStringSync())
              as Map<String, dynamic>,
          '',
        );
        return flat;
      }

      final en = load('en');
      // The fork's own strings exist in English and Japanese only, and do
      // not count against a language.
      final keys = en.keys.where((k) => !skEnglish.containsKey(k)).toList();
      for (final l in skLanguages.skip(2)) {
        // Upstream spells one locale `zh_Hant_TW`; its file is zh-Hant-TW.
        final t = load(l.locale.toLanguageTag().replaceAll('_', '-'));
        final done = keys.where((k) => t[k] != en[k]).length;
        expect(done / keys.length, greaterThan(0.8), reason: l.name);
      }
    });

    test('a language chosen earlier that is not listed stays offered', () {
      expect(skOfferedLanguages(const Locale('ja')), skLanguages);
      expect(skOfferedLanguages(null), skLanguages);
      final offered = skOfferedLanguages(const Locale('cs'));
      expect(offered.length, skLanguages.length + 1);
      expect(offered.last.locale, const Locale('cs'));
      expect(offered.last.name, 'Česky');
    });

    test('every listed language has its bundled flag', () {
      for (final l in skLanguages) {
        expect(l.flag, isNotNull, reason: l.name);
        expect(File(skFlagAsset(l.flag)).existsSync(), isTrue, reason: l.name);
      }
      expect(File(skFlagAsset(null)).existsSync(), isTrue);
      // English is the United States', Arabic is Egypt's.
      expect(skLanguages[1].tag, 'en-US');
      expect(skLanguages.firstWhere((l) => l.name == 'العربية').flag, 'eg');
      // A language chosen earlier that is no longer listed gets the globe.
      expect(skOfferedLanguages(const Locale('cs')).last.flag, isNull);
    });

    Future<void> pumpList(
      WidgetTester tester,
      Locale? current,
      ValueChanged<Locale?> onPick,
    ) => tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(SkUiKnobs(), 'Montserrat'),
        home: Scaffold(
          body: SkLanguageList(current: current, onPick: onPick),
        ),
      ),
    );

    List<double> pillWidths(WidgetTester tester, Finder within) => tester
        .widgetList<Material>(
          find.descendant(of: within, matching: find.byType(Material)),
        )
        .where((m) => m.shape is StadiumBorder)
        .map((m) => (m.shape! as StadiumBorder).side.width)
        .toList();

    testWidgets('日本語 and English are pinned pills above the box', (
      tester,
    ) async {
      Locale? picked = const Locale('en');
      await pumpList(tester, const Locale('ja'), (l) => picked = l);
      final box = find.byKey(const ValueKey('skLanguageBox'));
      // The pinned pair stands outside the box, 日本語 first.
      expect(
        find.descendant(of: box, matching: find.text('日本語')),
        findsNothing,
      );
      expect(
        find.descendant(of: box, matching: find.text('English')),
        findsNothing,
      );
      expect(
        tester.getTopLeft(find.text('日本語')).dy,
        lessThan(tester.getTopLeft(find.text('English')).dy),
      );
      expect(
        tester.getTopLeft(find.text('English')).dy,
        lessThan(tester.getTopLeft(box).dy),
      );
      // The current one thick and bold, the other thin; no pill in the box.
      expect(pillWidths(tester, find.byType(SkLanguageList)), [3, 1.25]);
      expect(pillWidths(tester, box), isEmpty);
      expect(
        tester.widget<Text>(find.text('日本語')).style!.fontWeight,
        FontWeight.bold,
      );
      expect(
        tester.widget<Text>(find.text('English')).style!.fontWeight,
        FontWeight.normal,
      );
      expect(find.text('ja-JP'), findsOneWidget);
      expect(find.text('en-US'), findsOneWidget);
      expect(find.text('United States'), findsOneWidget);
      // The box opens with “System default”, then the rest by name.
      final system = find.descendant(
        of: box,
        matching: find.text('System default'),
      );
      expect(system, findsOneWidget);
      expect(
        tester.getTopLeft(system).dy,
        lessThan(tester.getTopLeft(find.text('Español')).dy),
      );
      // A flag on every pill and row, the globe on “System default”.
      final flags = tester
          .widgetList<Image>(find.byType(Image))
          .map((i) => (i.image as AssetImage).assetName)
          .toList();
      expect(flags.length, skLanguages.length + 1);
      expect(flags.take(3), [
        'assets/graphics/sk_flag_jp.png',
        'assets/graphics/sk_flag_us.png',
        'assets/graphics/sk_flag_globe.png',
      ]);
      await tester.tap(system);
      expect(picked, isNull);
    });

    testWidgets('a current language of the box is its one thick pill', (
      tester,
    ) async {
      await pumpList(tester, const Locale('es'), (_) {});
      final box = find.byKey(const ValueKey('skLanguageBox'));
      // Both pinned pills thin, and the current row a thick pill in the box.
      expect(pillWidths(tester, find.byType(SkLanguageList)), [1.25, 1.25, 3]);
      expect(pillWidths(tester, box), [3]);
      expect(
        tester.widget<Text>(find.text('Español')).style!.fontWeight,
        FontWeight.bold,
      );
    });

    testWidgets('following the system, both pinned pills are thin', (
      tester,
    ) async {
      await pumpList(tester, null, (_) {});
      final box = find.byKey(const ValueKey('skLanguageBox'));
      expect(pillWidths(tester, find.byType(SkLanguageList)), [1.25, 1.25, 3]);
      expect(pillWidths(tester, box), [3]);
      expect(
        tester.widget<Text>(find.text('System default')).style!.fontWeight,
        FontWeight.bold,
      );
    });
  });

  group('a linked build that is hidden', () {
    test('counts as installed only with FLAG_INSTALLED', () {
      // Hidden by 白い熊 応用管理: installed for this user.
      expect(skIsInstalledFlag(0x00800000 | 0x1), isTrue);
      // Removed with its data kept: answered by the same query, not present.
      expect(skIsInstalledFlag(0x1), isFalse);
      expect(skIsInstalledFlag(null), isFalse);
    });
  });

  group('strings', () {
    Map<String, dynamic> locale(String name) =>
        jsonDecode(File('assets/translations/$name.json').readAsStringSync())
            as Map<String, dynamic>;
    final en = locale('en');
    final ja = locale('ja');

    test('every string of the fork has a key, in English as in the code', () {
      for (final e in skEnglish.entries) {
        expect(en[e.key], e.value, reason: e.key);
      }
      for (final s in SkStr.values) {
        expect(skEnglish, contains('skStr_${s.name}'));
      }
      for (final s in SkSection.values) {
        expect(skEnglish, contains('skSection_${s.name}'));
      }
      for (final b in SkBase.values) {
        expect(skEnglish, contains('skBase_${b.name}'));
      }
      for (final r in SkRole.values) {
        expect(skEnglish, contains('skRole_${r.name}'));
      }
    });

    test('Japanese has every key, and every fork string translated', () {
      expect(en.keys.toSet().difference(ja.keys.toSet()), isEmpty);
      final holes = RegExp(r'\{\}');
      for (final key in skEnglish.keys) {
        expect(ja[key], isNot(en[key]), reason: '$key is not translated');
        expect(
          holes.allMatches(ja[key] as String).length,
          holes.allMatches(en[key] as String).length,
          reason: '$key: placeholders differ',
        );
      }
    });
  });

  group('theme', () {
    final theme = buildSkTheme(SkUiKnobs(), 'Montserrat');

    test('no button is filled, and the main one is told by weight', () {
      final filled = theme.filledButtonTheme.style!;
      final text = theme.textButtonTheme.style!;
      final elevated = theme.elevatedButtonTheme.style!;
      final outlined = theme.outlinedButtonTheme.style!;
      for (final s in [filled, text, elevated, outlined]) {
        expect(s.backgroundColor!.resolve(_noStates), skBlack);
        expect(s.shape!.resolve(_noStates), isA<StadiumBorder>());
        expect(s.side!.resolve(_noStates)!.color, skYellow);
        expect(s.elevation!.resolve(_noStates), 0);
      }
      expect(filled.side!.resolve(_noStates)!.width, 3);
      expect(filled.textStyle!.resolve(_noStates)!.fontWeight, FontWeight.bold);
      for (final s in [text, elevated, outlined]) {
        expect(s.side!.resolve(_noStates)!.width, 1.25);
        expect(
          s.textStyle!.resolve(_noStates)!.fontWeight,
          isNot(FontWeight.bold),
        );
      }
    });

    test('a disabled pill is dimmed to 38 %', () {
      final side = theme.textButtonTheme.style!.side!.resolve({
        WidgetState.disabled,
      })!;
      expect(side.color.a, closeTo(0.38, 0.001));
    });

    test('the floating button is an outlined ring', () {
      final fab = theme.floatingActionButtonTheme;
      expect(fab.backgroundColor, skBlack);
      expect(fab.elevation, 0);
      expect((fab.shape! as StadiumBorder).side.width, 3);
    });

    test('a colour set for one item reaches the theme', () {
      final k = SkUiKnobs()..roles[SkRole.dialogGround.name] = 0xFF101010;
      expect(
        buildSkTheme(k, 'Montserrat').dialogTheme.backgroundColor!.toARGB32(),
        0xFF101010,
      );
    });
  });

  group('dialogs', () {
    Future<void> show(WidgetTester tester, Widget dialog) => tester.pumpWidget(
      MaterialApp(
        theme: buildSkTheme(SkUiKnobs(), 'Montserrat'),
        home: Scaffold(body: dialog),
      ),
    );

    BorderSide sideOf(WidgetTester tester, String label) => TextButtonTheme.of(
      tester.element(find.text(label)),
    ).style!.side!.resolve(_noStates)!;

    testWidgets('the action that is not a way out is the main pill', (
      tester,
    ) async {
      await show(
        tester,
        AlertDialog(
          title: const Text('Title'),
          actions: [
            TextButton(onPressed: () {}, child: const Text('Cancel')),
            TextButton(onPressed: () {}, child: const Text('Save')),
          ],
        ),
      );
      expect(sideOf(tester, 'Cancel').width, 1.25);
      expect(sideOf(tester, 'Save').width, 3);
      expect(sideOf(tester, 'Save').color, skYellow);
    });

    testWidgets('a deleting dialog confirms with a red pill', (tester) async {
      await show(
        tester,
        AlertDialog(
          title: const Text('Title'),
          actions: [
            TextButton(onPressed: () {}, child: const Text('Cancel')),
            TextButton(onPressed: () {}, child: const Text('Remove')),
          ],
        ),
      );
      expect(sideOf(tester, 'Remove').width, 3);
      expect(sideOf(tester, 'Remove').color.toARGB32(), 0xFFFF0000);
      expect(sideOf(tester, 'Cancel').color, skYellow);
    });

    testWidgets('with the 白い熊 獲得 UI off, dialogs are upstream’s own', (
      tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: AlertDialog(
              actions: [
                TextButton(onPressed: () {}, child: const Text('Save')),
              ],
            ),
          ),
        ),
      );
      expect(find.byType(TextButtonTheme), findsNothing);
    });
  });

  group('the UI page', () {
    late SkUiProvider sk;

    Future<void> open(WidgetTester tester) async {
      sk = SkUiProvider();
      tester.view.physicalSize = const Size(1080, 6000);
      tester.view.devicePixelRatio = 2.5;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider<SettingsProvider>(
              create: (_) => SettingsProvider(),
            ),
            ChangeNotifierProvider<SkUiProvider>.value(value: sk),
          ],
          child: Consumer<SkUiProvider>(
            builder: (context, sk, _) => MaterialApp(
              theme: buildSkTheme(sk.knobs, 'Montserrat'),
              home: const SkUiPage(),
            ),
          ),
        ),
      );
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('top: the settings pill, a chip per section, all folded', (
      tester,
    ) async {
      await open(tester);
      expect(find.text('App settings'), findsOneWidget);
      expect(find.byType(SkSectionIndex), findsOneWidget);
      for (final s in SkSection.values) {
        // Once on its chip, once on its heading.
        expect(find.text(s.title), findsNWidgets(2), reason: s.name);
      }
      expect(
        find.byType(SkSectionHeader),
        findsNWidgets(SkSection.values.length),
      );
      // Folded: no row of any section is built.
      expect(find.byType(SkRoleRows), findsNothing);
      expect(find.byType(SkSwitchRow), findsNothing);
      expect(find.byType(SkSliderRow), findsNothing);
      expect(
        find.byIcon(Icons.chevron_right),
        findsNWidgets(SkSection.values.length),
      );
      expect(find.byIcon(Icons.expand_more), findsNothing);
    });

    testWidgets('heading and chip carry the same icon in the same colour, '
        'and chips are as wide as their content', (tester) async {
      await open(tester);
      final p = SkPalette(sk.knobs);
      final widths = <double>{};
      for (final s in SkSection.values) {
        final chipText = find.descendant(
          of: find.byType(SkSectionIndex),
          matching: find.text(s.title),
        );
        final chip = find
            .ancestor(of: chipText, matching: find.byType(Row))
            .first;
        final chipIcon = tester.widget<Icon>(
          find.descendant(of: chip, matching: find.byType(Icon)),
        );
        final headIcon = tester.widget<Icon>(
          find
              .descendant(
                of: find.byWidgetPredicate(
                  (w) => w is SkSectionHeader && w.section == s,
                ),
                matching: find.byType(Icon),
              )
              .first,
        );
        expect(chipIcon.icon, headIcon.icon, reason: s.name);
        expect(chipIcon.color, p.section(s), reason: s.name);
        expect(headIcon.color, p.section(s), reason: s.name);
        widths.add(tester.getSize(chip).width);
      }
      expect(widths.length, greaterThan(SkSection.values.length ~/ 2));
    });

    testWidgets('a tap on a heading unfolds it, and the state is kept', (
      tester,
    ) async {
      await open(tester);
      await tester.tap(
        find
            .byType(SkSectionHeader)
            .at(SkSection.values.indexOf(SkSection.buttons)),
      );
      await tester.pump();
      expect(find.text('Main button frame'), findsOneWidget);
      expect(sk.knobs.sectionsOpen, ['buttons']);
      expect(find.byIcon(Icons.expand_more), findsOneWidget);
      // Every row of the section has an icon, never under 18 dp.
      final rows = tester.widgetList<SkColorRow>(find.byType(SkColorRow));
      expect(rows.length, SkRole.inSection(SkSection.buttons).length);
      final icon = tester.widget<Icon>(
        find
            .descendant(
              of: find.byType(SkColorRow).first,
              matching: find.byType(Icon),
            )
            .first,
      );
      expect(icon.size, greaterThanOrEqualTo(18));
    });

    testWidgets('a chip unfolds its section', (tester) async {
      await open(tester);
      await tester.tap(
        find.descendant(
          of: find.byType(SkSectionIndex),
          matching: find.text(SkSection.maintenance.title),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Reset section order'), findsOneWidget);
      expect(find.text('Reset all colours'), findsOneWidget);
      expect(sk.knobs.sectionsOpen, contains('maintenance'));
    });

    testWidgets('the sections follow the stored order', (tester) async {
      await open(tester);
      // An order stored before “App language” existed gets it first.
      sk.setSectionOrder(['maintenance', 'buttons']);
      await tester.pump();
      var headers = tester
          .widgetList<SkSectionHeader>(find.byType(SkSectionHeader))
          .map((h) => h.section)
          .toList();
      expect(headers[0], SkSection.language);
      expect(headers[1], SkSection.maintenance);
      expect(headers[2], SkSection.buttons);
      expect(headers.length, SkSection.values.length);
      // An order that names it leaves it where it was dragged.
      sk.setSectionOrder(['maintenance', 'language', 'buttons']);
      await tester.pump();
      headers = tester
          .widgetList<SkSectionHeader>(find.byType(SkSectionHeader))
          .map((h) => h.section)
          .toList();
      expect(headers[0], SkSection.maintenance);
      expect(headers[1], SkSection.language);
      sk.resetSectionOrder();
      await tester.pump();
      expect(
        tester
            .widget<SkSectionHeader>(find.byType(SkSectionHeader).first)
            .section,
        SkSection.values.first,
      );
    });

    testWidgets('the switch is the outlined one, and switching the UI off '
        'leaves only what still works', (tester) async {
      await open(tester);
      sk.setSectionOpen(SkSection.general, true);
      await tester.pump();
      expect(find.byType(SkSwitch), findsOneWidget);
      await tester.tap(find.byType(SkSwitchRow));
      await tester.pump();
      expect(sk.knobs.enabled, isFalse);
      expect(
        tester
            .widgetList<SkSectionHeader>(find.byType(SkSectionHeader))
            .map((h) => h.section),
        [
          SkSection.language,
          SkSection.eximport,
          SkSection.general,
          SkSection.maintenance,
        ],
      );
    });

    testWidgets('a role gets a colour of its own, then its default back', (
      tester,
    ) async {
      await open(tester);
      sk.setSectionOpen(SkSection.switches, true);
      await tester.pump();
      expect(find.byIcon(Icons.restart_alt), findsNothing);
      sk.setRole(SkRole.switchOnDot, const Color(0xFF00FF00));
      await tester.pump();
      expect(find.byIcon(Icons.restart_alt), findsOneWidget);
      await tester.tap(find.byIcon(Icons.restart_alt));
      await tester.pump();
      expect(sk.knobs.roles, isEmpty);
    });
  });
}
