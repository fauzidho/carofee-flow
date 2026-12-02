import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/foundation.dart';

class AudioNotificationService {
  static final AudioNotificationService _instance = AudioNotificationService._internal();
  factory AudioNotificationService() => _instance;

  final AudioPlayer _player = AudioPlayer();

  AudioNotificationService._internal();

  Future<void> playNotificationSound() async {
    try {
      await _player.stop();
      await _player.play(AssetSource('notifikasi expired.mp4'));
      debugPrint('[AudioNotificationService] Played notification sound successfully');
    } catch (e) {
      debugPrint('[AudioNotificationService] Error playing notification sound: $e');
    }
  }
}
