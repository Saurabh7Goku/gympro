import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';

import '../data/providers.dart';
import '../data/session.dart';
import '../models/models.dart';
import '../theme/app_theme.dart';
import 'finder.dart';
import 'parts.dart';

typedef WebTab = ({String label, IconData icon, Widget page});

/// The colour and lift of each section.
const _style = <String, (Plate, String, Set<String>)>{
  'Desk': (Plate.red, 'deadlift', {'glutes', 'hamstrings', 'lower back'}),
  'Members': (Plate.yellow, 'goblet', {'glutes', 'quadriceps'}),
  'Money': (Plate.blue, 'curl', {'biceps'}),
  'Coaching': (Plate.red, 'bentrow', {'lats', 'middle back'}),
  'More': (Plate.green, 'swing', {'glutes', 'hamstrings'}),
  'Home': (Plate.red, 'squat:back', {'quadriceps', 'glutes'}),
  'Train': (Plate.yellow, 'thruster', {'quadriceps', 'shoulders'}),
  'Food': (Plate.green, 'swing', {'glutes', 'hamstrings'}),
  'Progress': (Plate.blue, 'snatch', {'shoulders', 'quadriceps'}),
};

/// The plate colour of a section.
Plate plateOf(String label) => _style[label]?.$1 ?? Plate.red;

/// The frame around the website: sections down the left, and a new section
/// opening out of the menu like a plate rolling towards you.
class WebShell extends ConsumerStatefulWidget {
  const WebShell({required this.tabs, required this.at, required this.go, required this.scan, required this.footer, super.key});
  final List<WebTab> tabs;
  final int at;
  final ValueChanged<int> go;
  final VoidCallback scan;
  /// Shown under the page, such as a workout in progress.
  final Widget? footer;
  @override
  ConsumerState<WebShell> createState() => _WebShellState();
}

const _row = 56.0, _top = 104.0;

class _WebShellState extends ConsumerState<WebShell> with TickerProviderStateMixin {
  late final AnimationController _open = AnimationController(vsync: this, duration: const Duration(milliseconds: 620), value: 1);
  late final AnimationController _enter = AnimationController(vsync: this, duration: const Duration(milliseconds: 1000));
  final _opened = <int>{};
  int _was = 0;

