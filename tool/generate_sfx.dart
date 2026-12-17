import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int _sampleRate = 22050;

void main() {
  final outDir = Directory('assets/audio');
  if (!outDir.existsSync()) {
    outDir.createSync(recursive: true);
  }

  _writeWav('${outDir.path}/whoosh.wav', _genWhoosh());
  _writeWav('${outDir.path}/clang.wav', _genClang());
  _writeWav('${outDir.path}/thud.wav', _genThud());
  _writeWav('${outDir.path}/bullseye.wav', _genBullseye());
  _writeWav('${outDir.path}/ring.wav', _genRing());
  _writeWav('${outDir.path}/shatter.wav', _genShatter());

  stdout.writeln('Generated 6 SFX WAV files in ${outDir.path}');
}

/// 0.35 s swept low-pass white noise with smooth sin^1.5 envelope.
List<double> _genWhoosh() {
  const dur = 0.35;
  final n = (_sampleRate * dur).round();
  final rng = math.Random(101);
  final out = List<double>.filled(n, 0.0);
  var lp = 0.0;
  for (var i = 0; i < n; i++) {
    final u = i / (n - 1); // 0..1
    final alpha = u < 0.5
        ? 0.05 + (0.35 - 0.05) * (u / 0.5)
        : 0.35 + (0.10 - 0.35) * ((u - 0.5) / 0.5);
    final white = rng.nextDouble() * 2.0 - 1.0;
    lp += alpha * (white - lp);
    final env = math.pow(math.sin(math.pi * u).clamp(0.0, 1.0), 1.5).toDouble();
    out[i] = lp * env;
  }
  return _finalize(out);
}

/// 0.7 s metallic barrier clang: inharmonic sines + 3 ms impact click.
List<double> _genClang() {
  const dur = 0.7;
  final n = (_sampleRate * dur).round();
  final rng = math.Random(202);
  final out = List<double>.filled(n, 0.0);
  const freqs = [523.0, 1347.0, 2211.0, 3020.0];
  const amps = [1.0, 0.6, 0.4, 0.25];
  const decays = [5.0, 7.0, 9.0, 12.0];
  final clickSamples = (_sampleRate * 0.003).round();

  for (var i = 0; i < n; i++) {
    final t = i / _sampleRate;
    var s = 0.0;
    for (var k = 0; k < freqs.length; k++) {
      s += amps[k] * math.sin(2.0 * math.pi * freqs[k] * t) * math.exp(-decays[k] * t);
    }
    if (i < clickSamples) {
      s += (rng.nextDouble() * 2.0 - 1.0) * 1.4 * (1.0 - i / clickSamples);
    }
    out[i] = s;
  }
  return _finalize(out);
}

/// 0.2 s board impact thud: downward pitch-sliding sine + 10 ms low-passed noise.
List<double> _genThud() {
  const dur = 0.2;
  final n = (_sampleRate * dur).round();
  final rng = math.Random(303);
  final out = List<double>.filled(n, 0.0);
  final noiseSamples = (_sampleRate * 0.010).round();
  var phase = 0.0;
  var lp = 0.0;

  for (var i = 0; i < n; i++) {
    final t = i / _sampleRate;
    final u = i / (n - 1);
    final freq = 120.0 + (55.0 - 120.0) * u;
    phase += 2.0 * math.pi * freq / _sampleRate;
    var s = math.sin(phase) * math.exp(-18.0 * t);
    if (i < noiseSamples) {
      final white = rng.nextDouble() * 2.0 - 1.0;
      lp += 0.25 * (white - lp);
      s += lp * 0.9 * (1.0 - i / noiseSamples);
    }
    out[i] = s;
  }
  return _finalize(out);
}

/// 0.9 s bright bullseye chime: harmonic triad with 6 Hz shimmer.
List<double> _genBullseye() {
  const dur = 0.9;
  final n = (_sampleRate * dur).round();
  final out = List<double>.filled(n, 0.0);
  const freqs = [1318.5, 1975.5, 2637.0];
  const amps = [1.0, 0.5, 0.3];

  for (var i = 0; i < n; i++) {
    final t = i / _sampleRate;
    var s = 0.0;
    for (var k = 0; k < freqs.length; k++) {
      s += amps[k] * math.sin(2.0 * math.pi * freqs[k] * t);
    }
    final shimmer = 1.0 + 0.15 * math.sin(2.0 * math.pi * 6.0 * t);
    out[i] = s * math.exp(-4.0 * t) * shimmer;
  }
  return _finalize(out);
}

