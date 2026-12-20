// shiroikuma-kakutoku fork: the App page of an entry linked to one of our own
// builds ("白い熊 魔法絨毯 ⇒ Flying Carpet").
//
// Such an entry is about our fork, so the page leads with it (白い熊,
// 2026-12-16, variant 2.1 with the band 1.3): a band with both versions large
// — ours with the time it was built, upstream's with the time it was
// published, a new upstream version in orange — then our build in a framed
// card (the repository, the release, every file of it with its size, each
// with a copy button), then the upstream in a plain card (its repository and
// app ID, each with a copy button, and the download of its release asset).
//
// Only for our own packages ("shiroikuma.…"): an entry linked to someone
// else's build keeps the page as it was.

import 'dart:async';

import 'package:easy_localization/easy_localization.dart';
import 'package:obtainium/components/ui_widgets.dart';
import 'package:obtainium/providers/apps_provider.dart';
import 'package:obtainium/providers/sk_linked_version.dart';
import 'package:obtainium/providers/sk_our_release.dart';
import 'package:obtainium/providers/sk_ui_provider.dart';
import 'package:obtainium/sk_material.dart';
import 'package:obtainium/sk_strings.dart';
import 'package:obtainium/utils/format_utils.dart';
import 'package:obtainium/utils/locale_utils.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher_string.dart';

/// Whether [app]'s page takes this layout: linked to one of our packages.
bool skShowsOurBuild(AppInMemory? app) =>
    app != null && skIsOurPackage(skLinkedPackage(app.app));

/// A time in full, local: "2026-12-08 11:55:23".
String skFullTime(DateTime t) => t.toLocal().toString().split('.').first;

class SkLinkedHead extends StatefulWidget {
  const SkLinkedHead({
    super.key,
    required this.app,
    required this.ourIcon,
    required this.refreshTick,
    this.notes = const [],
    this.onChanges,
    this.onDownloadAssets,
    this.hasAssets = false,
  });

  final AppInMemory app;
  final Widget ourIcon;

  /// Raised by the page on every refresh: the releases are read again.
  final int refreshTick;
  final List<Widget> notes;
  final VoidCallback? onChanges;
  final VoidCallback? onDownloadAssets;
  final bool hasAssets;

  @override
  State<SkLinkedHead> createState() => _SkLinkedHeadState();
}

class _SkLinkedHeadState extends State<SkLinkedHead> {
  SkOurReleases? _releases;
  bool _loading = false;
  bool _failed = false;

  String get _package => skLinkedPackage(widget.app.app)!;

  @override
  void initState() {
    super.initState();
    _releases = skCachedOurReleases(_package);
    unawaited(_load());
  }

  @override
  void didUpdateWidget(SkLinkedHead old) {
    super.didUpdateWidget(old);
    if (old.refreshTick != widget.refreshTick ||
        old.app.linkedInfo?.versionName != widget.app.linkedInfo?.versionName) {
      unawaited(_load());
    }
  }

  Future<void> _load() async {
    setState(() => _loading = true);
    try {
      final r = await skFetchOurReleases(
        _package,
        widget.app.linkedInfo?.versionName,
      );
      if (!mounted) return;
      setState(() {
        _releases = r;
        _failed = false;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _failed = true;
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _band(context),
          ...widget.notes,
          const SizedBox(height: 10),
          _ourCard(context),
          const SizedBox(height: 10),
          _upstreamCard(context),
        ],
      ),
    );
  }

  // ---- The version band ----

