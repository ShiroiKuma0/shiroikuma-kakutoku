// shiroikuma-kakutoku fork: the one look of every list that is narrowed
// (black-yellow-theme skill, "Filters", settled 2026-12-15).
//
// From the top: the search field with the count "found / total", a ✕ that
// clears every filter and the ⋮ of the screen's other actions; the share bar
// of the exclusive states, a tap on a segment choosing that state; the filter
// row — 族 at the left, what is on as tokens in the middle (or the pinned
// filters as thin chips while nothing is on), the fold button at the right
// with the number of things on; and the fold-under, a framed panel in place
// under the row with one line per group, which stays open until it is folded.
//
// Held and carried, a chip moves within its group, a group line moves by its
// heading, and a chip carried up into the row is pinned there (carried back
// down, unpinned). Held and let go, a chip says what it does. The order, the
// pins, and the open state and size of the fold-under are kept per screen in
// the UI settings (SkUiKnobs.filterLayouts), so they travel in the export.
//
// No colour and no measure is written here: every one is a role or a knob of
// the UI page's section "Filters".

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:obtainium/sk_material.dart';
import 'package:obtainium/pages/sk_ui_page.dart';
import 'package:obtainium/providers/sk_ui_provider.dart';
import 'package:obtainium/sk_strings.dart';
import 'package:obtainium/sk_theme.dart';
import 'package:provider/provider.dart';

// ---------------------------------------------------------------------------
// What a screen hands in
// ---------------------------------------------------------------------------

/// One filter chip of the fold-under (and, pinned, of the row).
class SkFilterChipData {
  const SkFilterChipData({
    required this.id,
    required this.icon,
    required this.label,
    required this.color,
    required this.on,
    required this.onTap,
    required this.explain,
    this.count,
    this.fixed = false,
  });

  /// Unique on the screen: `group.chip`.
  final String id;
  final IconData icon;
  final String label;
  final Color color;
  final bool on;
  final VoidCallback onTap;

  /// What it does, shown when it is held and let go.
  final String explain;
  final int? count;

  /// Stays first in its group, and is never pinned ("All").
  final bool fixed;
}

/// One group line of the fold-under.
class SkFilterGroupData {
  const SkFilterGroupData({
    required this.id,
    required this.icon,
    required this.label,
    required this.color,
    required this.chips,
    this.fixedFirst = false,
    this.fixedLast = false,
  });

  final String id;
  final IconData icon;
  final String label;
  final Color color;
  final List<SkFilterChipData> chips;

  /// "State" stays first and "Sort by" last.
  final bool fixedFirst;
  final bool fixedLast;
}

/// What is on, as a token of the row.
class SkFilterToken {
  const SkFilterToken({
    required this.id,
    required this.icon,
    required this.label,
    required this.color,
    required this.onRemove,
  });

  final String id;
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onRemove;
}

/// One exclusive state of the share bar.
class SkShareSegment {
  const SkShareSegment({
    required this.id,
    required this.icon,
    required this.label,
    required this.color,
    required this.count,
  });

  final String id;
  final IconData icon;
  final String label;
  final Color color;
  final int count;
}

// ---------------------------------------------------------------------------
// The stored arrangement
// ---------------------------------------------------------------------------

/// The arrangement of one screen's filters: the order of the groups and of
/// the chips in each, the pins, and the fold-under's open state and size.
/// Reads and writes SkUiProvider; [onChanged] rebuilds the screen.
class SkFilterLayout {
  SkFilterLayout({
    required this.screen,
    required this.defaultPins,
    required this.onChanged,
  });

  final String screen;
  final List<String> defaultPins;
  final VoidCallback onChanged;

  // The order while something is in the air; null otherwise.
  List<String>? _liveGroups;
  final Map<String, List<String>> _liveChips = {};
  List<String>? _livePins;

  Map<String, dynamic> _read(BuildContext c) =>
      c.read<SkUiProvider>().filterLayout(screen);