/// 0.32 s bonus ring arpeggio: 880, 1320, 1760 Hz at 0.1 s intervals.
List<double> _genRing() {
  const dur = 0.32;
  final n = (_sampleRate * dur).round();
  final out = List<double>.filled(n, 0.0);
  const notes = [880.0, 1320.0, 1760.0];

  for (var i = 0; i < n; i++) {
    final t = i / _sampleRate;
    var s = 0.0;
    for (var k = 0; k < notes.length; k++) {
      final start = k * 0.1;
      if (t >= start) {
        final lt = t - start;
        s += math.sin(2.0 * math.pi * notes[k] * lt) * math.exp(-16.0 * lt);
      }
    }
    out[i] = s;
  }
  return _finalize(out);
}

/// 0.5 s crystal/neon barrier shatter: high-passed noise burst + bright shards.
List<double> _genShatter() {
  const dur = 0.5;
  final n = (_sampleRate * dur).round();
  final rng = math.Random(505);
  final out = List<double>.filled(n, 0.0);

  // 6 high-frequency glass/neon shard pings with staggered onsets
  final shardFreqs = List.generate(6, (_) => 2500.0 + rng.nextDouble() * 3500.0);
  final shardOnsets = List.generate(6, (_) => rng.nextDouble() * 0.15);

  var prevNoise = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / _sampleRate;
    final x = rng.nextDouble() * 2.0 - 1.0;
    final hp = x - prevNoise;
    prevNoise = x;
    var s = hp * 0.7 * math.exp(-14.0 * t);

    for (var k = 0; k < shardFreqs.length; k++) {
      final onset = shardOnsets[k];
      if (t >= onset) {
        final lt = t - onset;
        s += 0.35 * math.sin(2.0 * math.pi * shardFreqs[k] * lt) * math.exp(-18.0 * lt);
      }
    }
    out[i] = s;
  }
  return _finalize(out);
}

/// Normalizes peak to ~0.8 and applies 5 ms fade-in/out to prevent clicks.
List<double> _finalize(List<double> samples) {
  var peak = 0.0;
  for (final s in samples) {
    final a = s.abs();
    if (a > peak) peak = a;
  }
  final scale = peak > 1e-9 ? 0.8 / peak : 1.0;
  final fadeN = math.min((_sampleRate * 0.005).round(), samples.length ~/ 2);

  final out = List<double>.filled(samples.length, 0.0);
  for (var i = 0; i < samples.length; i++) {
    var v = samples[i] * scale;
    if (i < fadeN) {
      v *= i / fadeN;
    } else if (i >= samples.length - fadeN) {
      v *= (samples.length - 1 - i) / fadeN;
    }
    out[i] = v.clamp(-1.0, 1.0);
  }
  return out;
}

void _writeWav(String path, List<double> samples) {
  const numChannels = 1;
  const bitsPerSample = 16;
  const byteRate = _sampleRate * numChannels * bitsPerSample ~/ 8;
  const blockAlign = numChannels * bitsPerSample ~/ 8;
  final dataSize = samples.length * blockAlign;
  final fileSize = 36 + dataSize;

  final bytes = ByteData(44 + dataSize);
  void writeAscii(int offset, String s) {
    for (var i = 0; i < s.length; i++) {
      bytes.setUint8(offset + i, s.codeUnitAt(i));
    }
  }

  writeAscii(0, 'RIFF');
  bytes.setUint32(4, fileSize, Endian.little);
  writeAscii(8, 'WAVE');
  writeAscii(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little); // PCM chunk size
  bytes.setUint16(20, 1, Endian.little); // PCM format
  bytes.setUint16(22, numChannels, Endian.little);
  bytes.setUint32(24, _sampleRate, Endian.little);
  bytes.setUint32(28, byteRate, Endian.little);
  bytes.setUint16(32, blockAlign, Endian.little);
  bytes.setUint16(34, bitsPerSample, Endian.little);
  writeAscii(36, 'data');
  bytes.setUint32(40, dataSize, Endian.little);

  for (var i = 0; i < samples.length; i++) {
    final pcm = (samples[i] * 32767.0).round().clamp(-32768, 32767);
    bytes.setInt16(44 + i * 2, pcm, Endian.little);
  }

  File(path).writeAsBytesSync(bytes.buffer.asUint8List());
}
