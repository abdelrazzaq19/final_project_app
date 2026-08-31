import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_project_app/models/call_log.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:flutter/foundation.dart';

/// Stores and reads the per-user call history.
///
/// Entries are written under the caller's own uid so each user only ever reads
/// their own history, which keeps the Firestore rules simple.
class CallLogService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _collection =>
      _firestore.collection(AppConstants.callsCollection);

  Future<void> record({
    required String ownerId,
    required UserModel peer,
    required CallType type,
    CallOutcome outcome = CallOutcome.outgoing,
    Duration duration = Duration.zero,
  }) async {
    final log = CallLog(
      id: '',
      ownerId: ownerId,
      peerId: peer.uid,
      peerName: peer.name,
      peerPhotoUrl: peer.photoUrl,
      type: type,
      outcome: outcome,
      startedAt: DateTime.now(),
      duration: duration,
    );

    try {
      await _collection.add(log.toMap());
    } catch (e) {
      // History is a convenience, never a reason to block placing a call.
      debugPrint('Failed to record call log: $e');
    }
  }

  Stream<List<CallLog>> historyFor(String ownerId, {int limit = 100}) {
    return _collection
        .where('ownerId', isEqualTo: ownerId)
        .orderBy('startedAt', descending: true)
        .limit(limit)
        .snapshots()
        .map((snap) => snap.docs.map(CallLog.fromDocument).toList());
  }

  Future<void> delete(String id) => _collection.doc(id).delete();

  Future<void> clearAll(String ownerId) async {
    final snapshot = await _collection
        .where('ownerId', isEqualTo: ownerId)
        .get();
    final batch = _firestore.batch();
    for (final doc in snapshot.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
  }
}