  void _write(BuildContext c, String key, Object? value) {
    final l = Map<String, dynamic>.from(_read(c));
    if (value == null) {
      l.remove(key);
    } else {
      l[key] = value;
    }
    c.read<SkUiProvider>().setFilterLayout(screen, l);
    onChanged();
  }

  bool isOpen(BuildContext c) => _read(c)['open'] == true;
  void setOpen(BuildContext c, bool v) => _write(c, 'open', v);

  bool showsAll(BuildContext c) => _read(c)['all'] == true;
  void setShowsAll(BuildContext c, bool v) => _write(c, 'all', v);

  List<String> pins(BuildContext c) {
    if (_livePins != null) return _livePins!;
    final stored = _read(c)['pins'];
    return stored is List ? stored.whereType<String>().toList() : defaultPins;
  }

  /// [groups] in the stored order, a group it does not name yet in its own
  /// place; "first" and "last" groups stay where they are.
  List<SkFilterGroupData> orderGroups(
    BuildContext c,
    List<SkFilterGroupData> groups,
  ) {
    final stored = _liveGroups ?? _storedList(c, 'groups');
    return _ordered(groups, (g) => g.id, stored, (g) {
      if (g.fixedFirst) return -1;
      if (g.fixedLast) return 1;
      return 0;
    });
  }

  List<SkFilterChipData> orderChips(BuildContext c, SkFilterGroupData g) {
    final stored = _liveChips[g.id] ?? _storedChips(c)[g.id] ?? const [];
    return _ordered(g.chips, (ch) => ch.id, stored, (ch) => ch.fixed ? -1 : 0);
  }

  static List<T> _ordered<T>(
    List<T> items,
    String Function(T) id,
    List<String> stored,
    int Function(T) pin,
  ) {
    final first = items.where((e) => pin(e) < 0).toList();
    final last = items.where((e) => pin(e) > 0).toList();
    final free = items.where((e) => pin(e) == 0).toList();
    final placed = <T>[
      for (final s in stored) ...free.where((e) => id(e) == s),
    ];
    // A new item goes where it stands by default: after its default
    // predecessor that is already placed.
    for (final e in free) {
      if (placed.contains(e)) continue;
      final i = free.indexOf(e);
      var at = 0;
      for (var j = i - 1; j >= 0; j--) {
        final k = placed.indexOf(free[j]);
        if (k >= 0) {
          at = k + 1;
          break;
        }
      }
      placed.insert(at, e);
    }
    return [...first, ...placed, ...last];
  }

  List<String> _storedList(BuildContext c, String key) {
    final v = _read(c)[key];
    return v is List ? v.whereType<String>().toList() : const [];
  }

  Map<String, List<String>> _storedChips(BuildContext c) {
    final v = _read(c)['chips'];
    if (v is! Map) return const {};
    return {
      for (final e in v.entries)
        if (e.key is String && e.value is List)
          e.key as String: (e.value as List).whereType<String>().toList(),
    };
  }

  // ---- Moves ----

  void liveMoveGroup(
    BuildContext c,
    List<SkFilterGroupData> groups,
    String dragged,
    String target,
  ) {
    final order = _liveGroups ??= orderGroups(
      c,
      groups,
    ).map((g) => g.id).toList();
    _move(order, dragged, target);
    onChanged();
  }

  void liveMoveChip(
    BuildContext c,
    SkFilterGroupData g,
    String dragged,
    String target,
  ) {
    final order = _liveChips[g.id] ??= orderChips(
      c,
      g,
    ).map((ch) => ch.id).toList();
    _move(order, dragged, target);
    onChanged();
  }

  void liveMovePin(BuildContext c, String dragged, String target) {
    final order = _livePins ??= [...pins(c)];
    _move(order, dragged, target);
    onChanged();
  }

  static void _move(List<String> order, String dragged, String target) {
    if (dragged == target) return;
    final to = order.indexOf(target);
    if (to < 0 || !order.contains(dragged)) return;
    order
      ..remove(dragged)
      ..insert(to, dragged);
  }

