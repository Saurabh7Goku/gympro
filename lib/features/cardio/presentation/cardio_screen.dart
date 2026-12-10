import '../../../core/widgets/premium_layout.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../auth/presentation/auth_providers.dart';
import '../../cardio/presentation/cardio_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import '../../../core/config/firebase_options_config.dart';

class CardioScreen extends ConsumerStatefulWidget {
  const CardioScreen({super.key});
  @override
  ConsumerState<CardioScreen> createState() => _CardioScreenState();
}

class _CardioScreenState extends ConsumerState<CardioScreen>
    with WidgetsBindingObserver {
  final _minutes = TextEditingController(text: '30');
  final _distance = TextEditingController();
  final _avgHr = TextEditingController();
  final _maxHr = TextEditingController();
  String _modality = 'running';
  String _gpsModality = 'running';
  int _effort = 3;
  bool _busy = false;
  bool _tracking = false;
  bool _paused = false;
  int _elapsed = 0;
  double _distanceMeters = 0;
  Position? _lastPosition;
  StreamSubscription<Position>? _positionSubscription;
  Timer? _timer;
  final List<Map<String, dynamic>> _route = [];
  String? _error;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _positionSubscription?.cancel();
    _timer?.cancel();
    _minutes.dispose();
    _distance.dispose();
    _avgHr.dispose();
    _maxHr.dispose();
    WakelockPlus.disable();
    super.dispose();
  }

  Future<void> _saveManual() async {
    final uid = ref.read(authStateProvider).value?.uid;
    final profile = ref.read(currentProfileProvider).value;
    final minutes = int.tryParse(_minutes.text);
    final distance = double.tryParse(_distance.text);
    if (uid == null ||
        profile == null ||
        minutes == null ||
        minutes < 1 ||
        (_distance.text.isNotEmpty && (distance == null || distance < 0))) {
      setState(() => _error = 'Enter a valid duration and optional distance.');
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(cardioRepositoryProvider)
          .saveManual(
            uid,
            modality: _modality,
            durationSeconds: minutes * 60,
            distanceKm: distance == null
                ? null
                : (profile.units.name == 'imperial'
                      ? distance * 1.609344
                      : distance),
            averageHeartRate: double.tryParse(_avgHr.text),
            maxHeartRate: double.tryParse(_maxHr.text),
            weightKg: profile.weightKg,
            effort: _effort,
          );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Cardio activity saved to your account.'),
          ),
        );
      if (mounted) {
        _minutes.text = '30';
        _distance.clear();
        _avgHr.clear();
        _maxHr.clear();
      }
    } catch (error) {
      if (mounted)
        setState(() => _error = 'Activity could not be saved: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _startGps() async {
    setState(() => _error = null);
    if (ref.read(currentProfileProvider).value?.locationConsent != true) {
      setState(
        () => _error = 'Enable location and route storage in Settings before starting GPS. Manual cardio remains available.',
      );
      return;
    }
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      setState(
        () => _error =
            'Turn on location services or use manual activity logging.',
      );
      return;
    }
    var permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied)
      permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      setState(
        () => _error = 'Location access is denied. Manual cardio logging remains available in the form below.',
      );
      return;
    }
    setState(() {
      _tracking = true;
      _paused = false;
      _elapsed = 0;
      _distanceMeters = 0;
      _lastPosition = null;
      _route.clear();
    });
    await WakelockPlus.enable();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted && !_paused) setState(() => _elapsed++);
    });
    await _listenForPositions();
  }

  Future<void> _listenForPositions() async {
    final locationSettings = LocationSettings(
      accuracy: LocationAccuracy.best,
      distanceFilter: 5,
      timeLimit: const Duration(minutes: 20),
    );
    await _positionSubscription?.cancel();
    _positionSubscription =
        Geolocator.getPositionStream(locationSettings: locationSettings).listen(
          _acceptPosition,
          onError: (Object error) {
            if (mounted) setState(() => _error = 'GPS paused: $error');
          },
        );
  }

  void _acceptPosition(Position position) {
    final age = DateTime.now().difference(position.timestamp);
    if (position.accuracy > 25 ||
        age > const Duration(seconds: 15) ||
        age < const Duration(seconds: -15))
      return;
    final previous = _lastPosition;
    if (previous != null) {
      final seconds = position.timestamp
          .difference(previous.timestamp)
          .inSeconds;
      final meters = Geolocator.distanceBetween(
        previous.latitude,
        previous.longitude,
        position.latitude,
        position.longitude,
      );
      if (seconds <= 0 || (meters > 200 && seconds < 10)) return;
      _distanceMeters += meters;
    }
    _lastPosition = position;
    if (_route.length < 10000)
      _route.add({
        'lat': double.parse(position.latitude.toStringAsFixed(5)),
        'lng': double.parse(position.longitude.toStringAsFixed(5)),
        'altitudeM': position.altitude,
        'accuracyM': position.accuracy,
        'recordedAt': position.timestamp.toUtc().toIso8601String(),
      });
    if (mounted) setState(() {});
  }

  Future<void> _pauseGps() async {
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    setState(() => _paused = true);
  }

  Future<void> _resumeGps() async {
    setState(() => _paused = false);
    await _listenForPositions();
  }

  Future<void> _finishGps() async {
    final uid = ref.read(authStateProvider).value?.uid;
    final profile = ref.read(currentProfileProvider).value;
    if (uid == null || profile == null) return;
    await _positionSubscription?.cancel();
    _positionSubscription = null;
    _timer?.cancel();
    _timer = null;
    if (_route.length < 2 || _distanceMeters < 20) {
      setState(
        () => _error = 'Record more GPS points before saving, or finish without GPS and enter a manual activity.',
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(cardioRepositoryProvider)
          .saveOutdoor(
            uid,
            modality: _gpsModality,
            durationSeconds: _elapsed,
            distanceKm: _distanceMeters / 1000,
            route: _route,
            weightKg: profile.weightKg,
            effort: _effort,
          );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('GPS activity and private route saved.'),
          ),
        );
        _stopGpsState();
      }
    } catch (error) {
      if (mounted)
        setState(() => _error = 'GPS activity could not be saved: $error');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _discardGps() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Discard GPS activity?'),
        content: const Text(
          'The route currently held by this screen will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep recording'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    if (confirm == true) _stopGpsState();
  }

  void _stopGpsState() {
    _timer?.cancel();
    _positionSubscription?.cancel();
    _positionSubscription = null;
    _timer = null;
    WakelockPlus.disable();
    setState(() {
      _tracking = false;
      _paused = false;
      _route.clear();
      _distanceMeters = 0;
      _elapsed = 0;
    });
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_tracking && state == AppLifecycleState.paused)
      setState(
        () => _error = 'Tracking may pause when this app is in the background. Background GPS requires platform setup and device verification.',
      );
  }

  @override
  Widget build(BuildContext context) => AppPage(
    appBar: AppBar(title: const Text('Cardio')),
    body: ListView(
      padding: AppLayout.pagePadding(context),
      children: [
        Text(
          'Track an activity',
          style: Theme.of(context).textTheme.headlineSmall,
        ),
        const SizedBox(height: 8),
        const Text(
          'Manual activities work when GPS or health permissions are denied. Calories are MET-based estimates; heart-rate zones are shown only when timestamped samples are available.',
        ),
        if (_error != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Text(
              _error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        const SizedBox(height: 14),
        if (!_tracking)
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    'Outdoor GPS',
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 8),
                  const Text(
                    'GPS tracking uses foreground location. This app does not promise tracking through force-stop or unconfigured background modes.',
                  ),
                  DropdownButtonFormField<String>(
                    value: _gpsModality,
                    decoration: const InputDecoration(labelText: 'Activity'),
                    items: const ['running', 'walking', 'cycling']
                        .map((v) => DropdownMenuItem(value: v, child: Text(v)))
                        .toList(),
                    onChanged: (v) =>
                        setState(() => _gpsModality = v ?? _gpsModality),
                  ),
                  const SizedBox(height: 12),
                  FilledButton.icon(
                    onPressed: _busy ? null : _startGps,
                    icon: const Icon(Icons.my_location),
                    label: const Text('Start GPS activity'),
                  ),
                ],
              ),
            ),
          )
        else
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _gpsModality,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    '${(_elapsed ~/ 60).toString().padLeft(2, '0')}:${(_elapsed % 60).toString().padLeft(2, '0')}',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  Text(
                    '${(_distanceMeters / 1000).toStringAsFixed(2)} km · ${_route.length} GPS points${_paused ? ' · Paused' : ' · Recording'}',
                  ),
                  if (_route.length > 1 &&
                      FirebaseOptionsConfig.mapTileUrl.isNotEmpty)
                    SizedBox(
                      height: 240,
                      child: FlutterMap(
                        options: MapOptions(
                          initialCenter: LatLng(
                            _route.last['lat'] as double,
                            _route.last['lng'] as double,
                          ),
                          initialZoom: 15,
                        ),
                        children: [
                          TileLayer(
                            urlTemplate: FirebaseOptionsConfig.mapTileUrl,
                            userAgentPackageName: 'com.fitforge.ai',
                          ),
                          PolylineLayer(
                            polylines: [
                              Polyline(
                                points: _route
                                    .map(
                                      (point) => LatLng(
                                        point['lat'] as double,
                                        point['lng'] as double,
                                      ),
                                    )
                                    .toList(),
                                color: Theme.of(context).colorScheme.primary,
                                strokeWidth: 4,
                              ),
                            ],
                          ),
                          const RichAttributionWidget(
                            attributions: [
                              TextSourceAttribution(
                                '© OpenStreetMap contributors',
                              ),
                            ],
                          ),
                        ],
                      ),
                    )
                  else if (_route.length > 1)
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 10),
                      child: Text(
                        'Add MAP_TILE_URL in your environment to see the route map. GPS points remain private in your route file.',
                      ),
                    ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: _paused ? _resumeGps : _pauseGps,
                          child: Text(_paused ? 'Resume' : 'Pause'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: FilledButton(
                          onPressed: _busy ? null : _finishGps,
                          child: const Text('Finish and save'),
                        ),
                      ),
                    ],
                  ),
                  TextButton(
                    onPressed: _busy ? null : _discardGps,
                    child: const Text('Discard activity'),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 18),
        Card(
          child: Padding(
            padding: AppLayout.pagePadding(context),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Manual activity',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: _modality,
                  decoration: const InputDecoration(labelText: 'Activity'),
                  items:
                      const [
                            'running',
                            'walking',
                            'cycling',
                            'swimming',
                            'rowing',
                            'elliptical',
                            'treadmill',
                            'stationary_bike',
                            'other',
                          ]
                          .map(
                            (v) => DropdownMenuItem(value: v, child: Text(v)),
                          )
                          .toList(),
                  onChanged: (v) => setState(() => _modality = v ?? _modality),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _minutes,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Duration',
                          suffixText: 'min',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _distance,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        decoration: InputDecoration(
                          labelText:
                              'Distance (${ref.watch(currentProfileProvider).value?.units.name == 'imperial' ? 'mi' : 'km'})',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _avgHr,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Average HR (optional)',
                          suffixText: 'bpm',
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: TextField(
                        controller: _maxHr,
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                          labelText: 'Max HR (optional)',
                          suffixText: 'bpm',
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<int>(
                  value: _effort,
                  decoration: const InputDecoration(
                    labelText: 'Perceived effort',
                  ),
                  items: const [1, 2, 3, 4, 5]
                      .map(
                        (v) =>
                            DropdownMenuItem(value: v, child: Text('$v / 5')),
                      )
                      .toList(),
                  onChanged: (v) => setState(() => _effort = v ?? 3),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: _busy || _tracking ? null : _saveManual,
                  child: Text(_busy ? 'Saving…' : 'Save activity'),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        TextButton.icon(
          onPressed: () => context.push('/health'),
          icon: const Icon(Icons.favorite_border),
          label: const Text('Health data connections'),
        ),
      ],
    ),
  );
}
