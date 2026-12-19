/// Every failed call to the Synvera API, reduced to the server's own code.
class ApiException implements Exception {
  const ApiException(
    this.code, {
    this.status,
    this.retryAfter,
    this.issues = const {},
  });

  static const network = 'NETWORK';

  final String code;
  final int? status;
  final Duration? retryAfter;

  /// Field name to messages, sent by the API when validation fails.
  final Map<String, List<String>> issues;

  bool get isOffline => code == network;
  bool get isSignedOut => status == 401 && code == 'AUTH_REQUIRED';
  bool get isSubscriptionInactive => code == 'SUBSCRIPTION_INACTIVE';
  bool get isPlanLocked => code == 'FEATURE_NOT_INCLUDED';

  @override
  String toString() => 'ApiException($code, status: $status)';
}
