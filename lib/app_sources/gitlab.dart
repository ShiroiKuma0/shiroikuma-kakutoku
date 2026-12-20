import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart';
import 'package:obtainium/app_sources/github.dart';
import 'package:obtainium/custom_errors.dart';
import 'package:obtainium/providers/settings_provider.dart';
import 'package:obtainium/providers/sk_linked_version.dart';
import 'package:obtainium/providers/source_provider.dart';
import 'package:obtainium/utils/min_update_age.dart';
import 'package:obtainium/components/generated_form_model.dart';
import 'package:easy_localization/easy_localization.dart';

class GitLab extends AppSource {
  /// Whether a GitLab release-asset link is an installable Android package.
  ///
  /// GitLab package links do not always carry a file extension: for example
  /// Forkyz publishes its APK at `.../-/releases/v86/downloads/apk` under the
  /// name "Android APK Install File". Extension-only checks miss those, so
  /// package links whose name or URL mentions APK as a token are accepted too.
  static bool isApkAsset(String name, String url, String? linkType) {
    if (AppSource.isApkOrContainerFile(name) ||
        AppSource.isApkOrContainerFile(url)) {
      return true;
    }
    if (linkType != 'package') return false;
    final apkToken = RegExp(r'(^|[^a-z])apk([^a-z]|$)', caseSensitive: false);
    return apkToken.hasMatch(name) || apkToken.hasMatch(url);
  }

  // Reused for getAppNames, API URL building, search, and getRequestHeaders
  // so a single GitHub instance handles all delegated behaviour.
  final GitHub _gh = GitHub(hostChanged: true);

  GitLab({bool hostChanged = false}) {
    name = 'GitLab';
    hosts = ['gitlab.com'];
    canSearch = true;
    showReleaseDateAsVersionToggle = true;
    this.hostChanged = hostChanged;
  }

  @override
  String get versionSourceStandardLabel => tr('releaseTag');

  @override
  List<GeneratedFormItem> get sourceConfigSettingFormItems => [
    GeneratedFormTextField(
      'gitlab-creds',
      label: tr('gitlabPATLabel'),
      password: true,
      required: false,
      helpUrl:
          'https://docs.gitlab.com/user/profile/personal_access_tokens/#create-a-personal-access-token',
    ),
  ];

  @override
  List<List<GeneratedFormItem>>
  get additionalSourceAppSpecificSettingFormItems => [
    [GeneratedFormHeader(label: tr('sectionReleaseSelection'))],
    // Fork: AppSource.fallbackToOlderReleasesFormItem, greyed out while
    // commits are followed — there are no releases to fall back to then.
    [
      GeneratedFormSwitch(
        'fallbackToOlderReleases',
        label: tr('fallbackToOlderReleases'),
        value: true,
        disabledBy: const ['trackCommits'],
      ),
    ],
    // Fork: follow the project's commits instead of its releases, as the
    // GitHub source does — for upstreams we rebase onto and build ourselves
    // (see sk_linked_version.dart). Same keys, so both sources read alike.
    [
      GeneratedFormSwitch(
        'trackCommits',
        label: tr('trackCommits'),
        value: false,
        excludes: const ['fallbackToOlderReleases'],
      ),
    ],
    [
      GeneratedFormTextField(
        'trackCommitsBranch',
        label: tr('trackCommitsBranch'),
        required: false,
        hint: tr('defaultBranch'),
      ),
    ],
    [
      GeneratedFormTextField(
        'trackCommitsVersionFile',
        label: tr('trackCommitsVersionFile'),
        required: false,
        hint: 'app/build.gradle.kts',
      ),
    ],
    [
      GeneratedFormTextField(
        'trackCommitsVersionRegEx',
        label: tr('trackCommitsVersionRegEx'),
        required: false,
        hint: GitHub.skDefaultVersionFileRegEx,
        additionalValidators: [(value) => regExValidator(value)],
      ),
    ],
  ];

  @override
  bool enforceTrackOnlyFor(Map<String, dynamic> additionalSettings) =>
      enforceTrackOnly || additionalSettings['trackCommits'] == true;

  @override
  String sourceSpecificStandardizeURL(String url, {bool forSelection = false}) {
    final urlSegments = url.split('/');
    final cutOffIndex = urlSegments.indexWhere((s) => s == '-');
    url = urlSegments
        .sublist(0, cutOffIndex <= 0 ? null : cutOffIndex)
        .join('/');
    final RegExp standardUrlRegEx = RegExp(
      '^https?://(www\\.)?${getSourceRegex(hosts)}/[^/]+(/[^/]+){1,20}',
      caseSensitive: false,
    );
    final RegExpMatch? match = standardUrlRegEx.firstMatch(url);
    if (match == null) {
      throw InvalidURLError(name);
    }
    return match.group(0)!;
  }

