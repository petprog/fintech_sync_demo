/// Repository contract for push notifications.
abstract class NotificationRepository {
  /// Get the FCM device token.
  Future<String?> getToken();

  /// Watch incoming foreground messages.
  Stream<Map<String, dynamic>> onMessage();

  /// Handle background message processing.
  /// [Interview note]: Background messages run in a separate isolate on Android.
  /// This method registers the handler, but the actual handler function must
  /// be a top-level function (not a method) due to isolate constraints.
  Future<void> setupBackgroundHandler();

  /// Stream of notification taps (user opened a notification).
  Stream<Map<String, dynamic>> onNotificationTap();
}
