import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:uuid/uuid.dart';

import '../core/dates.dart';
import '../core/doc_store.dart';
import '../logic/membership.dart';
import '../models/models.dart';
import 'providers.dart';
import 'session.dart';

const _uuid = Uuid();
String newId() => _uuid.v4().replaceAll('-', '').substring(0, 20);

final gymActionsProvider = Provider<GymActions>((ref) => GymActions(ref.watch(storeProvider), ref.watch(gymPathProvider)));
final myActionsProvider = Provider<MyActions>((ref) => MyActions(ref));

const paymentMethods = ['UPI', 'Cash', 'Card', 'Bank transfer'];

/// Changes to gym records, made by the owner or a trainer.
class GymActions {
  GymActions(this.store, this.gym, {DateTime Function()? now}) : _now = now ?? DateTime.now;
  final DocStore store;
  final String gym;
  final DateTime Function() _now;
  String get _today => dayKey(_now());
  String get _stamp => _now().toUtc().toIso8601String();

  Future<void> save(String collection, String? id, Json data) => store.put('$gym/$collection/${id ?? newId()}', data, merge: true);
  Future<void> delete(String collection, String id) => store.remove('$gym/$collection/$id');
  Future<void> updateGym(Json data) => store.put(gym, data, merge: true);

  Future<String> addMember({required String name, required String phone, String notes = ''}) async {
    final id = newId();
    await store.put('$gym/members/$id', {'name': name.trim(), 'phone': phone.trim(), 'notes': notes.trim(), 'joinedOn': _today, 'due': 0});
    return id;
  }

  Future<void> updateMember(String id, Json data) => store.put('$gym/members/$id', data, merge: true);

  /// One visit per member per day, so scanning twice changes nothing.
  /// Returns false when the member was already checked in.
  Future<bool> checkIn({required String memberId, required String name, String via = 'desk'}) async {
    final path = '$gym/attendance/${_today}_$memberId';
    if (await store.read(path) != null) return false;
    await store.put(path, {'memberId': memberId, 'memberName': name, 'date': _today, 'at': _stamp, 'via': via});
    return true;
  }

  Json _payment(Member m, num amount, String method, {MembershipPlan? plan, String ref = '', String status = 'confirmed'}) => {
        'memberId': m.id, 'memberName': m.name, 'amount': amount, 'method': method, 'date': _today, 'at': _stamp, 'status': status,
        'ref': ref, 'note': plan?.name ?? 'Balance', if (plan != null) 'planId': plan.id,
      };

  Json _renew(Member m, MembershipPlan plan, num paid) {
    final r = renewal(endsOn: m.endsOnFrom(_now()), months: plan.months, now: _now());
    return {
      'planId': plan.id, 'planName': plan.name, 'frozen': false, 'endsOn': r.endsOn,
      // Keep the original start while the current period is still running.
      'startsOn': m.standing(_now()) == Standing.active || m.standing(_now()) == Standing.dueSoon ? m.startsOn ?? r.startsOn : r.startsOn,
      'due': _floor(m.due + plan.price - paid),
    };
  }

  static num _floor(num v) => v < 0 ? 0 : v;

  Future<void> renew(Member m, MembershipPlan plan, {required num paid, required String method}) => store.commit([
        if (paid > 0) Write('$gym/payments/${newId()}', _payment(m, paid, method, plan: plan)),
        Write('$gym/members/${m.id}', _renew(m, plan, paid)),
      ]);

  Future<void> collectBalance(Member m, num amount, String method) => store.commit([
        Write('$gym/payments/${newId()}', _payment(m, amount, method)),
        Write('$gym/members/${m.id}', {'due': _floor(m.due - amount)}),
      ]);

  /// Called by a member after paying by UPI. It changes nothing until confirmed.
  Future<void> reportPayment(Member m, num amount, {MembershipPlan? plan, required String ref}) =>
      store.put('$gym/payments/${newId()}', _payment(m, amount, 'UPI', plan: plan, ref: ref.trim(), status: 'submitted'));

  Future<void> confirmPayment(Payment p, Member m, MembershipPlan? plan) => store.commit([
        Write('$gym/payments/${p.id}', {'status': 'confirmed', 'date': _today}),
        Write('$gym/members/${m.id}', plan == null ? {'due': _floor(m.due - p.amount)} : _renew(m, plan, p.amount)),
      ]);

  /// Pausing remembers the days left. Resuming gives them back from today.
  Future<void> setFrozen(Member m, bool freeze) {
    if (freeze) {
      final end = parseDay(m.endsOn);
      final left = end == null ? 0 : daysBetween(_now(), end);
      return updateMember(m.id, {'frozen': true, 'daysLeft': left < 0 ? 0 : left});
    }
    return updateMember(m.id, {'frozen': false, if (m.endsOn != null) 'endsOn': dayKey(addDays(dateOnly(_now()), m.data.whole('daysLeft')))});
  }