  /// The end of a drag: whatever moved is stored.
  void commit(BuildContext c) {
    final l = Map<String, dynamic>.from(_read(c));
    if (_liveGroups != null) l['groups'] = _liveGroups;
    if (_liveChips.isNotEmpty) {
      l['chips'] = {..._storedChips(c), ..._liveChips};
    }
    if (_livePins != null) l['pins'] = _livePins;
    _liveGroups = null;
    _liveChips.clear();
    _livePins = null;
    c.read<SkUiProvider>().setFilterLayout(screen, l);
    onChanged();
  }

  void pin(BuildContext c, String id) {
    final p = [...pins(c)];
    if (p.contains(id)) return;
    _write(c, 'pins', p..add(id));
  }

  void unpin(BuildContext c, String id) {
    _write(c, 'pins', [...pins(c)]..remove(id));
  }
}

/// What is carried: a chip (from the fold-under or from the row) or a group
/// line by its heading.
class _Carried {
  const _Carried.chip(this.id, this.group, {required this.fromRow})
    : isGroup = false;
  const _Carried.group(this.id) : group = '', fromRow = false, isGroup = true;

  final String id;
  final String group;
  final bool fromRow;
  final bool isGroup;
}

// ---------------------------------------------------------------------------
// Look
// ---------------------------------------------------------------------------

/// The frame of a filter chip or token: thick, coloured and glowing when on;
/// thin and dim when off. Never a fill.
BoxDecoration skFilterFrame(
  BuildContext context,
  Color color, {
  required bool on,
  bool round = false,
}) {
  final k = context.watch<SkUiProvider>().knobs;
  final p = SkPalette.of(context);
  final glow = on && k.filterGlow > 0;
  return BoxDecoration(
    shape: round ? BoxShape.circle : BoxShape.rectangle,
    borderRadius: round ? null : BorderRadius.circular(999),
    border: Border.all(
      color: on ? color : p[SkRole.filterOffFrame],
      width: on ? k.filterOnFrame : k.filterOffFrame,
    ),
    boxShadow: glow
        ? [
            BoxShadow(
              color: color.withValues(alpha: 0.45),
              blurRadius: k.filterGlow,
            ),
          ]
        : null,
  );
}

TextStyle? _chipText(BuildContext context, {bool bold = false}) =>
    Theme.of(context).textTheme.bodyMedium?.copyWith(
      fontSize: 13,
      height: 1.15,
      fontWeight: bold ? FontWeight.bold : FontWeight.normal,
      color: SkPalette.of(context)[SkRole.filterLabel],
      decoration: TextDecoration.none,
    );

/// A chip: icon in its colour, label, and the count where there is one.
class SkFilterChip extends StatelessWidget {
  const SkFilterChip({
    super.key,
    required this.icon,
    required this.label,
    required this.color,
    required this.on,
    this.count,
    this.onTap,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final Color color;
  final bool on;
  final int? count;
  final VoidCallback? onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final p = SkPalette.of(context);
    final text = _chipText(context, bold: on);
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: skFilterFrame(context, color, on: on),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: color),
            const SizedBox(width: 5),
            Text(label, style: text),
            if (count != null) ...[
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 7),
                width: 1,
                height: 14,
                color: p[SkRole.filterOffFrame],
              ),
              Text(
                '$count',
                style: text?.copyWith(fontWeight: FontWeight.bold),
              ),
            ],
            ?trailing,
          ],
        ),
      ),
    );
  }
}

/// Says what a filter does, with a way to the UI page — as every control
/// held and let go.
Future<void> showSkFilterExplain(
  BuildContext context, {
  required String title,
  required String body,
}) {
  return showDialog<void>(
    context: context,
    builder: (ctx) => AlertDialog(
      title: Text(title),
      content: Text(body),
      actions: [
        TextButton(
          onPressed: () {
            Navigator.of(ctx).pop();
            Navigator.of(
              context,
            ).push(MaterialPageRoute(builder: (_) => const SkUiPage()));
          },
          child: Text(SkStr.filterUiPage.t),
        ),
        TextButton(
          onPressed: () => Navigator.of(ctx).pop(),
          child: Text(SkStr.filterClose.t),
        ),
      ],
    ),
  );
}

