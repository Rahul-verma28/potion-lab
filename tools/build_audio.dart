// Synthesizes the sound effects and music loops, then encodes them to AAC (.m4a)
// in assets/audio/ with ffmpeg. AAC plays on both iOS and Android (OGG does not
// play on iOS).
//
// Run from the project root (ffmpeg must be on PATH, or set FFMPEG=path):
//   dart run tools/build_audio.dart
//
// These are simple synthesized placeholder sounds, not recorded or licensed
// audio. Swap in final sound design later by replacing the files in assets/audio.
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

const int sr = 22050; // sample rate for everything (keeps files small)
const double twoPi = 2 * math.pi;

Future<void> main() async {
  final wavDir = Directory('build/audio_wav')..createSync(recursive: true);
  final outDir = Directory('assets/audio')..createSync(recursive: true);
  final rng = math.Random(42);

  final sfx = <String, Float64List>{
    'tap': _tone(1200, 0.04, decay: 60),
    'lift': _sweep(400, 800, 0.12, decay: 10),
    'pour': _gurgle(0.6, rng),
    'splash': _noise(0.25, rng, decay: 14, gain: 0.6),
    'bonk': _tone(220, 0.15, decay: 14, wave: _square),
    'frozen_crack': _noise(0.2, rng, decay: 30, gain: 0.8),
    'thaw_chime': _bell(880, 0.6),
    'win_fanfare': _arpeggio([523, 659, 784, 1047], 0.45, 2.0),
    'star_chime': _bell(1046, 0.3),
    'coin': _bell(1760, 0.25),
    'button_tap': _tone(900, 0.06, decay: 40),
    'undo_whoosh': _noiseSweep(0.35, rng),
    'hint_sparkle': _sweep(1500, 3000, 0.4, decay: 4),
    'modal_open': _sweep(600, 900, 0.15, decay: 8),
    'modal_close': _sweep(900, 600, 0.12, decay: 8),
  };

  final music = <String, Float64List>{
    'music_menu': _loop(bpm: 90, bars: 8, notes: _menuNotes, rng: rng),
    'music_gameplay': _loop(bpm: 100, bars: 8, notes: _gameNotes, rng: rng),
    'music_win_stinger': _arpeggio([523, 659, 784, 1047, 784, 1047], 0.5, 3.0),
  };

  final all = {...sfx, ...music};
  for (final e in all.entries) {
    final wav = File('${wavDir.path}/${e.key}.wav');
    await wav.writeAsBytes(_wav(e.value));
    final m4a = '${outDir.path}/${e.key}.m4a';
    final ffmpeg = Platform.environment['FFMPEG'] ?? 'ffmpeg';
    final res = await Process.run(ffmpeg, [
      '-y', '-loglevel', 'error',
      '-i', wav.path,
      '-c:a', 'aac', '-b:a', e.key.startsWith('music') ? '96k' : '64k',
      m4a,
    ]);
    if (res.exitCode != 0) {
      stderr.writeln('ffmpeg failed for ${e.key}: ${res.stderr}');
      exitCode = 1;
      return;
    }
    final size = File(m4a).lengthSync();
    stdout.writeln('${e.key}.m4a  ${(size / 1024).toStringAsFixed(1)} KB');
  }
}

// ---------- signal helpers ----------

double _square(double phase) => math.sin(phase) >= 0 ? 0.5 : -0.5;

Float64List _tone(double freq, double dur,
    {double decay = 10, double Function(double)? wave}) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  final w = wave ?? (p) => math.sin(p);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final env = math.exp(-decay * t) * _attack(t);
    out[i] = w(twoPi * freq * t) * env * 0.5;
  }
  return out;
}

/// Short attack so clicks do not start abruptly.
double _attack(double t) => math.min(1.0, t / 0.003);

Float64List _sweep(double f0, double f1, double dur, {double decay = 6}) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final f = f0 + (f1 - f0) * (t / dur);
    phase += twoPi * f / sr;
    out[i] = math.sin(phase) * math.exp(-decay * t) * 0.5;
  }
  return out;
}

Float64List _bell(double freq, double dur) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final env = math.exp(-6 * t);
    out[i] = (math.sin(twoPi * freq * t) +
            0.4 * math.sin(twoPi * freq * 2.76 * t) * math.exp(-3 * t)) *
        env *
        0.35;
  }
  return out;
}

Float64List _noise(double dur, math.Random rng,
    {double decay = 10, double gain = 0.5}) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    out[i] = (rng.nextDouble() * 2 - 1) * math.exp(-decay * t) * gain;
  }
  return out;
}

/// Bubbly gurgle for the pour: noise with a rising amplitude wobble.
Float64List _gurgle(double dur, math.Random rng) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  var phase = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final f = 280 + 120 * math.sin(twoPi * 6 * t);
    phase += twoPi * f / sr;
    final am = 0.5 + 0.5 * math.sin(twoPi * 14 * t);
    out[i] = (math.sin(phase) * 0.6 + (rng.nextDouble() * 2 - 1) * 0.1) *
        am *
        0.4;
  }
  return out;
}

