// shiroikuma-kakutoku fork: our own build of a linked entry, as published.
//
// An entry linked to one of our packages ("shiroikuma.mahojutan") is about
// our fork of the upstream it tracks, and every such fork publishes its builds
// as GitHub releases of ShiroiKuma0/shiroikuma-<name>, the repository named
// after the package. The App page shows that release prominently — the
// repository, the release, and every file it carries (APK, and a DEB or ZIP
// where the fork builds one), each with a copy button — so this reads it.
//
// Fetched when the App page opens and on its refresh, kept in memory only:
// nothing here is stored, and a failure just leaves the card without its
// release rows.

import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:obtainium/app_sources/github.dart';

/// The owner every one of our forks is published under.
const String skOurGitHubOwner = 'ShiroiKuma0';

/// The package prefix of our own builds.
const String skOurPackagePrefix = 'shiroikuma.';

/// Whether [package] is one of our own builds.
bool skIsOurPackage(String? package) =>
    package != null &&
    package.startsWith(skOurPackagePrefix) &&
    package.length > skOurPackagePrefix.length;

/// The repository of our build [package]: "shiroikuma.mahojutan" →
/// "ShiroiKuma0/shiroikuma-mahojutan".
String skOurRepoFor(String package) =>
    '$skOurGitHubOwner/${package.replaceAll('.', '-')}';

String skOurRepoUrl(String package) =>
    'https://github.com/${skOurRepoFor(package)}';

/// One file of a release.
class SkReleaseAsset {
  const SkReleaseAsset({
    required this.name,
    required this.url,
    required this.size,
    this.createdAt,
  });

  final String name;
  final String url;
  final int size;
  final DateTime? createdAt;

  /// What kind of file it is, by its ending: "APK", "DEB", "ZIP", …
  String get kind {
    final dot = name.lastIndexOf('.');
    return dot < 0 ? '' : name.substring(dot + 1).toUpperCase();
  }
}

class SkRelease {
  const SkRelease({
    required this.tag,
    required this.name,
    required this.url,
    required this.publishedAt,
    required this.assets,
  });

  final String tag;
  final String name;
  final String url;
  final DateTime? publishedAt;
  final List<SkReleaseAsset> assets;

  /// When the build was made: the time its first file went up, which the
  /// release pipeline does right after the build; the release's own time
  /// where it has no files.
  DateTime? get builtAt {
    DateTime? t;
    for (final a in assets) {
      final c = a.createdAt;
      if (c != null && (t == null || c.isBefore(t))) t = c;
    }
    return t ?? publishedAt;
  }

  /// The app's name as the release title gives it: "白い熊 魔法絨毯
  /// 10.0.6+098" → "白い熊 魔法絨毯".
  String get appName {
    final n = name.trim();
    if (n.endsWith(' $tag')) return n.substring(0, n.length - tag.length - 1);
    return n;
  }

  static SkRelease? fromJson(Object? json) {
    if (json is! Map) return null;
    final tag = json['tag_name'];
    if (tag is! String) return null;
    return SkRelease(
      tag: tag,
      name: json['name'] is String ? json['name'] as String : tag,
      url: json['html_url'] is String ? json['html_url'] as String : '',
      publishedAt: DateTime.tryParse('${json['published_at']}'),
      assets: [
        if (json['assets'] is List)
          for (final a in json['assets'] as List)
            if (a is Map && a['browser_download_url'] is String)
              SkReleaseAsset(
                name: '${a['name']}',
                url: a['browser_download_url'] as String,
                size: a['size'] is int ? a['size'] as int : 0,
                createdAt: DateTime.tryParse('${a['created_at']}'),
              ),
      ],
    );
  }
}

/// What the App page shows of our build: the newest release, and the one
/// whose tag is the version installed here (the same one when we are on the
/// newest build).
class SkOurReleases {
  const SkOurReleases({required this.latest, required this.installed});

  final SkRelease? latest;
  final SkRelease? installed;
}

final Map<String, SkOurReleases> _cache = {};

/// The last answer for [package], if one was read since the app started.
SkOurReleases? skCachedOurReleases(String package) => _cache[package];

/// Reads the releases of our build [package] from GitHub. [installedVersion]
/// is the linked package's own version name, which our tags carry verbatim.
/// Throws on a network or API failure.
Future<SkOurReleases> skFetchOurReleases(
  String package,
  String? installedVersion,
) async {
  final url =
      'https://api.github.com/repos/${skOurRepoFor(package)}/releases'
      '?per_page=30';
  final headers = await GitHub().getRequestHeaders({}, url) ?? {};
  var res = await http.get(Uri.parse(url), headers: headers);
  if ((res.statusCode == 401 || res.statusCode == 403) && headers.isNotEmpty) {
    // A token that is not good for this repository must not hide a public
    // one: ask again without it.
    res = await http.get(Uri.parse(url));
  }
  if (res.statusCode != 200) {
    throw Exception('GitHub ${res.statusCode}');
  }
  final list = [
    for (final r in jsonDecode(res.body) as List)
      if (r is Map && r['draft'] != true) ?SkRelease.fromJson(r),
  ];
  final v = installedVersion?.trim();
  final result = SkOurReleases(
    latest: list.isEmpty ? null : list.first,
    installed: v == null || v.isEmpty
        ? null
        : list.where((r) => r.tag == v).firstOrNull,
  );
  _cache[package] = result;
  return result;
}
