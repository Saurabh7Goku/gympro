import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/session.dart';
import '../logic/membership.dart';
import '../theme/app_theme.dart';
import '../web/parts.dart';
import 'look.dart';

/// Opens a page. On a computer the website slides it in from the right, so
/// what you were doing stays in view, unless it needs the whole window.
Future<T?> push<T>(BuildContext context, Widget page) {
  if (!onWeb) return Navigator.of(context).push<T>(MaterialPageRoute(builder: (_) => page));
  final theme = Theme.of(context), view = View.of(context), window = view.physicalSize.width / view.devicePixelRatio;
  return Navigator.of(context).push<T>(PanelRoute<T>(Theme(data: theme, child: page), full: page is FullPage || window < 900));
}

void say(BuildContext context, String message) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message)));
}

/// Runs a change, reports the result, and returns whether it worked.
Future<bool> attempt(BuildContext context, Future<void> Function() run, {String? done}) async {
  final messenger = ScaffoldMessenger.of(context);
  try {
    await run();
    if (done != null) {
      messenger
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(done)));
    }
    return true;
  } catch (e) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(SessionController.explain(e))));
    return false;
  }
}

Future<bool> confirm(BuildContext context, {required String title, required String body, required String action, bool danger = true}) async =>
    await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(body),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: danger ? FilledButton.styleFrom(backgroundColor: context.c.red, foregroundColor: context.c.dark ? context.c.bg : Colors.white) : null,
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    ) ??
    false;

/// A bottom sheet that scrolls, stays above the keyboard and is never wider
/// than is comfortable to read.
Future<T?> showSheet<T>(BuildContext context, {required String title, String? about, required Widget child}) => onWeb && MediaQuery.sizeOf(context).width >= 620 ? showCard<T>(context, title: title, about: about, child: child) : showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      constraints: const BoxConstraints(maxWidth: 620),
      builder: (context) => Padding(
        padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(Gap.page, 0, Gap.page, Gap.xl),
          child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisSize: MainAxisSize.min, children: [
            Text(title, style: context.t.headlineSmall),
            if (about != null) Padding(padding: const EdgeInsets.only(top: 4), child: Text(about, style: context.t.bodySmall)),
            const SizedBox(height: Gap.l),
            child,
          ]),
        ),
      ),
    );

/// Whether there is room for a second column, as on a computer.
bool roomy(BuildContext context) => MediaQuery.sizeOf(context).width >= 1100;

/// Scrolling page content with a readable maximum width. On a computer, [side]
/// sits in a second column; on a phone it follows [children].
class PageList extends StatelessWidget {
  const PageList({required this.children, this.side = const [], this.hero, this.padding = const EdgeInsets.fromLTRB(Gap.page, Gap.s, Gap.page, 40), this.maxWidth = 760, this.controller, super.key});
  final List<Widget> children, side;
  /// Drawn edge to edge above the rest, under the status bar.
  final Widget? hero;
  final ScrollController? controller;
  final EdgeInsets padding;
  final double maxWidth;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        if (context.c.web && children.isNotEmpty && children.first is TabHeader && BandScope.maybeOf(context) != null) {
          final h = children.first as TabHeader;
          return BandPage(title: h.title, sub: h.sub, actions: h.actions, side: side, maxWidth: maxWidth, controller: controller, children: children.sublist(1));
        }
        final two = side.isNotEmpty && roomy(context), width = two ? 1240.0 : maxWidth;
        final edge = box.maxWidth > width ? (box.maxWidth - width) / 2 : 0.0;
        final safe = MediaQuery.paddingOf(context), sides = EdgeInsets.only(left: edge + padding.left + (two ? 10 : 0), right: edge + padding.right + (two ? 10 : 0));
        final list = ListView(
          controller: controller,
          padding: EdgeInsets.only(top: hero == null ? padding.top + safe.top : 0, bottom: padding.bottom + safe.bottom),
          children: [
            ?hero,
            if (two)
              Padding(
                padding: sides,
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Expanded(flex: 7, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: children)),
                  const SizedBox(width: 30),
                  Expanded(flex: 5, child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: side)),
                ]),
              )
            else
              for (final c in [...children, ...side]) Padding(padding: sides, child: c),
          ],
        );
        return hero == null || safe.top == 0 ? list : _ClockStrip(height: safe.top, child: list);
      });
}

