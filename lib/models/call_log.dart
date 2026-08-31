import 'package:cloud_firestore/cloud_firestore.dart';

enum CallType { voice, video }

enum CallOutcome { outgoing, incoming, missed }

/// One entry in the call history.
class CallLog {
  final String id;
  final String ownerId;
  final String peerId;
  final String peerName;
  final String? peerPhotoUrl;
  final CallType type;
  final CallOutcome outcome;
  final DateTime startedAt;
  final Duration duration;

  const CallLog({
    required this.id,
    required this.ownerId,
    required this.peerId,
    required this.peerName,
    this.peerPhotoUrl,
    required this.type,
    required this.outcome,
    required this.startedAt,
    this.duration = Duration.zero,
  });

  bool get isVideo => type == CallType.video;

  bool get isMissed => outcome == CallOutcome.missed;

  Map<String, dynamic> toMap() {
    return {
      'ownerId': ownerId,
      'peerId': peerId,
      'peerName': peerName,
      'peerPhotoUrl': peerPhotoUrl,
      'type': type.name,
      'outcome': outcome.name,
      'startedAt': startedAt.millisecondsSinceEpoch,
      'durationSeconds': duration.inSeconds,
    };
  }

  factory CallLog.fromDocument(DocumentSnapshot doc) {
    final data = (doc.data() as Map<String, dynamic>?) ?? const {};
    return CallLog(
      id: doc.id,
      ownerId: data['ownerId'] as String? ?? '',
      peerId: data['peerId'] as String? ?? '',
      peerName: data['peerName'] as String? ?? 'Unknown',
      peerPhotoUrl: data['peerPhotoUrl'] as String?,
      type: CallType.values.firstWhere(
        (t) => t.name == data['type'],
        orElse: () => CallType.voice,
      ),
      outcome: CallOutcome.values.firstWhere(
        (o) => o.name == data['outcome'],
        orElse: () => CallOutcome.outgoing,
      ),
      startedAt: DateTime.fromMillisecondsSinceEpoch(
        (data['startedAt'] as int?) ?? 0,
      ),
      duration: Duration(seconds: (data['durationSeconds'] as int?) ?? 0),
    );
  }
}