  bool get _still => MediaQuery.disableAnimationsOf(context);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_opened.isNotEmpty) return;
    _was = widget.at;
    _opened.add(widget.at);
    _still ? _enter.value = 1 : _enter.forward();
  }

  @override
  void didUpdateWidget(WebShell old) {
    super.didUpdateWidget(old);
    if (old.at == widget.at) return;
    _was = old.at;
    _opened.add(widget.at);
    if (_still) return;
    _open.forward(from: 0);
    _enter.forward(from: 0);
  }

  @override
  void dispose() {
    _open.dispose();
    _enter.dispose();
    super.dispose();
  }

  Widget _page(int i, Brightness b) {
    final (plate, move, muscles) = _style[widget.tabs[i].label]!;
    return Theme(
      data: buildTheme(b, plate),
      child: Builder(
        builder: (context) => ColoredBox(
          color: context.c.bg,
          child: TickerMode(
            enabled: i == widget.at,
            child: BandScope(move: move, muscles: muscles, enter: i == widget.at ? _enter : const AlwaysStoppedAnimation(1), child: ExcludeFocus(excluding: i != widget.at, child: widget.tabs[i].page)),
          ),
        ),
      ),
    );
  }

  /// Inside the theme of the open section, so what opens from it matches.
  final _section = GlobalKey();

  void _find() => showFinder(_section.currentContext!, tabs: [for (final t in widget.tabs) (t.label, t.icon)], go: widget.go, scan: widget.scan);

  @override
  Widget build(BuildContext context) {
    final b = Theme.of(context).brightness, rail = MediaQuery.sizeOf(context).width >= 1080 ? 244.0 : 92.0;
    final plate = _style[widget.tabs[widget.at].label]!.$1;
    final order = [for (final i in _opened) if (i != widget.at && i != _was) i, if (_was != widget.at) _was, widget.at];
    return CallbackShortcuts(
      bindings: {const SingleActivator(LogicalKeyboardKey.keyK, control: true): _find, const SingleActivator(LogicalKeyboardKey.keyK, meta: true): _find},
      child: FocusScope(
        autofocus: true,
        child: Theme(
          data: buildTheme(b, plate),
          child: Scaffold(
            key: _section,
            body: Row(children: [
              SizedBox(width: rail, child: _Rail(tabs: widget.tabs, at: widget.at, go: widget.go, scan: widget.scan, find: _find, plate: plate, small: rail < 200)),
              Expanded(
                child: Column(children: [
                  Expanded(
                    child: AnimatedBuilder(
                      animation: _open,
                      builder: (context, _) => Stack(fit: StackFit.expand, children: [
                        for (final i in order)
                          KeyedSubtree(
                            key: ValueKey(i),
                            child: Offstage(
                              offstage: i != widget.at && (i != _was || _open.isCompleted),
                              child: ClipPath(
                                clipper: i == widget.at && !_open.isCompleted ? _Opening(_open.value, _top + widget.at * _row + _row / 2) : null,
                                clipBehavior: i == widget.at && !_open.isCompleted ? Clip.antiAlias : Clip.none,
                                child: _page(i, b),
                              ),
                            ),
                          ),
                        if (!_open.isCompleted) IgnorePointer(child: CustomPaint(painter: _Rim(_open.value, _top + widget.at * _row + _row / 2, plate.deep))),
                      ]),
                    ),
                  ),
                  ?widget.footer,
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

double _reach(double t, Size s, double y) => Curves.easeInOutCubic.transform(t) * (math.sqrt(s.width * s.width + math.pow(math.max(y, s.height - y), 2)) + 90);

class _Opening extends CustomClipper<Path> {
  _Opening(this.t, this.y);
  final double t, y;
  @override
  Path getClip(Size size) => Path()..addOval(Rect.fromCircle(center: Offset(0, y), radius: _reach(t, size, y)));
  @override
  bool shouldReclip(_Opening o) => o.t != t || o.y != y;
}

/// The rim of the plate, ahead of the page it uncovers.
class _Rim extends CustomPainter {
  _Rim(this.t, this.y, this.color);
  final double t, y;
  final Color color;
  @override
  void paint(Canvas canvas, Size size) {
    canvas.clipRect(Offset.zero & size);
    final r = _reach(t, size, y);
    canvas.drawCircle(Offset(0, y), r + 22, Paint()..style = PaintingStyle.stroke..strokeWidth = 46..color = color);
  }

  @override
  bool shouldRepaint(_Rim o) => o.t != t || o.y != y || o.color != color;
}

class _Rail extends ConsumerWidget {
  const _Rail({required this.tabs, required this.at, required this.go, required this.scan, required this.find, required this.plate, required this.small});
  final List<WebTab> tabs;
  final int at;
  final ValueChanged<int> go;
  final VoidCallback scan, find;
  final Plate plate;
  final bool small;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider), c = context.c, dark = c.dark, pad = small ? 10.0 : 14.0;
    final ms = MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 460);
    final other = s.isStaff ? Role.member : Role.owner;
    Widget quiet(IconData icon, String label, VoidCallback onTap, {String? hint}) => Tooltip(
          message: small ? label : '',
          child: Semantics(
            button: true,
            label: label,
            excludeSemantics: true,
            onTap: onTap,
            child: InkWell(
              onTap: onTap,
              borderRadius: BorderRadius.circular(10),
              hoverColor: Colors.white.withValues(alpha: .1),
              child: SizedBox(
                height: 48,
                child: Row(mainAxisAlignment: small ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                  if (!small) const SizedBox(width: 14),
                  Icon(icon, size: 21, color: c.navInk),
                  if (!small) ...[
                    const SizedBox(width: 14),
                    Expanded(child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.titleSmall?.copyWith(color: c.navInk))),
                    if (hint != null) Padding(padding: const EdgeInsets.only(right: 12), child: Text(hint, style: context.t.bodySmall?.copyWith(color: c.navInk))),
                  ],
                ]),
              ),
            ),
          ),
        );
    return Material(
      color: const Color(0xFF0E1230),
      child: LayoutBuilder(
        builder: (context, box) => SingleChildScrollView(
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: box.maxHeight),
            child: IntrinsicHeight(
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: _top,
                  child: Padding(
                    padding: EdgeInsets.only(left: small ? 0 : 26),
                    child: Row(mainAxisAlignment: small ? MainAxisAlignment.center : MainAxisAlignment.start, children: [
                      const PlateMark(),
                      if (!small) ...[const SizedBox(width: 11), Text('GymPro', textScaler: TextScaler.noScaling, style: wide(24, color: Colors.white, width: 112))],
                    ]),
                  ),
                ),
                SizedBox(
                  height: _row * tabs.length,
                  child: Stack(children: [
                    // One plate-coloured slab slides to the open section.
                    AnimatedPositioned(
                      duration: ms, curve: Curves.easeOutBack, top: at * _row + 3, left: pad, right: pad, height: _row - 6,
                      child: AnimatedContainer(duration: ms, decoration: BoxDecoration(color: plate.color, borderRadius: BorderRadius.circular(10))),
                    ),
                    Column(children: [for (var i = 0; i < tabs.length; i++) _RailItem(tab: tabs[i], on: i == at, ink: i == at ? plate.on : Colors.white, small: small, pad: pad, onTap: () => go(i))]),
                  ]),
                ),
                const SizedBox(height: 22),
                Padding(
                  padding: EdgeInsets.symmetric(horizontal: pad),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    Tooltip(
                      message: small ? (s.isStaff ? 'Scan a member' : 'Check in') : '',
                      child: FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: const Color(0xFF0E1230), padding: const EdgeInsets.symmetric(horizontal: 8)),
                        onPressed: scan,
                        child: FittedBox(fit: BoxFit.scaleDown, child: Row(mainAxisSize: MainAxisSize.min, children: [const Icon(Icons.qr_code_scanner_rounded, size: 22), if (!small) ...[const SizedBox(width: 10), Text(s.isStaff ? 'Scan a member' : 'Check in')]])),
                      ),
                    ),
                    const SizedBox(height: 16),
                    quiet(Icons.search_rounded, 'Find anything', find, hint: 'Ctrl K'),
                  ]),
                ),
                const Spacer(),
                Padding(
                  padding: EdgeInsets.fromLTRB(pad, 20, pad, 14),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                    quiet(dark ? Icons.light_mode_rounded : Icons.dark_mode_rounded, dark ? 'Light mode' : 'Dark mode', () => ref.read(themeModeProvider.notifier).set(dark ? ThemeMode.light : ThemeMode.dark)),
                    if (s.demo) ...[
                      quiet(Icons.swap_horiz_rounded, other == Role.member ? 'See member side' : 'See owner side', () => ref.read(sessionProvider.notifier).openDemo(other)),
                      quiet(Icons.logout_rounded, 'Leave sample gym', () => leaveSample(ref)),
                    ],
                  ]),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ends the sample gym and goes back to the front page of the website.
Future<void> leaveSample(WidgetRef ref) async {
  await ref.read(sessionProvider.notifier).leaveDemo();
  if (onWeb && Uri.base.path.contains('/app')) await launchUrl(Uri.base.resolve('/'), webOnlyWindowName: '_self');
}

class _RailItem extends StatefulWidget {
  const _RailItem({required this.tab, required this.on, required this.ink, required this.small, required this.pad, required this.onTap});
  final WebTab tab;
  final bool on, small;
  final Color ink;
  final double pad;
  final VoidCallback onTap;
  @override
  State<_RailItem> createState() => _RailItemState();
}

class _RailItemState extends State<_RailItem> {
  bool _over = false;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: widget.on,
        label: widget.tab.label,
        excludeSemantics: true,
        onTap: widget.onTap,
        child: InkWell(
          onTap: widget.onTap,
          onHover: (v) => setState(() => _over = v),
          hoverColor: Colors.transparent, splashFactory: NoSplash.splashFactory, highlightColor: Colors.transparent,
          child: SizedBox(
            height: _row, width: double.infinity,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: widget.pad),
              child: widget.small
                  ? Column(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(widget.tab.icon, size: 21, color: widget.ink), const SizedBox(height: 2), FittedBox(child: Text(widget.tab.label, style: context.t.labelSmall?.copyWith(color: widget.ink, fontSize: 12)))])
                  : Row(children: [
                      const SizedBox(width: 14),
                      Icon(widget.tab.icon, size: 22, color: widget.ink),
                      const SizedBox(width: 13),
                      // Names widen under the mouse and stay wide when open.
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: widget.on ? 112 : _over ? 100 : 78),
                        duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 260),
                        curve: Curves.easeOutCubic,
                        builder: (_, w, __) => Text(widget.tab.label, textScaler: TextScaler.noScaling, style: wide(19, color: widget.ink, width: w, weight: 800)),
                      ),
                    ]),
            ),
          ),
        ),
      );
}