  /// Lets someone who asked to join into the gym. Links an existing record
  /// when the front desk had already added them.
  Future<void> approve(Doc request, {Member? existing, Role role = Role.member}) {
    final uid = request.id, r = request.data;
    if (role == Role.trainer) {
      return store.commit([
        Write('$gym/access/$uid', {'role': role.name, 'name': r.str('name')}),
        Write.delete('$gym/requests/$uid'),
      ]);
    }
    final id = existing?.id ?? uid;
    return store.commit([
      Write('$gym/members/$id', {
        'uid': uid, 'email': r.str('email'),
        if (existing == null) ...{'name': r.str('name'), 'phone': r.str('phone'), 'joinedOn': _today, 'due': 0},
      }),
      Write('$gym/access/$uid', {'role': role.name, 'memberId': id, 'name': r.str('name')}),
      Write.delete('$gym/requests/$uid'),
    ]);
  }

  Future<void> removeMember(Member m) => store.commit([
        Write.delete('$gym/members/${m.id}'),
        if (m.uid != null) Write.delete('$gym/access/${m.uid}'),
      ]);

  static String csv(List<List<Object?>> rows) => const LineSplitter()
      .convert(rows.map((r) => r.map(_cell).join(',')).join('\n')).join('\r\n');

  /// Quotes text and disarms values a spreadsheet would run as a formula.
  static String _cell(Object? v) {
    var s = '${v ?? ''}'.replaceAll(RegExp(r'[\r\n]+'), ' ');
    if (v is String && RegExp(r'^[=+\-@\t]').hasMatch(s)) s = "'$s";
    return RegExp(r'[",]').hasMatch(s) ? '"${s.replaceAll('"', '""')}"' : s;
  }
}

/// Changes to a person's own training, food and body records.
class MyActions {
  MyActions(this.ref);
  final Ref ref;
  DocStore get _store => ref.read(storeProvider);
  String get _me => ref.read(userPathProvider);

  Future<void> updateMe(Json data) => _store.put(_me, data, merge: true);
  Future<void> saveProfile(Json profile) => updateMe({'profile': {...ref.read(profileProvider), ...profile}});
  Future<void> save(String collection, String? id, Json data) => _store.put('$_me/$collection/${id ?? newId()}', data, merge: true);
  Future<void> delete(String collection, String id) => _store.remove('$_me/$collection/$id');

  Future<void> addWater(String day, int ml) async {
    final now = ref.read(dayLogProvider(day)).value?.whole('waterMl') ?? 0;
    await _store.put('$_me/days/$day', {'waterMl': (now + ml).clamp(0, 10000)}, merge: true);
  }

  Future<void> logBody(String day, Json values) => _store.put('$_me/body/$day', {'date': day, ...values}, merge: true);

  /// Marks a program as the one to follow. Null returns to the gym's choice.
  Future<void> follow(String? programId) => updateMe({'programId': programId});

  /// Publishes this member's own totals so challenge boards can be ranked
  /// without exposing anyone's workouts.
  Future<void> syncChallenges() async {
    final s = ref.read(sessionProvider);
    if (s.memberId == null) return;
    final today = dayKey(ref.read(todayProvider));
    for (final c in ref.read(challengesProvider).value ?? const <Doc>[]) {
      final from = c.data.str('startsOn'), to = c.data.str('endsOn');
      if (today.compareTo(from) < 0 || today.compareTo(to) > 0) continue;
      bool inside(String d) => d.compareTo(from) >= 0 && d.compareTo(to) <= 0;
      final workouts = [for (final w in ref.read(workoutsProvider).value ?? const <Workout>[]) if (inside(dayKey(w.startedAt))) w];
      final value = switch (c.data.str('metric')) {
        'visits' => (ref.read(memberVisitsProvider(s.memberId!)).value ?? const <Doc>[]).where((v) => inside(v.data.str('date'))).length,
        'volume' => workouts.fold<double>(0, (a, w) => a + w.volume).round(),
        'minutes' => workouts.fold<int>(0, (a, w) => a + w.minutes),
        _ => workouts.length,
      };
      final id = '${c.id}_${s.memberId}';
      final mine = ref.read(scoresProvider(c.id)).value?.where((d) => d.id == id).firstOrNull;
      if (mine?.data.whole('value', -1) == value || (mine == null && value == 0)) continue;
      await _store.put('${ref.read(gymPathProvider)}/scores/$id', {'challengeId': c.id, 'memberId': s.memberId, 'name': s.name, 'value': value});
    }
  }
}
