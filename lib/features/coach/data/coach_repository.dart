import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';

class CoachMessage {
  const CoachMessage({
    required this.id,
    required this.role,
    required this.text,
    required this.createdAt,
  });
  final String id;
  final String role;
  final String text;
  final DateTime? createdAt;

  factory CoachMessage.fromDoc(
    QueryDocumentSnapshot<Map<String, dynamic>> doc,
  ) {
    final value = doc.data()['createdAt'];
    return CoachMessage(
      id: doc.id,
      role: doc.data()['role'] as String? ?? 'user',
      text: doc.data()['text'] as String? ?? '',
      createdAt: value is Timestamp ? value.toDate() : null,
    );
  }
}

class CoachRepository {
  CoachRepository(this._firestore);
  final FirebaseFirestore _firestore;
  static const _uuid = Uuid();
  static const chatId = 'primary';

  CollectionReference<Map<String, dynamic>> _messages(String uid) => _firestore
      .collection('users')
      .doc(uid)
      .collection('chats')
      .doc(chatId)
      .collection('messages');

  Stream<List<CoachMessage>> watchMessages(String uid) => _messages(uid)
      .orderBy('createdAt', descending: true)
      .limit(60)
      .snapshots(includeMetadataChanges: true)
      .map(
        (snapshot) =>
            snapshot.docs.map(CoachMessage.fromDoc).toList(growable: false),
      );

  Future<List<CoachMessage>> recentMessages(String uid) async {
    final snapshot = await _messages(uid)
        .orderBy('createdAt', descending: true)
        .limit(20)
        .get();
    return snapshot.docs
        .map(CoachMessage.fromDoc)
        .toList(growable: false)
        .reversed
        .toList(growable: false);
  }

  Future<void> addMessage(String uid, String role, String text) async {
    if (!{'user', 'assistant'}.contains(role))
      throw ArgumentError.value(role, 'role');
    final trimmed = text.trim();
    if (trimmed.isEmpty || trimmed.length > 6000)
      throw ArgumentError('Message must contain 1–6000 characters.');
    await _messages(uid).doc(_uuid.v4()).set({
      'schemaVersion': 1,
      'role': role,
      'text': trimmed,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> clearMessages(String uid) async {
    final collection = _messages(uid);
    while (true) {
      final page = await collection.limit(400).get();
      if (page.docs.isEmpty) return;
      final batch = _firestore.batch();
      for (final document in page.docs) {
        batch.delete(document.reference);
      }
      await batch.commit();
    }
  }
}
