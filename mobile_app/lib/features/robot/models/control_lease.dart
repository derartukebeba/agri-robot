class ControlLease {
  const ControlLease({
    required this.leaseId,
    required this.expiresAt,
  });

  final String leaseId;
  final DateTime expiresAt;

  factory ControlLease.fromJson(Map<String, dynamic> json) {
    return ControlLease(
      leaseId: (json['lease_id'] ?? '').toString(),
      expiresAt: DateTime.tryParse(json['expires_at']?.toString() ?? '') ??
          DateTime.now().add(const Duration(seconds: 5)),
    );
  }
}