  Future<String?> getPATIfAny(Map<String, dynamic> additionalSettings) async {
    final SettingsProvider settingsProvider = SettingsProvider();
    await settingsProvider.initializeSettings();
    final sourceConfig = await getSourceConfigValues(
      additionalSettings,
      settingsProvider,
    );
    final String? creds = sourceConfig['gitlab-creds'];
    return creds != null && creds.isNotEmpty ? creds : null;
  }

  @override
  Future<Map<String, List<String>>> search(
    String query, {
    Map<String, dynamic> querySettings = const {},
  }) async {
    final url =
        'https://${hosts[0]}/api/v4/projects?search=${Uri.encodeQueryComponent(query)}';
    final res = await sourceRequest(url, {});
    ensureHttpSuccess(res);
    final json = jsonDecode(res.body) as List<dynamic>;
    final Map<String, List<String>> results = {};
    for (var element in json) {
      results['https://${hosts[0]}/${element['path_with_namespace']}'] = [
        element['name_with_namespace'] ?? element['path_with_namespace'] ?? '',
        element['description'] ?? tr('noDescription'),
      ];
    }
    return results;
  }

  @override
  String? changeLogPageFromStandardUrl(String standardUrl) =>
      '$standardUrl/-/releases';

  @override
  Future<Map<String, String>?> getRequestHeaders(
    Map<String, dynamic> additionalSettings,
    String url, {
    bool forAPKDownload = false,
  }) async {
    // Provide headers acceptable to, e.g. Cloudflare protection
    final headers = <String, String>{};
    headers[HttpHeaders.refererHeader] = 'https://${hosts[0]}';
    return headers;
  }

  @override
  Future<String> assetUrlPrefetchModifier(
    String assetUrl,
    String standardUrl,
    Map<String, dynamic> additionalSettings,
  ) async {
    final String? pat = await getPATIfAny(
      hostChanged ? additionalSettings : {},
    );
    final String optionalAuth = (pat != null) ? 'private_token=$pat' : '';
    return optionalAuth.isEmpty
        ? assetUrl
        : '$assetUrl${Uri.parse(assetUrl).query.isEmpty ? '?' : '&'}$optionalAuth';
  }

  /// Fork: the version a file of the repo declares, read out of its text —
  /// the first group of the entry's regular expression, or of the Gradle
  /// `versionName` literal (Kotlin `= "…"` or Groovy `'…'`) when none is given. Null when nothing matches.
  static String? skVersionFromFileText(String text, String? pattern) {
    final p = pattern?.trim() ?? '';
    final RegExpMatch? match;
    try {
      match = RegExp(
        p.isEmpty ? GitHub.skDefaultVersionFileRegEx : p,
      ).firstMatch(text);
    } catch (_) {
      return null;
    }
    if (match == null) return null;
    final version = (match.groupCount >= 1 ? match.group(1) : match.group(0))
        ?.trim();
    return version == null || version.isEmpty
        ? null
        : skDisplayVersion(version);
  }

  /// Fork: the upstream version the followed commit sits on. The named version
  /// file, read at that very commit, wins; otherwise the newest release tag,
  /// then the newest tag. Best-effort throughout: the version is a label in
  /// front of the commit and never decides whether a build is current, so a
  /// failure here leaves it off instead of failing the update check.
  Future<String?> _fetchCommitUpstreamVersion(
    String projectApi,
    String sha,
    String optionalAuth,
    Map<String, dynamic> additionalSettings,
  ) async {
    final auth = optionalAuth.isEmpty ? '' : '&$optionalAuth';
    final path = (additionalSettings['trackCommitsVersionFile'] as String?)
        ?.trim();
    if (path != null && path.isNotEmpty) {
      try {
        final Response res = await sourceRequest(
          '$projectApi/repository/files/${Uri.encodeComponent(path)}/raw'
          '?ref=$sha$auth',
          additionalSettings,
        );
        if (res.statusCode == 200) {
          final version = skVersionFromFileText(
            utf8.decode(res.bodyBytes, allowMalformed: true),
            additionalSettings['trackCommitsVersionRegEx'] as String?,
          );
          if (version != null) return version;
        }
      } catch (_) {}
    }
    for (final (listPath, key) in const [
      ('releases', 'tag_name'),
      ('repository/tags', 'name'),
    ]) {
      try {
        final Response res = await sourceRequest(
          '$projectApi/$listPath?per_page=1$auth',
          additionalSettings,
        );
        if (res.statusCode != 200) continue;
        final decoded = jsonDecode(res.body);
        if (decoded is! List || decoded.isEmpty) continue;
        // A tag that is no version number is passed over, not shown.
        final version = skVersionFromTag(decoded.first?[key] as String?);
        if (version != null) return version;
      } catch (_) {}
    }
    return null;
  }

