/// Remembers whether this device already showed the first-use steps.
///
/// It belongs to the device, not to the user's data: it is not in the
/// database and it will not sync.
abstract interface class FirstUseRepository {
  /// Whether the steps were finished on this device.
  Future<bool> isSeen();

  /// Records that the steps were finished.
  Future<void> markSeen();
}
