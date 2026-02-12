/// Data model representing a single interception event.
class InterceptionEvent {
  final int? id;
  final String packageName;
  final String appDisplayName;
  final DateTime timestamp;
  final String? intentReason; // null if user resisted
  final bool wasResisted;

  const InterceptionEvent({
    this.id,
    required this.packageName,
    required this.appDisplayName,
    required this.timestamp,
    this.intentReason,
    required this.wasResisted,
  });

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'packageName': packageName,
        'appDisplayName': appDisplayName,
        'timestamp': timestamp.millisecondsSinceEpoch,
        'intentReason': intentReason,
        'wasResisted': wasResisted ? 1 : 0,
      };

  factory InterceptionEvent.fromMap(Map<String, dynamic> map) =>
      InterceptionEvent(
        id: map['id'] as int?,
        packageName: map['packageName'] as String,
        appDisplayName: map['appDisplayName'] as String,
        timestamp:
            DateTime.fromMillisecondsSinceEpoch(map['timestamp'] as int),
        intentReason: map['intentReason'] as String?,
        wasResisted: (map['wasResisted'] as int) == 1,
      );
}
