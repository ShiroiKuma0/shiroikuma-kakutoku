import 'package:flutter_test/flutter_test.dart';
import 'package:obtainium/app_sources/github.dart';

void main() {
  const release = {'prerelease': false, 'draft': false};
  const prerelease = {'prerelease': true, 'draft': false};
  const draft = {'prerelease': false, 'draft': true};

  bool excluded(Map<String, bool> r, {bool pre = false, bool drafts = false}) =>
      isReleaseExcluded(r, includePrereleases: pre, includeDrafts: drafts);

  test('skips drafts unless they are included', () {
    expect(excluded(draft), isTrue);
    expect(excluded(draft, drafts: true), isFalse);
  });

  test('keeps the prerelease setting independent of drafts', () {
    expect(excluded(prerelease), isTrue);
    expect(excluded(prerelease, pre: true), isFalse);
    expect(excluded(prerelease, drafts: true), isTrue);
  });

  test('never skips a published release', () {
    expect(excluded(release), isFalse);
  });

  // Fork: a tag pattern decides by the tag alone, ignoring the flag both ways
  // (Keepass2Android, 2026-12-14).
  group('release tag pattern', () {
    final pattern = RegExp(r'^v\d+\.\d+-r\d+$');
    bool tagExcluded(String tag, {required bool pre, bool include = false}) =>
        isReleaseExcluded(
          {'tag_name': tag, 'prerelease': pre, 'draft': false},
          includePrereleases: include,
          includeDrafts: false,
          tagRegex: pattern,
        );

    test('drops a flagged pre-release whose tag does not match', () {
      expect(tagExcluded('v1.17-pre0-s3', pre: true, include: true), isTrue);
      expect(tagExcluded('v1.17-pre0', pre: true, include: true), isTrue);
    });

    test('keeps a real release that is wrongly flagged', () {
      expect(tagExcluded('v1.16-r1', pre: true), isFalse);
    });

    test('keeps an unflagged release that matches', () {
      expect(tagExcluded('v1.16-r2', pre: false), isFalse);
    });

    test('drops an unflagged release that does not match', () {
      expect(tagExcluded('v1.17-pre1', pre: false), isTrue);
    });

    test('still skips drafts', () {
      expect(
        isReleaseExcluded(
          {'tag_name': 'v1.16-r2', 'prerelease': false, 'draft': true},
          includePrereleases: true,
          includeDrafts: false,
          tagRegex: pattern,
        ),
        isTrue,
      );
    });
  });
}
