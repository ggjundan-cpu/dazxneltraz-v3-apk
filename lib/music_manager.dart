class MusicManager {
  static final MusicManager _instance = MusicManager._internal();
  bool _enabled = true;

  factory MusicManager() {
    return _instance;
  }

  MusicManager._internal();

  bool get isEnabled => _enabled;

  void setEnabled(bool enabled) {
    _enabled = enabled;
    // Implement actual music/audio muting here if needed
    // For now, just toggle the flag
  }

  void playSound() {
    if (_enabled) {
      // Play sound logic here
    }
  }

  void stopSound() {
    // Stop sound logic here
  }
}