  Widget _band(BuildContext context) {
    final p = SkPalette.of(context);
    final tt = Theme.of(context).textTheme;
    final app = widget.app;
    final isNew = skIsOutdated(app.app);
    final mark = isNew ? p[SkRole.linkNew] : p[SkRole.linkCurrent];
    final raw = app.linkedInfo?.versionName;
    final built = _releases?.installed?.builtAt;
    final installedMs = app.linkedInfo?.lastUpdateTime;
    final ourTime = built != null
        ? SkStr.linkBuilt.f([skFullTime(built)])
        : installedMs != null
        ? SkStr.linkInstalledAt.f([
            skFullTime(DateTime.fromMillisecondsSinceEpoch(installedMs)),
          ])
        : '';
    final upTime = app.app.releaseDate != null
        ? SkStr.linkReleased.f([skFullTime(app.app.releaseDate!)])
        : '';
    final small = tt.bodySmall?.copyWith(
      color: Theme.of(context).colorScheme.onSurfaceVariant,
    );
    final big = tt.headlineSmall?.copyWith(fontWeight: FontWeight.w800);
    Widget column(String label, String version, String time, {Color? ink}) =>
        Expanded(
          child: Column(
            children: [
              Text(label, style: small?.copyWith(color: ink)),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(version, style: big?.copyWith(color: ink)),
              ),
              Text(time, style: small, textAlign: TextAlign.center),
            ],
          ),
        );
    final k = context.watch<SkUiProvider>().knobs;
    return Container(
      padding: const EdgeInsets.fromLTRB(8, 10, 8, 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: mark, width: 3),
        boxShadow: isNew && k.filterGlow > 0
            ? [
                BoxShadow(
                  color: mark.withValues(alpha: 0.35),
                  blurRadius: k.filterGlow,
                ),
              ]
            : null,
      ),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              column(
                SkStr.linkOurs.t,
                raw == null ? SkStr.linkNotInstalled.t : skDisplayVersion(raw),
                ourTime,
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: Icon(
                  isNew ? Icons.arrow_forward_rounded : Icons.check_rounded,
                  size: 32,
                  color: mark,
                ),
              ),
              column(
                isNew ? SkStr.linkUpstreamNew.t : SkStr.linkUpstreamSmall.t,
                skDisplayVersion(app.app.latestVersion),
                upTime,
                ink: isNew ? mark : null,
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            [
              isNew ? SkStr.linkNewVersion.t : SkStr.linkUpToDate.t,
              tr(
                'lastUpdateCheckX',
                args: [
                  app.app.lastUpdateCheck == null
                      ? tr('never')
                      : skFullTime(app.app.lastUpdateCheck!),
                ],
              ),
            ].join(' · '),
            textAlign: TextAlign.center,
            style: small?.copyWith(color: mark),
          ),
        ],
      ),
    );
  }

  // ---- Our build ----

  Widget _ourCard(BuildContext context) {
    final p = SkPalette.of(context);
    final tt = Theme.of(context).textTheme;
    final k = context.watch<SkUiProvider>().knobs;
    final frame = p[SkRole.linkOurFrame];
    final app = widget.app;
    final repo = skOurRepoUrl(_package);
    final latest = _releases?.latest;
    final installed = _releases?.installed;
    final raw = app.linkedInfo?.versionName;
    final name = latest?.appName ?? app.linkedLabel ?? _package;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: frame, width: 3),
        boxShadow: k.filterGlow > 0
            ? [
                BoxShadow(
                  color: frame.withValues(alpha: 0.25),
                  blurRadius: k.filterGlow,
                ),
              ]
            : null,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle(context, SkStr.linkOurBuild.t, frame),
          Row(
            children: [
              widget.ourIcon,
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      SkStr.linkPackageInstalled.f([
                        _package,
                        raw == null
                            ? SkStr.linkNotInstalled.t
                            : skDisplayVersion(raw),
                      ]),
                      style: tt.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              _roundButton(
                context,
                Icons.open_in_new,
                SkStr.linkOpen.t,
                () => _open(repo),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SkLinkRow(
            kind: SkStr.linkGitHub.t,
            kindColor: frame,
            text: repo.replaceFirst('https://', ''),
            url: repo,
            copy: repo,
          ),
          if (latest != null) ...[
            SkLinkRow(
              kind: SkStr.linkRelease.t,
              kindColor: frame,
              text: latest.tag,
              url: latest.url,
              copy: latest.url,
              sub: latest.publishedAt == null
                  ? null
                  : SkStr.linkPublished.f([skFullTime(latest.publishedAt!)]),
            ),
            if (raw != null && installed?.tag != latest.tag)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(
                  SkStr.linkNotNewest.f([latest.tag]),
                  style: tt.bodySmall?.copyWith(color: p[SkRole.linkNew]),
                ),
              ),
            for (final a in latest.assets)
              SkLinkRow(
                kind: a.kind,
                kindColor: switch (a.kind) {
                  'APK' => p[SkRole.linkKindApk],
                  'DEB' => p[SkRole.linkKindDeb],
                  'ZIP' => p[SkRole.linkKindZip],
                  _ => p[SkRole.linkKindOther],
                },
                text: a.name,
                url: a.url,
                copy: a.url,
                sub: formatBytes(a.size),
              ),
          ] else if (_loading)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(SkStr.linkLoading.t, style: tt.bodySmall),
            )
          else if (_failed || _releases != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Text(
                SkStr.linkNoRelease.f([skOurRepoFor(_package)]),
                style: tt.bodySmall,
              ),
            ),
        ],
      ),
    );
  }

  // ---- Upstream ----

  Widget _upstreamCard(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    final dim = cs.onSurfaceVariant;
    final app = widget.app;
    final sub = [
      tr('byX', args: [app.author]),
      '${tr('latest')} ${skDisplayVersion(app.app.latestVersion)}',
    ].join(' · ');
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 6),
      decoration: BoxDecoration(
        color: Theme.of(context).cardColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: cs.outlineVariant, width: 1.25),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _cardTitle(context, SkStr.linkUpstream.t, dim),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      app.app.finalName,
                      style: tt.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(sub, style: tt.bodySmall?.copyWith(color: dim)),
                    if (widget.onChanges != null)
                      InkWell(
                        onTap: widget.onChanges,
                        child: Text(
                          tr('changes'),
                          style: tt.bodySmall?.copyWith(
                            color: cs.primary,
                            fontStyle: FontStyle.italic,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              _roundButton(
                context,
                Icons.open_in_new,
                SkStr.linkOpen.t,
                () => _open(app.app.url),
              ),
            ],
          ),
          const SizedBox(height: 6),
          SkLinkRow(
            kind: app.sourceType ?? tr('appSource'),
            kindColor: dim,
            text: app.app.url.replaceFirst('https://', ''),
            url: app.app.url,
            copy: app.app.url,
          ),
          SkLinkRow(
            kind: SkStr.linkAppId.t,
            kindColor: dim,
            text: app.app.id,
            copy: app.app.id,
          ),
          if (widget.hasAssets)
            Center(
              child: TextButton.icon(
                onPressed: widget.onDownloadAssets,
                icon: const Icon(Icons.download_outlined, size: 18),
                label: Text(
                  tr(
                    'downloadX',
                    args: [lowerCaseIfEnglish(tr('releaseAsset'))],
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _cardTitle(BuildContext context, String text, Color color) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: Text(
      text.toUpperCase(),
      style: Theme.of(context).textTheme.labelSmall?.copyWith(
        color: color,
        fontWeight: FontWeight.w700,
        letterSpacing: 1.2,
      ),
    ),
  );
}

void _open(String url) =>
    unawaited(launchUrlString(url, mode: LaunchMode.externalApplication));

Widget _roundButton(
  BuildContext context,
  IconData icon,
  String tooltip,
  VoidCallback onTap,
) {
  final c = Theme.of(context).colorScheme.primary;
  return Tooltip(
    message: tooltip,
    child: InkWell(
      customBorder: const CircleBorder(),
      onTap: onTap,
      child: Container(
        width: 36,
        height: 36,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: c, width: 1.25),
        ),
        child: Icon(icon, size: 18, color: c),
      ),
    ),
  );
}

/// One row: what it is (a small outlined tag in its colour), the text — a
/// link when it has [url] — with a line under it, and a copy button.
class SkLinkRow extends StatelessWidget {
  const SkLinkRow({
    super.key,
    required this.kind,
    required this.kindColor,
    required this.text,
    required this.copy,
    this.url,
    this.sub,
  });

  final String kind;
  final Color kindColor;
  final String text;
  final String copy;
  final String? url;
  final String? sub;

  @override
  Widget build(BuildContext context) {
    final tt = Theme.of(context).textTheme;
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: cs.outlineVariant, width: 0.5)),
      ),
      child: Row(
        children: [
          Container(
            constraints: const BoxConstraints(minWidth: 54),
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: kindColor, width: 1.25),
            ),
            child: Text(
              kind,
              textAlign: TextAlign.center,
              style: tt.labelSmall?.copyWith(
                color: kindColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                url == null
                    ? Text(text, style: tt.bodyMedium)
                    : InkWell(
                        onTap: () => _open(url!),
                        child: Text(
                          text,
                          style: tt.bodyMedium?.copyWith(
                            fontStyle: FontStyle.italic,
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                if (sub != null)
                  Text(
                    sub!,
                    style: tt.bodySmall?.copyWith(color: cs.onSurfaceVariant),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          if (url != null) ...[
            _roundButton(
              context,
              Icons.share,
              SkStr.linkShare.t,
              () =>
                  unawaited(SharePlus.instance.share(ShareParams(text: copy))),
            ),
            const SizedBox(width: 6),
          ],
          _roundButton(
            context,
            Icons.copy,
            SkStr.linkCopy.t,
            () => unawaited(copyToClipboard(context, copy)),
          ),
        ],
      ),
    );
  }
}