/// A chip that can be carried: held and moved it is dragged, held and let go
/// it explains itself.
class _CarryChip extends StatefulWidget {
  const _CarryChip({
    required this.data,
    required this.carried,
    required this.child,
    required this.onEnd,
    this.explainTitle,
    this.explainBody,
  });

  final _Carried data;
  final Widget child;
  final VoidCallback onEnd;
  final String? explainTitle;
  final String? explainBody;
  final Widget carried;

  @override
  State<_CarryChip> createState() => _CarryChipState();
}

class _CarryChipState extends State<_CarryChip> {
  Offset? _down;

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (e) => _down = e.position,
      child: LongPressDraggable<_Carried>(
        data: widget.data,
        delay: const Duration(milliseconds: 350),
        // One short vibration when the chip is ready to move — the rule's
        // vibrate(), not the selection click (silent on the Mate XT). None
        // on a tap or on the explanation.
        hapticFeedbackOnStart: false,
        onDragStarted: () => unawaited(HapticFeedback.vibrate()),
        dragAnchorStrategy: pointerDragAnchorStrategy,
        feedback: Material(
          type: MaterialType.transparency,
          child: Transform.translate(
            offset: const Offset(-20, -36),
            child: widget.carried,
          ),
        ),
        childWhenDragging: Opacity(
          opacity: skDisabledAlpha,
          child: widget.child,
        ),
        onDragEnd: (d) {
          widget.onEnd();
          final down = _down;
          if (down != null &&
              (d.offset - down).distance < 16 &&
              widget.explainTitle != null) {
            showSkFilterExplain(
              context,
              title: widget.explainTitle!,
              body: widget.explainBody ?? '',
            );
          }
        },
        child: widget.child,
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// The head: search field, share bar, filter row
// ---------------------------------------------------------------------------

/// The count inside the search field: "**187** / 412", and the ✕ that
/// clears every filter while something is on.
class SkFilterCount extends StatelessWidget {
  const SkFilterCount({
    super.key,
    required this.found,
    required this.total,
    this.onClearAll,
  });

  final int found;
  final int total;
  final VoidCallback? onClearAll;

  @override
  Widget build(BuildContext context) {
    final p = SkPalette.of(context);
    final base = Theme.of(context).textTheme.bodyLarge;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text.rich(
          TextSpan(
            children: [
              TextSpan(
                text: '$found',
                style: base?.copyWith(
                  fontWeight: FontWeight.bold,
                  color: p[SkRole.filterCount],
                ),
              ),
              TextSpan(
                text: ' / $total',
                style: base?.copyWith(color: p[SkRole.filterTotal]),
              ),
            ],
          ),
        ),
        if (onClearAll != null)
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: SkStr.filterClearAll.t,
            onPressed: onClearAll,
            icon: Icon(Icons.close_rounded, color: p[SkRole.filterCount]),
          ),
      ],
    );
  }
}

/// The share bar: one rounded segment per state, as wide as its share. A tap
/// chooses that state, a tap on the chosen one goes back to "All". Held, a
/// segment shows its icon, name and count.
class SkShareBar extends StatelessWidget {
  const SkShareBar({
    super.key,
    required this.segments,
    required this.chosen,
    required this.onChoose,
  });

  final List<SkShareSegment> segments;
  final String? chosen;
  final ValueChanged<String?> onChoose;

