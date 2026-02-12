/// Data model for a protected (monitored) app.
class ProtectedApp {
  final String packageName;
  final String displayName;
  final bool isEnabled;

  const ProtectedApp({
    required this.packageName,
    required this.displayName,
    this.isEnabled = true,
  });

  ProtectedApp copyWith({
    String? packageName,
    String? displayName,
    bool? isEnabled,
  }) {
    return ProtectedApp(
      packageName: packageName ?? this.packageName,
      displayName: displayName ?? this.displayName,
      isEnabled: isEnabled ?? this.isEnabled,
    );
  }

  Map<String, dynamic> toJson() => {
        'packageName': packageName,
        'displayName': displayName,
        'isEnabled': isEnabled,
      };

  factory ProtectedApp.fromJson(Map<String, dynamic> json) => ProtectedApp(
        packageName: json['packageName'] as String,
        displayName: json['displayName'] as String,
        isEnabled: json['isEnabled'] as bool? ?? true,
      );

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is ProtectedApp &&
          runtimeType == other.runtimeType &&
          packageName == other.packageName;

  @override
  int get hashCode => packageName.hashCode;

  @override
  String toString() => 'ProtectedApp($displayName, $packageName)';
}