/// Keeps the clock readable on pages whose picture runs up behind it. Once the
/// picture scrolls away, the page colour fades in behind the clock.
class _ClockStrip extends StatefulWidget {
  const _ClockStrip({required this.height, required this.child});
  final double height;
  final Widget child;
  @override
  State<_ClockStrip> createState() => _ClockStripState();
}

class _ClockStripState extends State<_ClockStrip> {
  final _shown = ValueNotifier(0.0);

  @override
  void dispose() {
    _shown.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(children: [
        NotificationListener<ScrollUpdateNotification>(
          onNotification: (n) {
            if (n.depth == 0 && n.metrics.axis == Axis.vertical) _shown.value = ((n.metrics.pixels - 16) / 40).clamp(0, 1);
            return false;
          },
          child: widget.child,
        ),
        Positioned(
          top: 0, left: 0, right: 0, height: widget.height,
          child: IgnorePointer(
            child: ValueListenableBuilder(
              valueListenable: _shown,
              builder: (context, v, _) {
                final strip = ColoredBox(color: context.c.bg.withValues(alpha: v), child: const SizedBox.expand());
                return v < .5 ? strip : SystemBars(light: context.c.dark, child: strip);
              },
            ),
          ),
        ),
      ]);
}

/// Puts sections side by side on a computer and one under another elsewhere.
class Pairs extends StatelessWidget {
  const Pairs({required this.children, super.key});
  final List<Widget> children;
  @override
  Widget build(BuildContext context) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        if (!roomy(context))
          ...children
        else
          for (var i = 0; i < children.length; i += 2)
            Row(crossAxisAlignment: CrossAxisAlignment.start, children: [Expanded(child: children[i]), const SizedBox(width: 30), Expanded(child: i + 1 < children.length ? children[i + 1] : const SizedBox())]),
      ]);
}

/// The main title of a tab, set in the display face.
class TabHeader extends StatelessWidget {
  const TabHeader(this.title, {this.sub, this.actions = const [], super.key});
  final String title;
  final String? sub;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: Gap.m, bottom: Gap.l),
        child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Semantics(header: true, child: Text(title, style: context.t.headlineLarge)),
              if (sub != null) Text(sub!, style: context.t.bodyMedium?.copyWith(color: context.c.muted)),
            ]),
          ),
          ...actions,
        ]),
      );
}

/// A button fixed to the bottom of a page, kept to a sensible width.
class BottomAction extends StatelessWidget {
  const BottomAction(this.child, {super.key});
  final Widget child;
  @override
  Widget build(BuildContext context) => SafeArea(
        child: Center(
          heightFactor: 1,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 760 - Gap.page * 2),
            child: Padding(padding: const EdgeInsets.fromLTRB(Gap.page, Gap.s, Gap.page, Gap.m), child: SizedBox(width: double.infinity, child: child)),
          ),
        ),
      );
}

class Section extends StatelessWidget {
  const Section(this.title, {this.action, this.onAction, required this.children, this.top = Gap.xl, super.key});
  final String title;
  final String? action;
  final VoidCallback? onAction;
  final List<Widget> children;
  final double top;

  @override
  Widget build(BuildContext context) => Padding(
        padding: EdgeInsets.only(top: top),
        child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Row(children: [
            Expanded(child: Semantics(header: true, child: Text(title, style: context.t.titleLarge))),
            if (action != null) TextButton(onPressed: onAction, child: Text(action!)) else const SizedBox(height: 40),
          ]),
          ...children,
        ]),
      );
}

/// A plain surface. Used only where content needs a boundary, not around
/// every group on the page.
class Panel extends StatelessWidget {
  const Panel({required this.child, this.padding = const EdgeInsets.all(Gap.l), this.color, this.onTap, super.key});
  final Widget child;
  final EdgeInsets padding;
  final Color? color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => Material(
        color: color ?? context.c.surface,
        borderRadius: BorderRadius.circular(Corner.card),
        clipBehavior: Clip.antiAlias,
        child: InkWell(onTap: onTap, child: Padding(padding: padding, child: child)),
      );
}

