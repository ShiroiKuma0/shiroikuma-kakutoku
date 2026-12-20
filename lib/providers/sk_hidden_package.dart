// shiroikuma-kakutoku fork: a linked local build that is hidden on the device.
//
// 白い熊 応用管理 freezes an app by hiding it (installed=true, hidden=true).
// Android leaves a hidden package out of every plain query, so the linked
// entry of such a build read "not installed": no icon, no "ours ⇒ upstream"
// name, and an installed version that no longer followed a rebuild.
//
// The linked lookup therefore asks a second time, with
// MATCH_UNINSTALLED_PACKAGES — the one flag that returns a hidden package —
// and accepts the answer only when the package is really installed for this
// user: a package removed with its data kept answers that query too, without
// FLAG_INSTALLED, and must never read as present.
//
// Only the linked package is looked up this way. The tracked app's own
// install state stays as upstream reads it.

import 'package:android_package_manager/android_package_manager.dart';
import 'package:flutter/services.dart';
import 'package:obtainium/providers/apps_provider.dart'
    show getInstalledInfo, packageManager;

/// `ApplicationInfo.FLAG_INSTALLED`.
const int skFlagInstalled = 0x00800000;

final PackageInfoFlags _hiddenToo = PackageInfoFlags({
  PMFlag.getSigningCertificates,
  PMFlag.matchUninstalledPackages,
});

const MethodChannel _channel = MethodChannel('dev.imranr.obtainium/sk');

/// Whether a package answered by the hidden-too query is installed for this
/// user (hidden), rather than removed with its data kept.
bool skIsInstalledFlag(int? applicationFlags) =>
    ((applicationFlags ?? 0) & skFlagInstalled) != 0;

/// OS info of the package an entry is linked to — also when it is hidden.
Future<PackageInfo?> skLinkedInfo(String? packageName) async {
  final seen = await getInstalledInfo(packageName);
  if (seen != null || packageName == null) return seen;
  try {
    final info = await packageManager.getPackageInfo(
      packageName: packageName,
      flags: _hiddenToo,
    );
    return skIsInstalledFlag(info?.applicationInfo?.flags) ? info : null;
  } catch (_) {
    return null;
  }
}

/// The packages that are installed for this user but hidden, which
/// [installed] — the plain listing — therefore lacks. They join the pool of
/// the linked-app picker, so a hidden local build can be linked as well.
Future<List<PackageInfo>> skHiddenPackages(List<PackageInfo> installed) async {
  try {
    final seen = {for (final p in installed) p.packageName};
    final all =
        await packageManager.getInstalledPackages(
          flags: PackageInfoFlags({PMFlag.matchUninstalledPackages}),
        ) ??
        const <PackageInfo>[];
    return all
        .where(
          (p) =>
              p.packageName != null &&
              !seen.contains(p.packageName) &&
              skIsInstalledFlag(p.applicationInfo?.flags),
        )
        .toList();
  } catch (_) {
    return const [];
  }
}

/// The launcher label of [info]. The package-manager plugin looks a label up
/// by package name without the hidden-too flag, which fails for a hidden
/// package; the fork's own channel answers then. Null where neither can (the
/// headless engine of a background check has no such channel).
Future<String?> skLinkedLabel(PackageInfo? info) async {
  final packageName = info?.packageName;
  if (packageName == null) return null;
  try {
    final label = await info?.applicationInfo?.getAppLabel();
    if (label != null) return label;
  } catch (_) {}
  try {
    return await _channel.invokeMethod<String>('hiddenAppLabel', {
      'packageName': packageName,
    });
  } catch (_) {
    return null;
  }
}

/// The icon of [info], by the same two steps as [skLinkedLabel].
Future<Uint8List?> skLinkedIcon(PackageInfo? info) async {
  final packageName = info?.packageName;
  if (packageName == null) return null;
  try {
    final icon = await info?.applicationInfo?.getAppIcon();
    if (icon != null) return icon;
  } catch (_) {}
  try {
    return await _channel.invokeMethod<Uint8List>('hiddenAppIcon', {
      'packageName': packageName,
    });
  } catch (_) {
    return null;
  }
}