  @override
  Widget build(BuildContext context) {
    final k = context.watch<SkUiProvider>().knobs;
    final total = segments.fold<int>(0, (a, s) => a + s.count);
    if (total == 0) return const SizedBox.shrink();
    final hit = k.filterBarHeight + 14;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: SizedBox(
        height: hit,
        child: Row(
          children: [
            for (final s in segments)
              if (s.count > 0)
                Expanded(
                  // A smallest width, so a state of a few items can be hit.
                  flex: s.count < total / 20 ? (total / 20).ceil() : s.count,
                  child: Tooltip(
                    triggerMode: TooltipTriggerMode.longPress,
                    message: '${s.label} ${s.count}',
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTap: () => onChoose(chosen == s.id ? null : s.id),
                      child: Center(child: _segment(k, s)),
                    ),
                  ),
                ),
          ],
        ),
      ),
    );
  }

  Widget _segment(SkUiKnobs k, SkShareSegment s) {
    final isChosen = chosen == s.id;
    final dim = chosen != null && !isChosen;
    final h = isChosen ? k.filterBarHeight * 1.7 : k.filterBarHeight;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 2),
      height: h,
      decoration: BoxDecoration(
        color: s.color.withValues(alpha: dim ? k.filterBarDim : 1),
        borderRadius: BorderRadius.circular(h),
        boxShadow: isChosen && k.filterGlow > 0
            ? [
                BoxShadow(
                  color: s.color.withValues(alpha: 0.6),
                  blurRadius: k.filterGlow,
                ),
              ]
            : null,
      ),
    );
  }
}

/// The filter row: 族 at the left (where the screen lists apps), what is on
/// as tokens in the middle — or the pinned filters as thin chips while
/// nothing is on — and the fold button at the right.
class SkFilterRow extends StatelessWidget {
  const SkFilterRow({
    super.key,
    required this.layout,
    required this.tokens,
    required this.groups,
    required this.onCount,
    required this.open,
    required this.onFold,
    this.sisterOn,
    this.onSister,
  });

  final SkFilterLayout layout;
  final List<SkFilterToken> tokens;
  final List<SkFilterGroupData> groups;
  final int onCount;
  final bool open;
  final VoidCallback onFold;

  /// Null on a screen that does not list apps: no 族 there.
  final bool? sisterOn;
  final VoidCallback? onSister;