/// Rows grouped on one surface with hairlines between them.
class RowGroup extends StatelessWidget {
  const RowGroup({required this.children, super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Material(
        color: context.c.surface,
        borderRadius: BorderRadius.circular(Corner.card),
        clipBehavior: Clip.antiAlias,
        child: Column(children: [
          for (var i = 0; i < children.length; i++) ...[
            if (i > 0) const Divider(indent: Gap.l, endIndent: Gap.l),
            children[i],
          ],
        ]),
      );
}

class Row2 extends StatelessWidget {
  const Row2({required this.title, this.sub, this.leading, this.trailing, this.onTap, this.danger = false, super.key});
  final String title;
  final String? sub;
  final Widget? leading, trailing;
  final VoidCallback? onTap;
  final bool danger;

  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 60),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: Gap.l, vertical: 10),
            child: Row(children: [
              if (leading != null) ...[leading!, const SizedBox(width: Gap.m)],
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
                  Text(title, style: context.t.titleMedium?.copyWith(color: danger ? context.c.red : null)),
                  if (sub != null && sub!.isNotEmpty) Text(sub!, style: context.t.bodySmall),
                ]),
              ),
              if (trailing != null) ...[const SizedBox(width: Gap.m), trailing!] else if (onTap != null) Icon(Icons.chevron_right_rounded, color: context.c.muted),
            ]),
          ),
        ),
      );
}

class Empty extends StatelessWidget {
  const Empty({required this.icon, required this.title, required this.body, this.action, this.onAction, super.key});
  final IconData icon;
  final String title, body;
  final String? action;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: Gap.xl, horizontal: Gap.s),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 32, color: context.c.muted),
          const SizedBox(height: Gap.m),
          Text(title, style: context.t.titleMedium),
          const SizedBox(height: 4),
          Text(body, style: context.t.bodyMedium?.copyWith(color: context.c.muted)),
          if (action != null) Padding(padding: const EdgeInsets.only(top: Gap.l), child: FilledButton(onPressed: onAction, child: Text(action!))),
        ]),
      );
}

/// Shows data as soon as there is any, keeping it on screen during reloads.
class Live<T> extends StatelessWidget {
  const Live(this.value, this.builder, {super.key});
  final AsyncValue<T> value;
  final Widget Function(T data) builder;

  @override
  Widget build(BuildContext context) {
    if (value.hasValue) return builder(value.value as T);
    if (value.hasError) {
      return Empty(icon: Icons.cloud_off_rounded, title: 'This did not load', body: SessionController.explain(value.error!));
    }
    return const Padding(padding: EdgeInsets.all(Gap.xxl), child: Center(child: CircularProgressIndicator()));
  }
}

const _pastels = [Color(0xFFFFD9C7), Color(0xFFFFD3E5), Color(0xFFFFEBA8), Color(0xFFDCD0FB), Color(0xFFCFEFE2)];

class Monogram extends StatelessWidget {
  const Monogram(this.name, {this.size = 44, super.key});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    final words = name.trim().split(RegExp(r'\s+')).where((w) => w.isNotEmpty).toList();
    final text = words.isEmpty ? '?' : (words.first.characters.first + (words.length > 1 ? words.last.characters.first : '')).toUpperCase();
    return ExcludeSemantics(
      child: Container(
        width: size, height: size, alignment: Alignment.center,
        decoration: BoxDecoration(color: context.c.web ? Plate.values[name.runes.fold(0, (a, r) => a + r) % 4].color : context.c.dark ? context.c.sunken : _pastels[name.runes.fold(0, (a, r) => a + r) % _pastels.length], shape: BoxShape.circle),
        child: Text(text, textScaler: TextScaler.noScaling, style: context.t.labelLarge?.copyWith(fontSize: size * .34, color: context.c.web ? Plate.values[name.runes.fold(0, (a, r) => a + r) % 4].on : null)),
      ),
    );
  }
}

