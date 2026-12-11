import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/dates.dart';
import '../../data/session.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';

/// Progress photos live in the app's private folder on this phone and are
/// never uploaded. File names start with the date so they sort by day.
class PhotosScreen extends ConsumerStatefulWidget {
  const PhotosScreen({super.key});
  @override
  ConsumerState<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends ConsumerState<PhotosScreen> {
  List<File>? _photos;
  final _picked = <File>[];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<Directory> _folder() async {
    final root = await getApplicationDocumentsDirectory();
    return Directory('${root.path}/progress/${ref.read(sessionProvider).uid}').create(recursive: true);
  }

  Future<void> _load() async {
    final files = [for (final f in (await _folder()).listSync()) if (f is File) f]..sort((a, b) => a.path.compareTo(b.path));
    if (mounted) setState(() => _photos = files);
  }

  static DateTime _date(File f) => parseDay(f.uri.pathSegments.last.substring(0, 10)) ?? DateTime(2000);

  Future<void> _add(ImageSource source) => attempt(context, () async {
        final x = await ImagePicker().pickImage(source: source, maxWidth: 1440, imageQuality: 85);
        if (x == null) return;
        final now = DateTime.now();
        await File(x.path).copy('${(await _folder()).path}/${dayKey(now)}_${now.millisecondsSinceEpoch}.jpg');
        await _load();
      });

  void _choose() => showSheet<void>(context, title: 'Add a photo', about: 'Same spot, same light and same pose makes changes easier to see.', child: RowGroup(children: [
        for (final s in const [(ImageSource.camera, 'Take a photo', Icons.photo_camera_outlined), (ImageSource.gallery, 'Choose from gallery', Icons.photo_library_outlined)])
          Row2(leading: Icon(s.$3), title: s.$2, onTap: () {
            Navigator.pop(context);
            _add(s.$1);
          }),
      ]));

  @override
  Widget build(BuildContext context) {
    final photos = _photos;
    final pair = _picked.length == 2 ? ([..._picked]..sort((a, b) => a.path.compareTo(b.path))) : null;
    return Scaffold(
      appBar: AppBar(title: const Text('Progress photos'), actions: [IconButton(tooltip: 'Add photo', onPressed: _choose, icon: const Icon(Icons.add_a_photo_outlined))]),
      body: photos == null
          ? const Center(child: CircularProgressIndicator())
          : PageList(children: [
              if (photos.isEmpty) Empty(icon: Icons.photo_camera_outlined, title: 'No photos yet', body: 'Take one today, then one each month. Photos stay on this phone, so they go if you uninstall the app.', action: 'Add photo', onAction: _choose),
              if (pair != null) ...[
                Row(children: [
                  for (final f in pair) Expanded(child: Padding(padding: const EdgeInsets.symmetric(horizontal: 4), child: Column(children: [AspectRatio(aspectRatio: 3 / 4, child: _image(f)), const SizedBox(height: 6), Text(niceDate(_date(f)), style: context.t.labelMedium)]))),
                ]),
                const SizedBox(height: Gap.s),
                Text('${daysBetween(_date(pair.first), _date(pair.last))} days apart', textAlign: TextAlign.center, style: context.t.titleMedium),
                const SizedBox(height: Gap.xl),
              ],
              if (photos.length > 1) Text('Tap two photos to compare them. Press and hold one to delete it.', style: context.t.bodySmall),
              const SizedBox(height: Gap.m),
              GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(maxCrossAxisExtent: 150, childAspectRatio: 3 / 4.6, crossAxisSpacing: Gap.s, mainAxisSpacing: Gap.s),
                itemCount: photos.length,
                itemBuilder: (context, i) {
                  final f = photos[photos.length - 1 - i], on = _picked.any((p) => p.path == f.path);
                  return Semantics(
                    button: true,
                    selected: on,
                    label: 'Photo from ${niceDate(_date(f))}',
                    child: InkWell(
                      onTap: () => setState(() {
                        if (on) return _picked.removeWhere((p) => p.path == f.path);
                        if (_picked.length == 2) _picked.removeAt(0);
                        _picked.add(f);
                      }),
                      onLongPress: () async {
                        if (!await confirm(context, title: 'Delete this photo?', body: 'It is removed from this phone and cannot be brought back.', action: 'Delete')) return;
                        await f.delete();
                        _picked.removeWhere((p) => p.path == f.path);
                        await _load();
                      },
                      child: Column(children: [
                        Expanded(child: Container(width: double.infinity, padding: EdgeInsets.all(on ? 4 : 0), decoration: BoxDecoration(color: context.c.accent, borderRadius: BorderRadius.circular(14)), child: _image(f))),
                        const SizedBox(height: 4),
                        Text(niceDay(_date(f)), style: context.t.labelSmall),
                      ]),
                    ),
                  );
                },
              ),
            ]),
    );
  }

  Widget _image(File f) => ClipRRect(borderRadius: BorderRadius.circular(12), child: Image.file(f, fit: BoxFit.cover, width: double.infinity, height: double.infinity, cacheWidth: 720, excludeFromSemantics: true));
}
