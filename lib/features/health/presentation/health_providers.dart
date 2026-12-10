import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../data/health_repository.dart';

final healthRepositoryProvider = Provider<HealthRepository>(
  (ref) => HealthRepository(),
);
