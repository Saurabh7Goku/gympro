import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:fitforge_ai/core/errors/app_failure.dart';
import 'package:fitforge_ai/features/settings/data/account_deletion_service.dart';

class _Backend implements AccountDeletionBackend {
  final calls = <String>[];
  String? failAt;
  Completer<void>? confirmation;
  Future<void> _call(String phase) async {
    calls.add(phase);
    if (failAt == phase) throw StateError('Simulated failure');
    if (phase == 'reauthenticate') await confirmation?.future;
  }

  @override
  Future<void> reauthenticate(String? password) => _call('reauthenticate');
  @override
  Future<void> beginDeletion() => _call('begin');
  @override
  Future<void> deleteMedia() => _call('media');
  @override
  Future<void> deleteRecords() => _call('records');
  @override
  Future<void> deleteIdentity() => _call('identity');
}

void main() {
  test('explicit confirmation is required before any operation', () async {
    final backend = _Backend();
    await expectLater(
      AccountDeletionService(backend).delete(confirmation: ''),
      throwsA(isA<ValidationFailure>()),
    );
    expect(backend.calls, isEmpty);
  });
  test(
    'reauthenticates and removes private data before the identity',
    () async {
      final backend = _Backend();
      await AccountDeletionService(backend).delete(confirmation: 'DELETE');
      expect(backend.calls, [
        'reauthenticate',
        'begin',
        'media',
        'records',
        'identity',
      ]);
      expect(accountDeletionBusy.value, isFalse);
    },
  );
  for (final phase in ['reauthenticate', 'begin', 'media', 'records']) {
    test('$phase failure retains identity and allows a retry', () async {
      final backend = _Backend()..failAt = phase;
      final service = AccountDeletionService(backend);
      await expectLater(
        service.delete(confirmation: 'DELETE'),
        throwsStateError,
      );
      expect(backend.calls, isNot(contains('identity')));
      expect(accountDeletionBusy.value, isFalse);
      backend.failAt = null;
      await service.delete(confirmation: 'DELETE');
      expect(backend.calls.last, 'identity');
    });
  }
  test('repeated taps do not start parallel deletion jobs', () async {
    final backend = _Backend()..confirmation = Completer<void>();
    final service = AccountDeletionService(backend);
    final first = service.delete(confirmation: 'DELETE');
    await expectLater(
      service.delete(confirmation: 'DELETE'),
      throwsA(isA<ConflictFailure>()),
    );
    backend.confirmation!.complete();
    await first;
    expect(backend.calls.where((phase) => phase == 'identity').length, 1);
  });
}
