import 'dart:async';

import 'package:flame_audio/flame_audio.dart';

import 'storage_service.dart';

enum Sfx { whoosh, clang, thud, bullseye, ring, shatter }

/// Lightweight sound effect wrapper backed by pre-generated WAV assets.
class AudioService {
  AudioService._();

  static bool _ready = false;
  static bool muted = false;

  static const Map<Sfx, String> _files = {
    Sfx.whoosh: 'whoosh.wav',
    Sfx.clang: 'clang.wav',
    Sfx.thud: 'thud.wav',
    Sfx.bullseye: 'bullseye.wav',
    Sfx.ring: 'ring.wav',
    Sfx.shatter: 'shatter.wav',
  };

  static const Map<Sfx, double> _defaultVolumes = {
    Sfx.whoosh: 0.45,
    Sfx.clang: 0.70,
    Sfx.thud: 0.80,
    Sfx.bullseye: 0.65,
    Sfx.ring: 0.55,
    Sfx.shatter: 0.70,
  };

  static Future<void> init() async {
    muted = StorageService.soundMuted;
    try {
      await FlameAudio.audioCache.loadAll(_files.values.toList());
      _ready = true;
    } catch (_) {
      _ready = false;
    }
  }

  static void play(Sfx sfx, {double? volume}) {
    if (muted || !_ready) return;
    final file = _files[sfx];
    if (file == null) return;
    final vol = volume ?? _defaultVolumes[sfx] ?? 0.7;
    try {
      unawaited(
        FlameAudio.play(file, volume: vol)
            .then<void>((_) {})
            .catchError((Object _) {}),
      );
    } catch (_) {
      // Ignore audio failures (e.g. autoplay blocked or headless test).
    }
  }
}