Float64List _noiseSweep(double dur, math.Random rng) {
  final n = (dur * sr).round();
  final out = Float64List(n);
  var lp = 0.0;
  for (var i = 0; i < n; i++) {
    final t = i / sr;
    final alpha = 0.02 + 0.3 * (t / dur);
    lp += alpha * ((rng.nextDouble() * 2 - 1) - lp);
    out[i] = lp * math.sin(math.pi * t / dur) * 2.0;
  }
  return out;
}

/// Notes played one after another, each a bell of length [step].
Float64List _arpeggio(List<double> freqs, double step, double total) {
  final n = (total * sr).round();
  final out = Float64List(n);
  for (var k = 0; k < freqs.length; k++) {
    final start = (k * step * sr).round();
    final b = _bell(freqs[k], step * 1.6);
    for (var i = 0; i < b.length && start + i < n; i++) {
      out[start + i] += b[i];
    }
  }
  return out;
}

// ---------- music ----------

class _Note {
  const _Note(this.beat, this.freq, this.beats);
  final double beat; // start position in beats within the loop
  final double freq;
  final double beats; // duration in beats
}

/// Soft marimba-like pluck: sine with a fast decay and a quiet overtone.
void _addPluck(Float64List out, int start, double freq, double seconds) {
  final n = (seconds * sr).round();
  for (var i = 0; i < n && start + i < out.length; i++) {
    final t = i / sr;
    final env = math.exp(-7 * t) * _attack(t);
    out[start + i] += (math.sin(twoPi * freq * t) +
            0.2 * math.sin(twoPi * freq * 4 * t) * math.exp(-12 * t)) *
        env *
        0.18;
  }
}

Float64List _loop({
  required double bpm,
  required int bars,
  required List<_Note> Function(int bar) notes,
  required math.Random rng,
}) {
  final beat = 60 / bpm;
  final len = (bars * 4 * beat * sr).round();
  final out = Float64List(len);
  for (var bar = 0; bar < bars; bar++) {
    for (final note in notes(bar)) {
      final start = ((bar * 4 + note.beat) * beat * sr).round();
      _addPluck(out, start, note.freq, note.beats * beat * 1.2);
    }
  }
  // Gentle soft pad under the melody so the loop feels full.
  for (var i = 0; i < len; i++) {
    final t = i / sr;
    out[i] += 0.03 * math.sin(twoPi * 110 * t) * (0.6 + 0.4 * math.sin(twoPi * t / (bars * 4 * beat)));
  }
  // Round the loop edges to avoid clicks.
  const fade = 200;
  for (var i = 0; i < fade; i++) {
    final g = i / fade;
    out[i] *= g;
    out[len - 1 - i] *= g;
  }
  return out;
}

// C major pentatonic patterns, slow and calm for the menu.
List<_Note> _menuNotes(int bar) {
  const roots = [261.63, 220.0, 174.61, 196.0]; // C, A, F, G
  final r = roots[bar % roots.length];
  return [
    _Note(0, r * 2, 2),
    _Note(2, r * 2.5, 1),
    _Note(3, r * 3, 1),
  ];
}

// Lighter, quicker gameplay figure: 8th-note-like plucks.
List<_Note> _gameNotes(int bar) {
  const roots = [261.63, 329.63, 349.23, 392.0];
  final r = roots[bar % roots.length];
  final out = <_Note>[];
  for (var k = 0; k < 8; k++) {
    final steps = [1.0, 1.25, 1.5, 2.0, 2.5, 3.0, 2.0, 1.5];
    out.add(_Note(k * 0.5, r * steps[k], 0.5));
  }
  return out;
}

// ---------- WAV writer ----------

Uint8List _wav(Float64List samples) {
  final dataLen = samples.length * 2;
  final bytes = ByteData(44 + dataLen);
  void str(int off, String s) {
    for (var i = 0; i < 4; i++) {
      bytes.setUint8(off + i, s.codeUnitAt(i));
    }
  }

  str(0, 'RIFF');
  bytes.setUint32(4, 36 + dataLen, Endian.little);
  str(8, 'WAVE');
  str(12, 'fmt ');
  bytes.setUint32(16, 16, Endian.little);
  bytes.setUint16(20, 1, Endian.little); // PCM
  bytes.setUint16(22, 1, Endian.little); // mono
  bytes.setUint32(24, sr, Endian.little);
  bytes.setUint32(28, sr * 2, Endian.little);
  bytes.setUint16(32, 2, Endian.little);
  bytes.setUint16(34, 16, Endian.little);
  str(36, 'data');
  bytes.setUint32(40, dataLen, Endian.little);
  for (var i = 0; i < samples.length; i++) {
    final v = (samples[i].clamp(-1.0, 1.0) * 32767).round();
    bytes.setInt16(44 + i * 2, v, Endian.little);
  }
  return bytes.buffer.asUint8List();
}