  /// Fork: the newest commit on the followed branch as a pseudo-release, its
  /// version in the form our git-versioned forks carry ([skCommitVersion]) —
  /// so "up to date" means "rebased onto this commit".
  Future<APKDetails> _fetchLatestCommitDetails(
    String standardUrl,
    Map<String, dynamic> additionalSettings,
  ) async {
    final names = _gh.getAppNames(standardUrl);
    final String projectApi =
        'https://${hosts[0]}/api/v4/projects/'
        '${Uri.encodeComponent(names.author)}%2F${Uri.encodeComponent(names.name)}';
    final String? pat = await getPATIfAny(
      hostChanged ? additionalSettings : {},
    );
    final String optionalAuth = (pat != null) ? 'private_token=$pat' : '';
    final branch = (additionalSettings['trackCommitsBranch'] as String?)
        ?.trim();
    final String query = [
      'per_page=1',
      if (branch != null && branch.isNotEmpty)
        'ref_name=${Uri.encodeQueryComponent(branch)}',
      if (optionalAuth.isNotEmpty) optionalAuth,
    ].join('&');
    final Response res = await sourceRequest(
      '$projectApi/repository/commits?$query',
      additionalSettings,
    );
    ensureHttpSuccess(res);
    final decoded = jsonDecode(res.body);
    if (decoded is! List || decoded.isEmpty) {
      throw NoReleasesError();
    }
    final commit = decoded.first;
    final String? sha = commit['id'] as String?;
    if (sha == null || sha.length < 8) {
      throw NoReleasesError();
    }
    final dateString = commit['committed_date'] ?? commit['created_at'];
    final DateTime? commitDate = dateString != null
        ? DateTime.tryParse(dateString.toString())
        : null;
    final String? upstreamVersion = await _fetchCommitUpstreamVersion(
      projectApi,
      sha,
      optionalAuth,
      additionalSettings,
    );
    return APKDetails(
      skCommitVersion(upstreamVersion, commitDate, sha),
      [],
      AppNames(names.author, names.name.split('/').last),
      releaseDate: commitDate,
      changeLog: commit['message'] as String?,
      releaseUrl: '$standardUrl/-/commit/$sha',
    );
  }

