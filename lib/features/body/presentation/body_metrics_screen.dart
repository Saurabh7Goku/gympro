import '../../../core/widgets/premium_layout.dart';

import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../data/body_repository.dart';
import 'body_providers.dart';

class BodyMetricsScreen extends ConsumerStatefulWidget {
  const BodyMetricsScreen({super.key});
  @override
  ConsumerState<BodyMetricsScreen> createState() => _BodyMetricsScreenState();
}

class _BodyMetricsScreenState extends ConsumerState<BodyMetricsScreen> {
  final _picker = ImagePicker();
  bool _busy = false;
  String? _error;
  String _localDate = _date(DateTime.now());
  static String _date(DateTime value) =>
      '${value.year.toString().padLeft(4, '0')}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  Future<void> _entry({BodyMetricEntry? existing}) async {
    final imperial =
        ref.read(currentProfileProvider).value?.units.name == 'imperial';
    final weightKg = existing?.weightKg;
    final weight = TextEditingController(
      text: weightKg == null
          ? ''
          : (imperial ? (weightKg / 0.45359237) : weightKg).toStringAsFixed(1),
    );
    final bodyFat = TextEditingController(
      text: existing?.bodyFatPercent?.toString() ?? '',
    );
    final note = TextEditingController(text: existing?.note ?? '');
    final fields = {
      for (final key in ['chest', 'waist', 'hips', 'arms', 'thighs'])
        key: TextEditingController(
          text: existing?.measurementsCm[key]?.toString() ?? '',
        ),
    };
    var selectedDate = existing?.localDate ?? _localDate;
    final form = GlobalKey<FormState>();
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text(
            existing == null
                ? 'Add body measurements'
                : 'Edit body measurements',
          ),
          content: Form(
            key: form,
            child: SizedBox(
              width: 460,
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text('Date · $selectedDate'),
                      trailing: const Icon(Icons.calendar_month),
                      onTap: () async {
                        final date = await showDatePicker(
                          context: context,
                          initialDate:
                              DateTime.tryParse(selectedDate) ?? DateTime.now(),
                          firstDate: DateTime(2000),
                          lastDate: DateTime.now(),
                        );
                        if (date != null)
                          update(() => selectedDate = _date(date));
                      },
                    ),
                    TextFormField(
                      controller: weight,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Body weight',
                        suffixText: imperial ? 'lb' : 'kg',
                      ),
                      validator: _optionalNumber,
                    ),
                    TextFormField(
                      controller: bodyFat,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: const InputDecoration(
                        labelText: 'Body fat (optional)',
                        suffixText: '%',
                      ),
                      validator: _optionalNumber,
                    ),
                    for (final entry in fields.entries)
                      TextFormField(
                        controller: entry.value,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText: entry.key,
                          suffixText: 'cm',
                        ),
                        validator: _optionalNumber,
                      ),
                    TextField(
                      controller: note,
                      maxLength: 300,
                      decoration: const InputDecoration(
                        labelText: 'Note (optional)',
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            FilledButton(
              onPressed: () {
                if (!form.currentState!.validate()) return;
                final measures = <String, double>{
                  for (final entry in fields.entries)
                    if (double.tryParse(entry.value.text) != null)
                      entry.key: double.parse(entry.value.text),
                };
                Navigator.pop(context, {
                  'date': selectedDate,
                  'weightKg': double.tryParse(weight.text) == null
                      ? null
                      : (imperial
                            ? double.parse(weight.text) * 0.45359237
                            : double.parse(weight.text)),
                  'bodyFat': double.tryParse(bodyFat.text),
                  'measurementsCm': measures,
                  'note': note.text.trim(),
                });
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
    weight.dispose();
    bodyFat.dispose();
    note.dispose();
    for (final field in fields.values) {
      field.dispose();
    }
    if (result == null) return;
    final uid = ref.read(authStateProvider).value?.uid;
    if (uid == null) return;
    await _save(
      () => ref
          .read(bodyRepositoryProvider)
          .saveMetric(
            uid,
            id: existing?.id,
            localDate: result['date'] as String,
            weightKg: result['weightKg'] as double?,
            measurementsCm: Map<String, double>.from(
              result['measurementsCm'] as Map,
            ),
            bodyFatPercent: result['bodyFat'] as double?,
            note: result['note'] as String?,
          ),
    );
  }

  String? _optionalNumber(String? value) {
    if (value == null || value.isEmpty) return null;
    final number = double.tryParse(value);
    return number == null || !number.isFinite || number < 0
        ? 'Enter a valid value or leave blank.'
        : null;
  }

  Future<void> _save(Future<void> Function() action) async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await action();
      ref.invalidate(bodyMetricsProvider);
      ref.invalidate(progressPhotosProvider);
      if (mounted)
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Your entry was saved.')));
    } catch (error) {
      if (mounted)
        setState(() => _error = 'The entry could not be saved: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library_outlined),
              title: const Text('Choose photo'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final view = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('Photo view'),
        children: [
          for (final view in ['front', 'side', 'back'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, view),
              child: Text(view),
            ),
        ],
      ),
    );
    if (view == null) return;
    try {
      final file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1800,
        maxHeight: 2400,
      );
      if (file == null) return;
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null)
        throw StateError('The selected photo could not be decoded.');
      final oriented = img.bakeOrientation(decoded);
      final resized = img.copyResize(
        oriented,
        width: oriented.width > 1600 ? 1600 : oriented.width,
      );
      final compressed = Uint8List.fromList(
        img.encodeJpg(resized, quality: 82),
      );
      final uid = ref.read(authStateProvider).value?.uid;
      if (uid == null) return;
      await _save(
        () => ref
            .read(bodyRepositoryProvider)
            .savePhoto(
              uid,
              localDate: _localDate,
              view: view,
              jpegBytes: compressed,
            ),
      );
    } catch (error) {
      if (mounted)
        setState(() => _error = 'Photo could not be processed: $error');
    }
  }

  Future<void> _compare(List<ProgressPhoto> photos) async {
    if (photos.length < 2) {
      setState(
        () => _error = 'Add at least two private progress photos to compare.',
      );
      return;
    }
    final older = photos.last;
    final newer = photos.first;
    final repository = ref.read(bodyRepositoryProvider);
    final urls = await Future.wait([
      repository.photoUrl(older.storagePath),
      repository.photoUrl(newer.storagePath),
    ]);
    if (!mounted) return;
    var split = 0.5;
    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, update) => AlertDialog(
          title: Text('${older.localDate} · ${newer.localDate}'),
          content: SizedBox(
            width: 380,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  height: 400,
                  child: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.network(urls[0], fit: BoxFit.cover),
                      ClipRect(
                        child: Align(
                          alignment: Alignment.centerLeft,
                          widthFactor: split,
                          child: Image.network(
                            urls[1],
                            fit: BoxFit.cover,
                            width: 360,
                          ),
                        ),
                      ),
                      Align(
                        alignment: Alignment(split * 2 - 1, 0),
                        child: const VerticalDivider(
                          thickness: 3,
                          width: 3,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                ),
                Slider(
                  value: split,
                  onChanged: (value) => update(() => split = value),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profile = ref.watch(currentProfileProvider).value;
    final metrics = ref.watch(bodyMetricsProvider);
    final photos = ref.watch(progressPhotosProvider);
    return AppPage(
      appBar: AppBar(
        title: const Text('Body progress'),
        actions: [
          IconButton(
            tooltip: 'Add measurements',
            onPressed: () => _entry(),
            icon: const Icon(Icons.add_chart),
          ),
          IconButton(
            tooltip: 'Add progress photo',
            onPressed: _busy ? null : _addPhoto,
            icon: const Icon(Icons.add_a_photo_outlined),
          ),
        ],
      ),
      body: ListView(
        padding: AppLayout.pagePadding(context),
        children: [
          Text(
            'Body measurements',
            style: Theme.of(context).textTheme.headlineSmall,
          ),
          const SizedBox(height: 8),
          metrics.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) =>
                Text('Measurements could not be loaded: $error'),
            data: (items) {
              final weights = items
                  .where((item) => item.weightKg != null)
                  .toList()
                  .reversed
                  .toList();
              if (items.isEmpty)
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text(
                      'No body measurements yet. Add dated entries to see actual trends; missing dates are left blank.',
                    ),
                  ),
                );
              return Column(
                children: [
                  if (weights.length >= 2)
                    SizedBox(
                      height: 220,
                      child: LineChart(
                        LineChartData(
                          gridData: const FlGridData(show: true),
                          titlesData: const FlTitlesData(show: false),
                          lineBarsData: [
                            LineChartBarData(
                              isCurved: true,
                              color: Theme.of(context).colorScheme.primary,
                              spots: [
                                for (var i = 0; i < weights.length; i++)
                                  FlSpot(i.toDouble(), weights[i].weightKg!),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  if (weights.isNotEmpty)
                    Card(
                      child: ListTile(
                        title: Text(
                          'Latest weight · ${profile?.units.name == 'imperial' ? (weights.last.weightKg! / 0.45359237).toStringAsFixed(1) : weights.last.weightKg!.toStringAsFixed(1)} ${profile?.units.name == 'imperial' ? 'lb' : 'kg'}',
                        ),
                        subtitle: Text(weights.last.localDate),
                        leading: const Icon(Icons.monitor_weight_outlined),
                      ),
                    ),
                  for (final entry in items)
                    Card(
                      child: ExpansionTile(
                        title: Text(entry.localDate),
                        subtitle: Text(
                          [
                            if (entry.weightKg != null)
                              '${entry.weightKg!.toStringAsFixed(1)} kg',
                            if (entry.bodyFatPercent != null)
                              '${entry.bodyFatPercent!.toStringAsFixed(1)}% body fat',
                            ...entry.measurementsCm.entries.map(
                              (e) =>
                                  '${e.key} ${e.value.toStringAsFixed(1)} cm',
                            ),
                          ].join(' · '),
                        ),
                        trailing: entry.pending ? const Icon(Icons.sync) : null,
                        children: [
                          ListTile(
                            title: Text(
                              entry.note?.isNotEmpty == true
                                  ? entry.note!
                                  : 'Dated body entry',
                            ),
                            trailing: PopupMenuButton<String>(
                              onSelected: (value) async {
                                final uid = ref
                                    .read(authStateProvider)
                                    .value
                                    ?.uid;
                                if (value == 'edit') _entry(existing: entry);
                                if (value == 'delete' && uid != null)
                                  await _save(
                                    () => ref
                                        .read(bodyRepositoryProvider)
                                        .deleteMetric(uid, entry.id),
                                  );
                              },
                              itemBuilder: (_) => const [
                                PopupMenuItem(
                                  value: 'edit',
                                  child: Text('Edit'),
                                ),
                                PopupMenuItem(
                                  value: 'delete',
                                  child: Text('Delete'),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
          Row(
            children: [
              Expanded(
                child: Text(
                  'Private progress photos',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              TextButton(
                onPressed: () => _compare(photos.value ?? const []),
                child: const Text('Compare'),
              ),
            ],
          ),
          const Text(
            'Photos are re-encoded as JPEG to reduce size and remove embedded metadata before private upload.',
          ),
          photos.when(
            loading: () => const LinearProgressIndicator(),
            error: (error, _) => Text('Photos could not be loaded: $error'),
            data: (items) {
              if (items.isEmpty)
                return const Card(
                  child: Padding(
                    padding: EdgeInsets.all(18),
                    child: Text('No private progress photos yet.'),
                  ),
                );
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final photo in items)
                    SizedBox(
                      width: 108,
                      height: 142,
                      child: FutureBuilder<String>(
                        future: ref
                            .read(bodyRepositoryProvider)
                            .photoUrl(photo.storagePath),
                        builder: (context, snapshot) => snapshot.hasData
                            ? InkWell(
                                onLongPress: () async {
                                  final uid = ref
                                      .read(authStateProvider)
                                      .value
                                      ?.uid;
                                  if (uid == null) return;
                                  final confirm = await showDialog<bool>(
                                    context: context,
                                    builder: (context) => AlertDialog(
                                      title: const Text('Delete this photo?'),
                                      content: const Text(
                                        'This privately stored photo will be deleted from your account.',
                                      ),
                                      actions: [
                                        TextButton(
                                          onPressed: () =>
                                              Navigator.pop(context, false),
                                          child: const Text('Keep photo'),
                                        ),
                                        FilledButton(
                                          onPressed: () =>
                                              Navigator.pop(context, true),
                                          child: const Text('Delete'),
                                        ),
                                      ],
                                    ),
                                  );
                                  if (confirm == true)
                                    await _save(
                                      () => ref
                                          .read(bodyRepositoryProvider)
                                          .deletePhoto(
                                            uid,
                                            photo.id,
                                            photo.storagePath,
                                          ),
                                    );
                                },
                                child: Column(
                                  children: [
                                    Expanded(
                                      child: Image.network(
                                        snapshot.data!,
                                        width: 108,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    Text(
                                      '${photo.localDate} · ${photo.view}',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              )
                            : snapshot.hasError
                            ? const Center(
                                child: Icon(Icons.broken_image_outlined),
                              )
                            : const Center(child: CircularProgressIndicator()),
                      ),
                    ),
                ],
              );
            },
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.all(10),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      ),
    );
  }
}