/// Status is always written out, never shown by colour alone.
class Tag extends StatelessWidget {
  const Tag(this.text, {required this.ink, required this.fill, this.icon, super.key});
  factory Tag.standing(BuildContext context, Standing s, {Key? key}) {
    final c = context.c;
    final (ink, fill, icon) = switch (s) {
      Standing.active => (c.green, c.greenTint, Icons.check_rounded),
      Standing.dueSoon => (c.yellowInk, c.yellowTint, Icons.schedule_rounded),
      Standing.expired => (c.red, c.redTint, Icons.priority_high_rounded),
      Standing.frozen => (c.muted, c.sunken, Icons.pause_rounded),
      Standing.none => (c.muted, c.sunken, Icons.remove_rounded),
    };
    return Tag(s.label, ink: ink, fill: fill, icon: icon, key: key);
  }
  final String text;
  final Color ink, fill;
  final IconData? icon;

  @override
  Widget build(BuildContext context) => Container(
        padding: EdgeInsets.fromLTRB(icon == null ? 10 : 7, 4, 10, 4),
        decoration: BoxDecoration(color: fill, borderRadius: BorderRadius.circular(context.c.web ? 7 : 20)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          if (icon != null) Padding(padding: const EdgeInsets.only(right: 3), child: Icon(icon, size: 15, color: ink)),
          Flexible(child: Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.labelSmall?.copyWith(color: ink, fontWeight: FontWeight.w600))),
        ]),
      );
}

/// A number with its label underneath. The figure uses the display face.
class Figure extends StatelessWidget {
  const Figure(this.value, this.label, {this.unit, this.color, this.size = 36, super.key});
  final String value, label;
  final String? unit;
  final Color? color;
  final double size;

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: CountUp.wrap(context, value, (value) => Text.rich(
              TextSpan(text: value, children: [if (unit != null) TextSpan(text: ' $unit', style: context.t.labelLarge?.copyWith(color: color ?? context.c.muted))]),
              style: context.display(size, color: color),
            )),
          ),
          Text(label, style: context.t.bodySmall?.copyWith(color: color?.withValues(alpha: .85))),
        ]),
      );
}

/// Figures side by side, wrapping to two columns on narrow phones or with
/// large text.
class FigureRow extends StatelessWidget {
  const FigureRow(this.children, {super.key});
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final scale = MediaQuery.textScalerOf(context).scale(1);
        final per = children.length <= 2 || box.maxWidth / scale > children.length * 96 ? children.length : 2;
        final w = (box.maxWidth - Gap.l * (per - 1)) / per;
        return Wrap(spacing: Gap.l, runSpacing: Gap.l, children: [for (final f in children) SizedBox(width: w.floorToDouble(), child: f)]);
      });
}

class Meter extends StatelessWidget {
  const Meter({required this.value, required this.of, required this.color, this.height = 10, required this.label, super.key});
  final num value, of;
  final Color color;
  final double height;
  final String label;

  @override
  Widget build(BuildContext context) => Semantics(
        label: label,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(height / 2),
          child: Stack(children: [
            Container(height: height, color: context.c.sunken),
            TweenAnimationBuilder<double>(
              tween: Tween(begin: context.c.web && !MediaQuery.disableAnimationsOf(context) ? 0 : null, end: of <= 0 ? 0 : (value / of).clamp(0, 1).toDouble()),
              duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : Duration(milliseconds: context.c.web ? 900 : 350),
              curve: Curves.easeOutCubic,
              builder: (_, v, __) => FractionallySizedBox(widthFactor: v, child: Container(height: height, decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(height / 2)))),
            ),
          ]),
        ),
      );
}