  @override
  Widget build(BuildContext context) {
    final p = SkPalette.of(context);
    final byId = {
      for (final g in groups)
        for (final c in g.chips) c.id: (g, c),
    };
    final pinned = [for (final id in layout.pins(context)) ?byId[id]];
    final accent = p[SkRole.filterBase];
    return DragTarget<_Carried>(
      // A chip carried up from the fold-under is pinned.
      onWillAcceptWithDetails: (d) => !d.data.isGroup && !d.data.fromRow,
      onAcceptWithDetails: (d) => layout.pin(context, d.data.id),
      builder: (context, candidates, rejected) => Container(
        padding: const EdgeInsets.fromLTRB(8, 2, 8, 6),
        decoration: candidates.isNotEmpty
            ? BoxDecoration(
                border: Border(bottom: BorderSide(color: accent, width: 2)),
              )
            : null,
        child: Row(
          children: [
            if (sisterOn != null) ...[
              Tooltip(
                message: SkStr.filterSister.t,
                child: GestureDetector(
                  onTap: onSister,
                  onLongPress: () => showSkFilterExplain(
                    context,
                    title: '族',
                    body: SkStr.filterSisterExplain.t,
                  ),
                  child: Container(
                    width: 40,
                    height: 40,
                    alignment: Alignment.center,
                    decoration: skFilterFrame(
                      context,
                      accent,
                      on: sisterOn!,
                      round: true,
                    ),
                    child: Text(
                      '族',
                      style: _chipText(
                        context,
                        bold: true,
                      )?.copyWith(fontSize: 17, color: accent),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
            ],
            Expanded(
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: tokens.isNotEmpty
                      ? [
                          for (final t in tokens)
                            Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: SkFilterChip(
                                icon: t.icon,
                                label: t.label,
                                color: t.color,
                                on: true,
                                onTap: t.onRemove,
                                trailing: Padding(
                                  padding: const EdgeInsets.only(left: 6),
                                  child: Icon(
                                    Icons.close_rounded,
                                    size: 15,
                                    color: p[SkRole.filterLabel],
                                  ),
                                ),
                              ),
                            ),
                        ]
                      : pinned.isEmpty
                      ? [
                          Text(
                            SkStr.filterNoneOn.t,
                            style: _chipText(
                              context,
                            )?.copyWith(color: p[SkRole.filterHelp]),
                          ),
                        ]
                      : [
                          for (final (g, c) in pinned)
                            Padding(
                              key: ValueKey(c.id),
                              padding: const EdgeInsets.only(right: 6),
                              child: DragTarget<_Carried>(
                                onWillAcceptWithDetails: (d) {
                                  if (!d.data.fromRow) return false;
                                  layout.liveMovePin(context, d.data.id, c.id);
                                  return true;
                                },
                                builder: (context, _, _) => _CarryChip(
                                  data: _Carried.chip(
                                    c.id,
                                    g.id,
                                    fromRow: true,
                                  ),
                                  onEnd: () => layout.commit(context),
                                  explainTitle: c.label,
                                  explainBody: c.explain,
                                  carried: _plain(context, c),
                                  child: _plain(context, c),
                                ),
                              ),
                            ),
                        ],
                ),
              ),
            ),
            const SizedBox(width: 8),
            Tooltip(
              message: SkStr.filterFold.t,
              child: GestureDetector(
                onTap: onFold,
                child: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(
                          color: accent,
                          width: open
                              ? context
                                    .watch<SkUiProvider>()
                                    .knobs
                                    .filterOnFrame
                              : context
                                    .watch<SkUiProvider>()
                                    .knobs
                                    .filterOffFrame,
                        ),
                      ),
                      child: Icon(
                        open
                            ? Icons.keyboard_arrow_up_rounded
                            : Icons.keyboard_arrow_down_rounded,
                        color: accent,
                      ),
                    ),
                    if (onCount > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: p[SkRole.filterBadgeGround],
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Text(
                            '$onCount',
                            style: TextStyle(
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              color: p[SkRole.filterBadgeText],
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A pinned filter while nothing is on: thin, a tap switches it on.
  Widget _plain(BuildContext context, SkFilterChipData c) => SkFilterChip(
    icon: c.icon,
    label: c.label,
    color: c.color,
    on: false,
    onTap: c.onTap,
  );
}

// ---------------------------------------------------------------------------
// The fold-under
// ---------------------------------------------------------------------------

/// What the fold button opens, in place under the row: one line per group,
/// each scrolling sideways — or, with "All", every chip in view.
class SkFoldUnder extends StatelessWidget {
  const SkFoldUnder({
    super.key,
    required this.layout,
    required this.groups,
    required this.onClear,
    this.panel,
  });

  final SkFilterLayout layout;
  final List<SkFilterGroupData> groups;
  final VoidCallback onClear;

  /// A filter that is more than a chip (a typed value), under the lines.
  final Widget? panel;

  @override
  Widget build(BuildContext context) {
    final p = SkPalette.of(context);
    final all = layout.showsAll(context);
    final ordered = layout.orderGroups(context, groups);
    return DragTarget<_Carried>(
      // A pinned chip carried back down is unpinned.
      onWillAcceptWithDetails: (d) => d.data.fromRow,
      onAcceptWithDetails: (d) => layout.unpin(context, d.data.id),
      builder: (context, _, _) => Container(
        margin: const EdgeInsets.fromLTRB(8, 0, 8, 8),
        padding: const EdgeInsets.fromLTRB(10, 6, 10, 6),
        decoration: BoxDecoration(
          color: p[SkRole.filterPanelGround],
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: p[SkRole.filterPanelFrame],
            width: context.watch<SkUiProvider>().knobs.filterOffFrame,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final g in ordered) _line(context, g, all),
            ?panel,
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Row(
                children: [
                  SkFilterChip(
                    icon: all
                        ? Icons.keyboard_arrow_up_rounded
                        : Icons.keyboard_arrow_down_rounded,
                    label: all ? SkStr.filterLess.t : SkStr.filterAll.t,
                    color: p[SkRole.filterBase],
                    on: false,
                    onTap: () => layout.setShowsAll(context, !all),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      SkStr.filterHelp.t,
                      style: _chipText(
                        context,
                      )?.copyWith(fontSize: 11, color: p[SkRole.filterHelp]),
                    ),
                  ),
                  const SizedBox(width: 8),
                  SkFilterChip(
                    icon: Icons.close_rounded,
                    label: SkStr.filterClear.t,
                    color: p[SkRole.filterBase],
                    on: false,
                    onTap: onClear,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(BuildContext context, SkFilterGroupData g, bool all) {
    final chips = layout.orderChips(context, g);
    final heading = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(g.icon, size: 16, color: g.color),
        const SizedBox(width: 5),
        Flexible(
          child: Text(
            g.label,
            style: _chipText(
              context,
              bold: true,
            )?.copyWith(color: g.color, fontSize: 13),
          ),
        ),
      ],
    );
    final movable = !g.fixedFirst && !g.fixedLast;
    final head = SizedBox(
      width: 96,
      child: movable
          ? _CarryChip(
              data: _Carried.group(g.id),
              onEnd: () => layout.commit(context),
              explainTitle: g.label,
              explainBody: SkStr.filterGroupExplain.t,
              carried: heading,
              child: heading,
            )
          : GestureDetector(
              onLongPress: () => showSkFilterExplain(
                context,
                title: g.label,
                body: SkStr.filterGroupFixedExplain.t,
              ),
              child: heading,
            ),
    );
    final items = [
      for (final c in chips)
        DragTarget<_Carried>(
          key: ValueKey(c.id),
          onWillAcceptWithDetails: (d) {
            if (d.data.isGroup || d.data.fromRow) return false;
            if (d.data.group != g.id || c.fixed) return false;
            layout.liveMoveChip(context, g, d.data.id, c.id);
            return true;
          },
          builder: (context, _, _) {
            final chip = SkFilterChip(
              icon: c.icon,
              label: c.label,
              color: c.color,
              on: c.on,
              count: c.count,
              onTap: c.onTap,
            );
            return c.fixed
                ? GestureDetector(
                    onLongPress: () => showSkFilterExplain(
                      context,
                      title: c.label,
                      body: c.explain,
                    ),
                    child: chip,
                  )
                : _CarryChip(
                    data: _Carried.chip(c.id, g.id, fromRow: false),
                    onEnd: () => layout.commit(context),
                    explainTitle: c.label,
                    explainBody: c.explain,
                    carried: chip,
                    child: chip,
                  );
          },
        ),
    ];
    return DragTarget<_Carried>(
      onWillAcceptWithDetails: (d) {
        if (!d.data.isGroup || !movable) return false;
        layout.liveMoveGroup(context, groups, d.data.id, g.id);
        return true;
      },
      builder: (context, _, _) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          crossAxisAlignment: all
              ? CrossAxisAlignment.start
              : CrossAxisAlignment.center,
          children: [
            Padding(
              padding: EdgeInsets.only(top: all ? 6 : 0),
              child: head,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: all
                  ? Wrap(spacing: 6, runSpacing: 6, children: items)
                  : _ScrollToChosen(
                      chosenIndex: chips.indexWhere((c) => c.on),
                      children: items,
                    ),
            ),
          ],
        ),
      ),
    );
  }
}

/// One group line, scrolling sideways; on opening it scrolls to its chosen
/// chip.
class _ScrollToChosen extends StatefulWidget {
  const _ScrollToChosen({required this.chosenIndex, required this.children});

  final int chosenIndex;
  final List<Widget> children;

  @override
  State<_ScrollToChosen> createState() => _ScrollToChosenState();
}

class _ScrollToChosenState extends State<_ScrollToChosen> {
  final _controller = ScrollController();
  final _keys = <GlobalKey>[];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final i = widget.chosenIndex;
      if (!mounted || i < 0 || i >= _keys.length) return;
      final ctx = _keys[i].currentContext;
      if (ctx != null) {
        Scrollable.ensureVisible(ctx, alignment: 0.3);
      }
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    while (_keys.length < widget.children.length) {
      _keys.add(GlobalKey());
    }
    return SingleChildScrollView(
      controller: _controller,
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (var i = 0; i < widget.children.length; i++)
            Padding(
              key: _keys[i],
              padding: const EdgeInsets.only(right: 6),
              child: widget.children[i],
            ),
        ],
      ),
    );
  }
}
