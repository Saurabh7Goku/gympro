import 'package:flutter/material.dart';

import '../data/exercise_library.dart';
import '../data/moves.dart';
import '../theme/app_theme.dart';
import '../ui/look.dart';
import '../ui/motion.dart';
import 'parts.dart';

/// Every body part keeps one plate colour across the website.
Plate plateOfPart(String group) => Plate.values[bodyParts.keys.toList().indexOf(group).clamp(0, 99) % 4];

/// The exercise library on a computer: a wall of cards whose figures do the
/// exercise while the mouse is over them.
class ExerciseGallery extends StatelessWidget {
  const ExerciseGallery({required this.title, required this.plate, required this.found, required this.search, required this.filters, required this.parts, required this.onOpen, this.onInfo, required this.empty, super.key});
  final String title;
  final Plate plate;
  final List<Exercise> found;
  final Widget search, filters, parts, empty;
  final ValueChanged<Exercise> onOpen;
  final ValueChanged<Exercise>? onInfo;

  @override
  Widget build(BuildContext context) => LayoutBuilder(builder: (context, box) {
        final c = context.c, width = box.maxWidth > 1448 ? 1400.0 : box.maxWidth - 48, edge = (box.maxWidth - width) / 2;
        final per = (width / 232).floor().clamp(2, 6), text = MediaQuery.textScalerOf(context).scale(1);
        return Column(children: [
          AnimatedContainer(
            duration: MediaQuery.disableAnimationsOf(context) ? Duration.zero : const Duration(milliseconds: 400),
            curve: Curves.easeOutCubic,
            color: plate.color,
            padding: EdgeInsets.fromLTRB(edge, 22, edge, 20),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Transform.translate(offset: const Offset(-12, 0), child: IconButton(tooltip: 'Back', color: plate.on, onPressed: () => Navigator.maybePop(context), icon: const Icon(Icons.arrow_back_rounded))),
                Expanded(
                  child: Semantics(
                    header: true,
                    child: FittedBox(fit: BoxFit.scaleDown, alignment: Alignment.centerLeft, child: Text(title, textScaler: TextScaler.noScaling, style: wide(54, color: plate.on))),
                  ),
                ),
                const SizedBox(width: 24),
                SizedBox(width: width * .36, child: search),
                const SizedBox(width: 10),
                Material(color: c.surface, borderRadius: BorderRadius.circular(Corner.field), child: filters),
              ]),
            ]),
          ),
          Padding(padding: EdgeInsets.fromLTRB(edge, 18, edge, 6), child: Row(children: [Expanded(child: parts), const SizedBox(width: 20), Text('${found.length} ${found.length == 1 ? 'exercise' : 'exercises'}', style: context.t.titleSmall)])),
          Expanded(
            child: found.isEmpty
                ? empty
                : GridView.builder(
                    padding: EdgeInsets.fromLTRB(edge, 10, edge, 56),
                    gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: per, mainAxisSpacing: 16, crossAxisSpacing: 16, mainAxisExtent: 178 + 84 * text),
                    itemCount: found.length,
                    itemBuilder: (context, i) => _Card(found[i], key: ValueKey(found[i].id), onTap: () => onOpen(found[i]), onInfo: onInfo == null ? null : () => onInfo!(found[i])),
                  ),
          ),
        ]);
      });
}

class _Card extends StatelessWidget {
  const _Card(this.e, {required this.onTap, required this.onInfo, super.key});
  final Exercise e;
  final VoidCallback onTap;
  final VoidCallback? onInfo;

  @override
  Widget build(BuildContext context) {
    final p = plateOfPart(e.group), c = context.c, move = moveFor(e.move);
    return Lift(
      radius: Corner.card,
      child: Semantics(
        button: true,
        child: Material(
          color: c.surface,
          borderRadius: BorderRadius.circular(Corner.card),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: HoverArea(
              builder: (over) => Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                SizedBox(
                  height: 178,
                  child: ColoredBox(
                    color: p.color,
                    child: ExcludeSemantics(
                      child: Stack(children: [
                        if (move != null) Positioned.fill(child: ClipRect(child: HoverLifter(move, .42, e.primary.toSet(), plateCoach(p), over: over))),
                        if (move == null && e.photo != null)
                          Positioned.fill(
                            child: ColorFiltered(
                              colorFilter: duotone(const Color(0xFF0E1230), p == Plate.yellow ? p.color : Color.lerp(p.color, Colors.white, .35)!, gain: 1.3),
                              child: Image.asset(e.photo!, fit: BoxFit.cover, cacheWidth: 480, errorBuilder: (_, __, ___) => const SizedBox()),
                            ),
                          ),
                        if (e.clip != null) Positioned(right: 10, top: 10, child: Tooltip(message: 'Has filmed video', child: Icon(Icons.videocam_rounded, color: move == null ? Colors.white : p.on, size: 22))),
                      ]),
                    ),
                  ),
                ),
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(14, 10, 8, 8),
                    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Expanded(
                        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                          Text(e.name, maxLines: 2, overflow: TextOverflow.ellipsis, style: context.t.titleSmall?.copyWith(height: 1.2)),
                          const SizedBox(height: 2),
                          Text('${bodyParts[e.group]}, ${e.equipment.toLowerCase()}', maxLines: 1, overflow: TextOverflow.ellipsis, style: context.t.bodySmall),
                        ]),
                      ),
                      if (onInfo != null) IconButton(tooltip: 'How to do ${e.name}', onPressed: onInfo, icon: const Icon(Icons.info_outline_rounded)),
                    ]),
                  ),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}
