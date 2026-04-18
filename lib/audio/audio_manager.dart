import 'dart:async';

import 'package:audioplayers/audioplayers.dart';
import 'package:flame_audio/flame_audio.dart';
import 'package:flutter/foundation.dart';
import 'package:vibration/vibration.dart';

import '../core/game_config.dart';

/// Owns every sound the game plays. Separating audio from components lets us
/// throttle expensive operations (engine loop re-starts, horn spam) and
/// gracefully degrade when assets are missing.
class AudioManager {
  final AudioPlayer _engine = AudioPlayer(playerId: 'engine-loop');
  final AudioPlayer _brake = AudioPlayer(playerId: 'brake');
  final AudioPlayer _horn = AudioPlayer(playerId: 'horn');
  final AudioPlayer _chime = AudioPlayer(playerId: 'chime');
  final AudioPlayer _ambient = AudioPlayer(playerId: 'ambient');

  bool _ready = false;
  bool _hasVibrator = false;
  bool _engineRunning = false;

  /// Preload sound effects + music. Safe to call multiple times.
  Future<void> preload() async {
    if (_ready) return;
    try {
      // Flame Audio handles the bgm from assets/audio/music/.
      await FlameAudio.audioCache.loadAll([
        'sfx/engine_loop.ogg',
        'sfx/brake.ogg',
        'sfx/horn.ogg',
        'sfx/stop_chime.ogg',
        'sfx/ambient_traffic.ogg',
      ]);

      _engine
        ..setReleaseMode(ReleaseMode.loop)
        ..setPlayerMode(PlayerMode.lowLatency);
      _ambient
        ..setReleaseMode(ReleaseMode.loop)
        ..setPlayerMode(PlayerMode.lowLatency);
      _brake.setPlayerMode(PlayerMode.lowLatency);
      _horn.setPlayerMode(PlayerMode.lowLatency);
      _chime.setPlayerMode(PlayerMode.lowLatency);

      _hasVibrator = (await Vibration.hasVibrator()) ?? false;
      _ready = true;
    } catch (e) {
      if (kDebugMode) debugPrint('[AudioManager] preload failed: $e');
    }
  }

  // --- Engine loop ------------------------------------------------------

  Future<void> startEngine() async {
    if (!_ready || _engineRunning) return;
    try {
      await _engine.play(AssetSource('audio/sfx/engine_loop.ogg'));
      await _engine.setVolume(GameConfig.engineVolume);
      _engineRunning = true;
    } catch (_) {}
  }

  Future<void> pauseEngine() async {
    if (!_engineRunning) return;
    await _engine.pause();
  }

  Future<void> resumeEngine() async {
    if (!_engineRunning) return;
    await _engine.resume();
  }

  /// Called from the game loop to match pitch/volume to speed.
  Future<void> updateEngineForSpeed(double speedKmh) async {
    if (!_ready) return;
    if (!_engineRunning) await startEngine();

    final normalized =
        (speedKmh.abs() / GameConfig.maxSpeedKmh).clamp(0.0, 1.0);
    final pitch = GameConfig.enginePitchMin +
        (GameConfig.enginePitchMax - GameConfig.enginePitchMin) * normalized;
    try {
      await _engine.setPlaybackRate(pitch);
      await _engine.setVolume(
        GameConfig.engineVolume * (0.45 + 0.55 * normalized),
      );
    } catch (_) {}
  }

  // --- One-shot SFX -----------------------------------------------------

  Future<void> playBrake({double intensity = 1.0}) async {
    if (!_ready) return;
    try {
      await _brake.stop();
      await _brake.setVolume(intensity.clamp(0.2, 1.0));
      await _brake.play(AssetSource('audio/sfx/brake.ogg'));
    } catch (_) {}
  }

  Future<void> playHorn() async {
    if (!_ready) return;
    try {
      await _horn.stop();
      await _horn.play(AssetSource('audio/sfx/horn.ogg'));
    } catch (_) {}
    _buzz(80);
  }

  Future<void> playChime() async {
    if (!_ready) return;
    try {
      await _chime.stop();
      await _chime.play(AssetSource('audio/sfx/stop_chime.ogg'));
    } catch (_) {}
  }

  Future<void> startAmbient() async {
    if (!_ready) return;
    try {
      await _ambient.setVolume(0.35);
      await _ambient.play(AssetSource('audio/sfx/ambient_traffic.ogg'));
    } catch (_) {}
  }

  // --- Haptics ----------------------------------------------------------

  void _buzz(int ms) {
    if (!_hasVibrator) return;
    try {
      Vibration.vibrate(duration: ms);
    } catch (_) {}
  }

  void impact(double severity) {
    if (!_hasVibrator) return;
    final ms = (80 + severity * 240).toInt();
    Vibration.vibrate(duration: ms, amplitude: (severity * 255).toInt());
  }

  // --- Cleanup ----------------------------------------------------------

  Future<void> dispose() async {
    await Future.wait([
      _engine.dispose(),
      _brake.dispose(),
      _horn.dispose(),
      _chime.dispose(),
      _ambient.dispose(),
    ]);
  }
}