/// Text field with its label always visible above it.
class Field extends StatelessWidget {
  const Field(this.label, this.controller, {this.hint, this.helper, this.suffix, this.number = false, this.decimal = false, this.lines = 1, this.required = false,
      this.validate, this.obscure = false, this.keyboard, this.autofill, this.action, this.onSubmit, this.caps = TextCapitalization.sentences, super.key});
  final String label;
  final TextEditingController controller;
  final String? hint, helper, suffix;
  final bool number, decimal, required, obscure;
  final int lines;
  final String? Function(String)? validate;
  final TextInputType? keyboard;
  final Iterable<String>? autofill;
  final TextInputAction? action;
  final VoidCallback? onSubmit;
  final TextCapitalization caps;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: Gap.l),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label, style: context.t.labelMedium),
          const SizedBox(height: 6),
          Semantics(
            label: label,
            child: TextFormField(
              controller: controller,
              obscureText: obscure,
              maxLines: obscure ? 1 : lines,
              minLines: 1,
              autofillHints: autofill,
              textInputAction: action ?? (lines > 1 ? TextInputAction.newline : TextInputAction.next),
              textCapitalization: number || obscure ? TextCapitalization.none : caps,
              onFieldSubmitted: onSubmit == null ? null : (_) => onSubmit!(),
              keyboardType: keyboard ?? (number ? TextInputType.numberWithOptions(decimal: decimal) : lines > 1 ? TextInputType.multiline : null),
              inputFormatters: [if (number) FilteringTextInputFormatter.allow(RegExp(decimal ? r'[0-9.]' : r'[0-9]'))],
              decoration: InputDecoration(hintText: hint, helperText: helper, suffixText: suffix),
              validator: (v) {
                final s = (v ?? '').trim();
                if (s.isEmpty) return required ? 'Enter ${label.toLowerCase()}' : null;
                if (number && double.tryParse(s) == null) return 'Enter a number';
                return validate?.call(s);
              },
            ),
          ),
        ]),
      );
}

class Choice<T> extends StatelessWidget {
  const Choice({this.label, required this.options, required this.value, required this.onChanged, this.scroll = false, super.key});
  final String? label;
  final Map<T, String> options;
  final T value;
  final ValueChanged<T> onChanged;
  /// One scrolling line for filters. Forms wrap instead so nothing is hidden.
  final bool scroll;

  @override
  Widget build(BuildContext context) {
    final chips = [
      for (final o in options.entries)
        ChoiceChip(
          label: Text(o.value, style: TextStyle(color: o.key == value ? Colors.white : context.c.ink)),
          selected: o.key == value,
          onSelected: (_) => onChanged(o.key),
        ),
    ];
    final body = scroll
        ? SizedBox(height: 48, child: SingleChildScrollView(scrollDirection: Axis.horizontal, child: Row(spacing: Gap.s, children: [for (final chip in chips) _InView(on: chip.selected, child: chip)])))
        : Wrap(spacing: Gap.s, runSpacing: Gap.xs, children: chips);
    if (label == null) return body;
    return Padding(
      padding: const EdgeInsets.only(bottom: Gap.l),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(label!, style: context.t.labelMedium), const SizedBox(height: 6), body]),
    );
  }
}

/// Brings the chosen filter into view when its row first opens or changes.
class _InView extends StatefulWidget {
  const _InView({required this.on, required this.child});
  final bool on;
  final Widget child;
  @override
  State<_InView> createState() => _InViewState();
}

class _InViewState extends State<_InView> {
  @override
  void initState() {
    super.initState();
    if (widget.on) _show(Duration.zero);
  }

  @override
  void didUpdateWidget(_InView old) {
    super.didUpdateWidget(old);
    if (widget.on && !old.on) _show(MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 250));
  }

  void _show(Duration time) => WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        final box = context.findRenderObject();
        // Moves this row only, never the page around it.
        if (box != null) unawaited(Scrollable.of(context).position.ensureVisible(box, alignment: .5, duration: time, curve: Curves.easeOutCubic));
      });

  @override
  Widget build(BuildContext context) => widget.child;
}

/// A full-width button that shows progress and cannot be pressed twice.
class BusyButton extends StatefulWidget {
  const BusyButton(this.label, this.onPressed, {this.icon, super.key});
  final String label;
  final Future<void> Function()? onPressed;
  final IconData? icon;
  @override
  State<BusyButton> createState() => _BusyButtonState();
}

class _BusyButtonState extends State<BusyButton> {
  bool _busy = false;
  Future<void> _run() async {
    setState(() => _busy = true);
    try {
      await widget.onPressed!();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        child: FilledButton(
          onPressed: _busy || widget.onPressed == null ? null : _run,
          child: _busy
              ? const SizedBox.square(dimension: 22, child: CircularProgressIndicator(strokeWidth: 2.5))
              : Row(mainAxisSize: MainAxisSize.min, children: [
                  if (widget.icon != null) Padding(padding: const EdgeInsets.only(right: Gap.s), child: Icon(widget.icon, size: 22)),
                  Flexible(child: Text(widget.label, textAlign: TextAlign.center)),
                ]),
        ),
      );
}