  @override
  Future<APKDetails> getLatestAPKDetails(
    String standardUrl,
    Map<String, dynamic> additionalSettings,
  ) async {
    if (additionalSettings['trackCommits'] == true) {
      try {
        return await _fetchLatestCommitDetails(standardUrl, additionalSettings);
      } catch (e) {
        rethrowOrWrapError(e);
      }
    }
    try {
      final names = _gh.getAppNames(standardUrl);
      final String projectUriComponent =
          '${Uri.encodeComponent(names.author)}%2F${Uri.encodeComponent(names.name)}';
      final String? pat = await getPATIfAny(
        hostChanged ? additionalSettings : {},
      );
      final String optionalAuth = (pat != null) ? 'private_token=$pat' : '';

      final bool trackOnly = additionalSettings['trackOnly'] == true;

      // Get project ID
      final Response res0 = await sourceRequest(
        'https://${hosts[0]}/api/v4/projects/$projectUriComponent?$optionalAuth',
        additionalSettings,
      );
      ensureHttpSuccess(res0);
      final dynamic projectJson = jsonDecode(res0.body);
      final int? projectId = projectJson['id'];
      if (projectId == null) {
        throw NoReleasesError();
      }
      final bool? projectArchived = projectJson['archived'] is bool
          ? projectJson['archived'] as bool
          : null;

      // Request data from REST API
      final String releasesPath = trackOnly ? 'repository/tags' : 'releases';
      final String query = [
        if (optionalAuth.isNotEmpty) optionalAuth,
        'per_page=100',
      ].join('&');
      final Response res = await sourceRequest(
        'https://${hosts[0]}/api/v4/projects/$projectUriComponent/$releasesPath?$query',
        additionalSettings,
      );
      ensureHttpSuccess(res);

      // Extract .apk details from received data
      Iterable<APKDetails> apkDetailsList = [];
      final decoded = jsonDecode(res.body);
      if (decoded is! List) {
        throw NoReleasesError();
      }
      final json = decoded;
      apkDetailsList = json.map((e) {
        final apkUrlsFromAssets =
            (e['assets']?['links'] as List<dynamic>? ?? [])
                .where(
                  (e) => isApkAsset(
                    e['name'] as String? ?? '',
                    (e['direct_asset_url'] ?? e['url'] ?? '') as String,
                    e['link_type'] as String?,
                  ),
                )
                .map((e) {
                  final url =
                      (e['direct_asset_url'] ?? e['url'] ?? '') as String;
                  final parsedUrl = url.isNotEmpty ? Uri.parse(url) : null;
                  return MapEntry(
                    (e['name'] ??
                            (parsedUrl != null &&
                                    parsedUrl.pathSegments.isNotEmpty
                                ? parsedUrl.pathSegments.last
                                : 'unknown'))
                        as String,
                    (e['direct_asset_url'] ?? e['url'] ?? '') as String,
                  );
                })
                .where((s) => s.key.isNotEmpty)
                .toList();
        final uploadedAPKsFromDescription = ((e['description'] ?? '') as String)
            .split('](')
            .join('\n')
            .split('.apk)')
            .join('.apk\n')
            .split('.xapk)')
            .join('.xapk\n')
            .split('.apkm)')
            .join('.apkm\n')
            .split('.apks)')
            .join('.apks\n')
            .split('\n')
            .where(
              (s) =>
                  s.startsWith('/uploads/') &&
                  AppSource.isApkOrContainerFile(s),
            )
            .map((s) => 'https://${hosts[0]}/-/project/$projectId$s')
            .map((l) => MapEntry(Uri.parse(l).pathSegments.last, l))
            .toList();
        final Map<String, String> apkUrls = {};
        for (var entry in apkUrlsFromAssets) {
          apkUrls[entry.key] = entry.value;
        }
        for (var entry in uploadedAPKsFromDescription) {
          apkUrls[entry.key] = entry.value;
        }
        final version = e['tag_name'] ?? e['name'];
        if (version == null) return null;
        final releaseDateString =
            e['released_at'] ?? e['created_at'] ?? e['commit']?['created_at'];
        final DateTime? releaseDate = releaseDateString != null
            ? DateTime.tryParse(releaseDateString.toString())
            : null;
        return APKDetails(
          version,
          apkUrls.entries.toList(),
          AppNames(names.author, names.name.split('/').last),
          releaseDate: releaseDate,
          releaseUrl:
              '$standardUrl/-/releases/${Uri.encodeComponent(version.toString())}',
        );
      }).whereType<APKDetails>();
      if (apkDetailsList.isEmpty) {
        throw NoReleasesError();
      }
      // Prefer the newest release old enough for the minimum update age; if
      // none is, keep the newest so the provider can suppress it until it ages.
      final int minAgeDays = await effectiveMinUpdateAgeDays(
        additionalSettings,
      );
      if (minAgeDays > 0) {
        final eligible = apkDetailsList
            .where((e) => !isReleaseTooYoung(e.releaseDate, minAgeDays))
            .toList();
        if (eligible.isNotEmpty) {
          apkDetailsList = eligible;
        }
      }
      var finalResult = apkDetailsList.first;

      final bool fallbackToOlderReleases =
          additionalSettings['fallbackToOlderReleases'] == true;
      if (finalResult.apkUrls.isEmpty &&
          fallbackToOlderReleases &&
          !trackOnly) {
        apkDetailsList = apkDetailsList
            .where((e) => e.apkUrls.isNotEmpty)
            .toList();
        if (apkDetailsList.isEmpty) {
          throw NoReleasesError();
        }
        finalResult = apkDetailsList.first;
      }

      if (finalResult.apkUrls.isEmpty && !trackOnly) {
        throw NoAPKError();
      }

      final jobArtifactRegex = RegExp(
        '^${RegExp.escape(standardUrl)}/-/jobs/[0-9]+/artifacts/file/[^/]+',
      );
      finalResult = finalResult.copyWith(
        isArchived: projectArchived,
        apkUrls: finalResult.apkUrls.map((apkUrl) {
          if (jobArtifactRegex.hasMatch(apkUrl.value)) {
            return MapEntry(
              apkUrl.key,
              apkUrl.value.replaceFirst('/file/', '/raw/'),
            );
          } else {
            return apkUrl;
          }
        }).toList(),
      );

      return finalResult;
    } catch (e) {
      rethrowOrWrapError(e);
    }
  }
}
