// shiroikuma-kakutoku fork: the version rules of linked, git-pinned builds.

import 'package:flutter_test/flutter_test.dart';
import 'package:obtainium/app_sources/gitlab.dart';
import 'package:obtainium/models/app.dart';
import 'package:obtainium/providers/sk_linked_version.dart';

App _app(String? installed, String latest, {bool linked = true}) => App(
  id: 'id',
  url: 'https://gitlab.com/AuroraOSS/AuroraStore',
  author: 'AuroraOSS',
  name: 'Aurora Store',
  installedVersion: installed,
  latestVersion: latest,
  preferredApkIndex: 0,
  additionalSettings: {if (linked) skLinkedPackageKey: 'shiroikuma.mise'},
);

void main() {
  group('skCommitVersion', () {
    final committed = DateTime.parse('2026-11-28T09:05:28+01:00');

    test('writes the form the forks are pinned to, in UTC', () {
      expect(
        skCommitVersion('4.8.5', committed, '5bfabd01c0ffee'),
        '4.8.5+2026-11-28.08-05.g5bfabd01',
      );
    });

    test('leaves out what is unknown', () {
      expect(
        skCommitVersion(null, committed, '5bfabd01c0ffee'),
        '2026-11-28.08-05.g5bfabd01',
      );
      expect(skCommitVersion('4.8.5', null, '5bfabd01'), '4.8.5+g5bfabd01');
    });

    test('names a commit the comparison finds', () {
      expect(
        skExtractCommits(skCommitVersion('4.8.5', committed, '5bfabd01c0ff')),
        ['5bfabd01'],
      );
      expect(skExtractCommits(skCommitVersion('4.8.5', null, '5bfabd01')), [
        '5bfabd01',
      ]);
    });
  });

  group('skGitPinBase', () {
    test('reads the upstream version under every form of the pin', () {
      expect(skGitPinBase('4.8.5+2026-11-28.08-05.g5bfabd01'), '4.8.5');
      expect(skGitPinBase('6.3.0-alpha.2026-07-30.g5c0ed6a3'), '6.3.0-alpha');
      expect(skGitPinBase('6.3.0-alpha.g6441c21e'), '6.3.0-alpha');
      expect(skGitPinBase('0.25.1.2026-07-30.gfea7a050.gab12cd34'), '0.25.1');
    });

    test('is null without a pin, or with nothing but one', () {
      expect(skGitPinBase('4.8.5'), isNull);
      expect(skGitPinBase('2026-07-30.g5c0ed6a3'), isNull);
      expect(skGitPinBase('20260801'), isNull);
    });
  });

  group('skIsOutdated', () {
    const pinned = '4.8.5+2026-11-28.08-05.g5bfabd01';

    test('a pinned build is current against the release it sits on', () {
      expect(skIsOutdated(_app(pinned, '4.8.5')), isFalse);
      expect(skIsOutdated(_app(pinned, 'v4.8.5')), isFalse);
      expect(skIsOutdated(_app(pinned, '4.8.4')), isFalse);
    });

    test('a release above the pinned version brings the entry back', () {
      expect(skIsOutdated(_app(pinned, '4.8.6')), isTrue);
      expect(skIsOutdated(_app(pinned, '5.0')), isTrue);
    });

    test('an entry that is not linked keeps the plain rule', () {
      expect(skIsOutdated(_app(pinned, '4.8.5', linked: false)), isTrue);
    });

    test('commit identity decides when both sides name a commit', () {
      expect(
        skIsOutdated(_app(pinned, '4.8.5+2026-11-28.08-05.g5bfabd01')),
        isFalse,
      );
      // The older spelling of the same commit.
      expect(skIsOutdated(_app(pinned, '4.8.5.2026-11-28.g5bfabd01')), isFalse);
      expect(
        skIsOutdated(_app(pinned, '4.8.5+2026-11-30.14-58.geef98fb5')),
        isTrue,
      );
    });
  });

  group('skBorrowPinBase', () {
    test('a bare followed commit takes the installed build\'s base', () {
      expect(
        skBorrowPinBase(
          '2026-12-08.13-01.g4caafe89',
          '1.03.01+2026-12-08.07-49.gaa6ae9b6',
        ),
        '1.03.01+2026-12-08.13-01.g4caafe89',
      );
    });
    test('a commit that has a version, or a plain release, stays', () {
      const installed = '1.03.01+2026-12-08.07-49.gaa6ae9b6';
      expect(
        skBorrowPinBase('1.04+2026-12-08.13-01.g4caafe89', installed),
        '1.04+2026-12-08.13-01.g4caafe89',
      );
      expect(skBorrowPinBase('1.04', installed), '1.04');
    });
    test('nothing to borrow leaves it as it is', () {
      const latest = '2026-12-08.13-01.g4caafe89';
      expect(skBorrowPinBase(latest, null), latest);
      expect(skBorrowPinBase(latest, '2026-12-08.07-49.gaa6ae9b6'), latest);
      expect(skBorrowPinBase(latest, '1.03.01'), latest);
    });
  });

  group('skVersionFromTag', () {
    test('a version tag is the version, without its v', () {
      expect(skVersionFromTag('v0.2.79'), '0.2.79');
      expect(skVersionFromTag(' 4.8.5 '), '4.8.5');
      expect(skVersionFromTag('20260731-01'), '20260731-01');
    });

    test('a tag that is no version number gives no prefix', () {
      expect(skVersionFromTag('ttn-vms-21-2-B4'), isNull);
      expect(skVersionFromTag('mh-e-doc-8.5'), isNull);
      expect(skVersionFromTag('vms'), isNull);
      expect(skVersionFromTag(''), isNull);
      expect(skVersionFromTag(null), isNull);
    });
  });

  group('skStripIsUnusual', () {
    const raw = '32.0.50+2026-12-02.08-49.g2bdf5612+007';

    test('taking off the build counter is the usual case', () {
      expect(skStripIsUnusual(raw, _app(null, '1')), isFalse);
      expect(skStripIsUnusual('4.8.5', _app(null, '1')), isFalse);
    });

    test('a pattern of the entry that strips more, or nothing, is not', () {
      final more = _app(null, '1')
        ..additionalSettings[skLinkedStripKey] = r'\+.*$';
      expect(skStripIsUnusual(raw, more), isTrue);
      final nothing = _app(null, '1')
        ..additionalSettings[skLinkedStripKey] = 'zzz';
      expect(skStripIsUnusual(raw, nothing), isTrue);
    });
  });

  group('GitLab.skVersionFromFileText', () {
    const gradle = 'android {\n  versionName = "4.8.5"\n  versionCode = 73\n}';

    test('reads the Gradle literal by default', () {
      expect(GitLab.skVersionFromFileText(gradle, null), '4.8.5');
      expect(GitLab.skVersionFromFileText(gradle, '  '), '4.8.5');
    });

    test('reads a Groovy build file by default too', () {
      const groovy =
          "defaultConfig {\n        versionCode 374\n        versionName '1.1.37'\n}";
      expect(GitLab.skVersionFromFileText(groovy, null), '1.1.37');
      expect(GitLab.skVersionFromFileText('versionName "2.0"', null), '2.0');
      expect(GitLab.skVersionFromFileText("versionName = '3.1'", null), '3.1');
    });

    test('follows the entry\'s own expression', () {
      expect(
        GitLab.skVersionFromFileText('VERSION=v1.2.3', r'VERSION=(\S+)'),
        '1.2.3',
      );
    });

    test('is null when nothing matches or the expression is broken', () {
      expect(GitLab.skVersionFromFileText('nothing here', null), isNull);
      expect(GitLab.skVersionFromFileText(gradle, '('), isNull);
    });
  });
}
