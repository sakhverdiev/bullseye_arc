import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

/// Pure-Dart procedural PNG icon & splash emblem generator for Bullseye Arc.
/// Generates 100% opaque RGB icons for App Store / Play Store compliance and
/// transparent RGBA foreground/splash emblems with zero external dependencies.
void main() {
  stdout.writeln('Rendering 1024x1024 master Bullseye Arc icon...');
  final fullMaster = _renderIcon(1024, includeBackground: true, scale: 1.0);
  final adaptiveMaster = _renderIcon(
    1024,
    includeBackground: false,
    scale: 0.68,
  );
  final splashMaster = _renderIcon(
    1024,
    includeBackground: false,
    scale: 0.88,
  );

  // 1. Master store icon (opaque RGB, no alpha channel)
  _savePng('assets/icon/app_icon_1024.png', fullMaster, 1024, opaqueRgb: true);

  // 2. Android launcher icons & splash emblem
  const androidMips = {
    'android/app/src/main/res/mipmap-mdpi/ic_launcher.png': 48,
    'android/app/src/main/res/mipmap-hdpi/ic_launcher.png': 72,
    'android/app/src/main/res/mipmap-xhdpi/ic_launcher.png': 96,
    'android/app/src/main/res/mipmap-xxhdpi/ic_launcher.png': 144,
    'android/app/src/main/res/mipmap-xxxhdpi/ic_launcher.png': 192,
  };
  for (final e in androidMips.entries) {
    final resized = _downsample(fullMaster, 1024, e.value);
    _savePng(e.key, resized, e.value, opaqueRgb: true);
  }
  _savePng(
    'android/app/src/main/res/drawable/ic_launcher_foreground.png',
    _downsample(adaptiveMaster, 1024, 432),
    432,
    opaqueRgb: false,
  );
  _savePng(
    'android/app/src/main/res/drawable/splash_logo.png',
    _downsample(splashMaster, 1024, 288),
    288,
    opaqueRgb: false,
  );

  // 3. iOS AppIcon.appiconset (all 15 sizes from Contents.json, strictly opaque RGB)
  const iosIcons = {
    'Icon-App-20x20@1x.png': 20,
    'Icon-App-20x20@2x.png': 40,
    'Icon-App-20x20@3x.png': 60,
    'Icon-App-29x29@1x.png': 29,
    'Icon-App-29x29@2x.png': 58,
    'Icon-App-29x29@3x.png': 87,
    'Icon-App-40x40@1x.png': 40,
    'Icon-App-40x40@2x.png': 80,
    'Icon-App-40x40@3x.png': 120,
    'Icon-App-60x60@2x.png': 120,
    'Icon-App-60x60@3x.png': 180,
    'Icon-App-76x76@1x.png': 76,
    'Icon-App-76x76@2x.png': 152,
    'Icon-App-83.5x83.5@2x.png': 167,
    'Icon-App-1024x1024@1x.png': 1024,
  };
  for (final e in iosIcons.entries) {
    final buf = e.value == 1024
        ? fullMaster
        : _downsample(fullMaster, 1024, e.value);
    _savePng(
      'ios/Runner/Assets.xcassets/AppIcon.appiconset/${e.key}',
      buf,
      e.value,
      opaqueRgb: true,
    );
  }

  // 4. iOS LaunchImage.imageset (transparent RGBA emblem on dark storyboard)
  const iosLaunch = {
    'LaunchImage.png': 168,
    'LaunchImage@2x.png': 336,
    'LaunchImage@3x.png': 504,
  };
  for (final e in iosLaunch.entries) {
    _savePng(
      'ios/Runner/Assets.xcassets/LaunchImage.imageset/${e.key}',
      _downsample(splashMaster, 1024, e.value),
      e.value,
      opaqueRgb: false,
    );
  }

  // 5. Web PWA icons & favicon
  const webIcons = {
    'web/favicon.png': 32,
    'web/icons/Icon-192.png': 192,
    'web/icons/Icon-512.png': 512,
    'web/icons/Icon-maskable-192.png': 192,
    'web/icons/Icon-maskable-512.png': 512,
  };
  for (final e in webIcons.entries) {
    _savePng(
      e.key,
      _downsample(fullMaster, 1024, e.value),
      e.value,
      opaqueRgb: true,
    );
  }

  stdout.writeln('Generated all Android, iOS, Web, and Store icons cleanly.');
}

/// Renders the Bullseye Arc icon artwork into a [size]x[size] RGBA byte buffer.
Uint8List _renderIcon(
  int size, {
  required bool includeBackground,
  required double scale,
}) {
  final buf = Uint8List(size * size * 4);
  final half = size / 2.0;

  // Center of target rings in normalized [-1, 1] coords
  const tcx = 0.08;
  const tcy = 0.02;

  // Dart segment in normalized coords: tail -> bullseye center
  const dStartX = -0.62;
  const dStartY = -0.44;
  const dEndX = tcx - 0.01;
  const dEndY = tcy - 0.01;

  // Precompute dart unit vector and normal
  final ddx = dEndX - dStartX;
  final ddy = dEndY - dStartY;
  final dLen = math.sqrt(ddx * ddx + ddy * ddy);
  final ux = ddx / dLen;
  final uy = ddy / dLen;
  final nx = -uy;
  final ny = ux;

  // Golden trajectory arc center & radius
  const arcCx = -0.18;
  const arcCy = 0.72;
  const arcR = 0.75;

  for (var py = 0; py < size; py++) {
    final nyRaw = (py + 0.5 - half) / half;
    for (var px = 0; px < size; px++) {
      final nxRaw = (px + 0.5 - half) / half;

      // Background color
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      var a = 0.0;

      if (includeBackground) {
        final distCenter = math.sqrt(nxRaw * nxRaw + nyRaw * nyRaw);
        final grad = (distCenter / 1.35).clamp(0.0, 1.0);
        r = _lerp(22.0, 9.0, grad);
        g = _lerp(36.0, 14.0, grad);
        b = _lerp(64.0, 26.0, grad);
        a = 1.0;

        // Subtle cyan neon vignette glow near center
        final glow = math.exp(-distCenter * distCenter * 2.4) * 0.16;
        r += 56.0 * glow;
        g += 189.0 * glow;
        b += 248.0 * glow;
      }

      // Scaled artwork coordinates
      final x = nxRaw / scale;
      final y = nyRaw / scale;

      // 1. Target concentric rings
      final dxT = x - tcx;
      final dyT = y - tcy;
      final distT = math.sqrt(dxT * dxT + dyT * dyT);

      // Soft bullseye crimson ambient glow behind target
      final targetGlow = math.exp(-math.pow((distT - 0.52).clamp(0.0, 2.0) * 4.5, 2)) * 0.25;
      if (targetGlow > 0.005) {
        final out = _blendOver(r, g, b, a, 244, 63, 94, targetGlow);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Dark outer bezel (r <= 0.64)
      final covBezel = _smoothStep(0.645, 0.635, distT);
      if (covBezel > 0) {
        final out = _blendOver(r, g, b, a, 15, 23, 42, covBezel);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Outer white/slate ring (r <= 0.59)
      final covOuter = _smoothStep(0.595, 0.585, distT);
      if (covOuter > 0) {
        final out = _blendOver(r, g, b, a, 226, 232, 240, covOuter);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Emerald double ring band (0.525 .. 0.575)
      final covDouble =
          _smoothStep(0.578, 0.568, distT) * _smoothStep(0.518, 0.528, distT);
      if (covDouble > 0) {
        final out = _blendOver(r, g, b, a, 16, 185, 129, covDouble * 0.92);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Inner dark slate ring (r <= 0.39)
      final covInner = _smoothStep(0.395, 0.385, distT);
      if (covInner > 0) {
        final out = _blendOver(r, g, b, a, 30, 41, 59, covInner);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Crimson treble accent ring (0.36 .. 0.395)
      final covTreble =
          _smoothStep(0.396, 0.388, distT) * _smoothStep(0.352, 0.360, distT);
      if (covTreble > 0) {
        final out = _blendOver(r, g, b, a, 244, 63, 94, covTreble);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Crimson bullseye (r <= 0.19)
      final covBull = _smoothStep(0.195, 0.185, distT);
      if (covBull > 0) {
        final out = _blendOver(r, g, b, a, 244, 63, 94, covBull);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Gold center dot (r <= 0.068)
      final covGold = _smoothStep(0.072, 0.064, distT);
      if (covGold > 0) {
        final out = _blendOver(r, g, b, a, 250, 204, 21, covGold);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // 2. Golden trajectory arc sweeping from bottom-left toward target
      final adx = x - arcCx;
      final ady = y - arcCy;
      final aDist = math.sqrt(adx * adx + ady * ady);
      final aAng = math.atan2(ady, adx); // radians
      // Upper-left quadrant of circle: angle in [-2.65, -1.25]
      if (aAng >= -2.72 && aAng <= -1.18) {
        final ringDist = (aDist - arcR).abs();
        final fadeAlong = ((aAng + 2.72) / 1.54).clamp(0.0, 1.0);
        final arcGlow = math.exp(-ringDist * ringDist * 900.0) * 0.45 * fadeAlong;
        if (arcGlow > 0.005) {
          final out = _blendOver(r, g, b, a, 250, 204, 21, arcGlow);
          r = out.$1;
          g = out.$2;
          b = out.$3;
          a = out.$4;
        }
        final arcCore = _smoothStep(0.024, 0.015, ringDist) * fadeAlong;
        if (arcCore > 0) {
          final out = _blendOver(r, g, b, a, 250, 204, 21, arcCore * 0.95);
          r = out.$1;
          g = out.$2;
          b = out.$3;
          a = out.$4;
        }
      }

      // 3. Neon Cyan Dart striking the bullseye
      final relX = x - dStartX;
      final relY = y - dStartY;
      final along = relX * ux + relY * uy; // 0 .. dLen
      final perp = relX * nx + relY * ny;
      final absPerp = perp.abs();

      // Shaft glow
      final clampedAlong = along.clamp(0.04, dLen);
      final sdX = x - (dStartX + ux * clampedAlong);
      final sdY = y - (dStartY + uy * clampedAlong);
      final segDist = math.sqrt(sdX * sdX + sdY * sdY);
      final dartGlow = math.exp(-segDist * segDist * 320.0) * 0.42;
      if (dartGlow > 0.005) {
        final out = _blendOver(r, g, b, a, 56, 189, 248, dartGlow);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Tail fins (along in [0.0, 0.24])
      if (along >= -0.02 && along <= 0.25) {
        final finMaxPerp = 0.032 + (1.0 - (along / 0.24).clamp(0.0, 1.0)) * 0.105;
        final covFin = _smoothStep(finMaxPerp + 0.008, finMaxPerp - 0.004, absPerp) *
            _smoothStep(-0.005, 0.01, along) *
            _smoothStep(0.245, 0.23, along);
        if (covFin > 0) {
          final out = _blendOver(r, g, b, a, 2, 132, 199, covFin);
          r = out.$1;
          g = out.$2;
          b = out.$3;
          a = out.$4;
        }
      }

      // Main neon cyan shaft (along in [0.04, dLen - 0.10])
      final shaftDist = _segmentDist(
        x,
        y,
        dStartX + ux * 0.04,
        dStartY + uy * 0.04,
        dEndX - ux * 0.10,
        dEndY - uy * 0.10,
      );
      final covShaft = _smoothStep(0.036, 0.028, shaftDist);
      if (covShaft > 0) {
        final out = _blendOver(r, g, b, a, 56, 189, 248, covShaft);
        r = out.$1;
        g = out.$2;
        b = out.$3;
        a = out.$4;
      }

      // Bright white spear tip (along in [dLen - 0.14, dLen])
      if (along >= dLen - 0.15 && along <= dLen + 0.01) {
        final tipFrac = ((dLen - along) / 0.14).clamp(0.0, 1.0);
        final tipHalf = tipFrac * 0.046;
        final covTip = _smoothStep(tipHalf + 0.007, tipHalf - 0.004, absPerp) *
            _smoothStep(dLen + 0.006, dLen - 0.004, along) *
            _smoothStep(dLen - 0.148, dLen - 0.136, along);
        if (covTip > 0) {
          final out = _blendOver(r, g, b, a, 248, 250, 252, covTip);
          r = out.$1;
          g = out.$2;
          b = out.$3;
          a = out.$4;
        }
      }

      final idx = (py * size + px) * 4;
      buf[idx] = r.round().clamp(0, 255);
      buf[idx + 1] = g.round().clamp(0, 255);
      buf[idx + 2] = b.round().clamp(0, 255);
      buf[idx + 3] = (a * 255.0).round().clamp(0, 255);
    }
  }
  return buf;
}

double _lerp(double a, double b, double t) => a + (b - a) * t;

double _smoothStep(double edge0, double edge1, double x) {
  final t = ((x - edge0) / (edge1 - edge0)).clamp(0.0, 1.0);
  return t * t * (3.0 - 2.0 * t);
}

double _segmentDist(
  double px,
  double py,
  double ax,
  double ay,
  double bx,
  double by,
) {
  final vx = bx - ax;
  final vy = by - ay;
  final wx = px - ax;
  final wy = py - ay;
  final lenSq = vx * vx + vy * vy;
  final t = lenSq > 1e-9 ? ((wx * vx + wy * vy) / lenSq).clamp(0.0, 1.0) : 0.0;
  final dx = px - (ax + vx * t);
  final dy = py - (ay + vy * t);
  return math.sqrt(dx * dx + dy * dy);
}

(double, double, double, double) _blendOver(
  double dr,
  double dg,
  double db,
  double da,
  double sr,
  double sg,
  double sb,
  double sa,
) {
  final outA = sa + da * (1.0 - sa);
  if (outA <= 1e-6) return (0.0, 0.0, 0.0, 0.0);
  final r = (sr * sa + dr * da * (1.0 - sa)) / outA;
  final g = (sg * sa + dg * da * (1.0 - sa)) / outA;
  final b = (sb * sa + db * da * (1.0 - sa)) / outA;
  return (r, g, b, outA);
}

/// Box-filter downsampling from [srcSize]x[srcSize] to [dstSize]x[dstSize].
Uint8List _downsample(Uint8List src, int srcSize, int dstSize) {
  final dst = Uint8List(dstSize * dstSize * 4);
  final ratio = srcSize / dstSize;
  for (var dy = 0; dy < dstSize; dy++) {
    final y0 = (dy * ratio).floor();
    final y1 = math.min(srcSize, ((dy + 1) * ratio).ceil());
    for (var dx = 0; dx < dstSize; dx++) {
      final x0 = (dx * ratio).floor();
      final x1 = math.min(srcSize, ((dx + 1) * ratio).ceil());
      var r = 0.0;
      var g = 0.0;
      var b = 0.0;
      var a = 0.0;
      var count = 0;
      for (var sy = y0; sy < y1; sy++) {
        for (var sx = x0; sx < x1; sx++) {
          final si = (sy * srcSize + sx) * 4;
          final sa = src[si + 3] / 255.0;
          r += src[si] * sa;
          g += src[si + 1] * sa;
          b += src[si + 2] * sa;
          a += sa;
          count++;
        }
      }
      final di = (dy * dstSize + dx) * 4;
      final avgA = count > 0 ? a / count : 0.0;
      if (avgA > 1e-6) {
        dst[di] = (r / a).round().clamp(0, 255);
        dst[di + 1] = (g / a).round().clamp(0, 255);
        dst[di + 2] = (b / a).round().clamp(0, 255);
        dst[di + 3] = (avgA * 255.0).round().clamp(0, 255);
      }
    }
  }
  return dst;
}

void _savePng(
  String path,
  Uint8List rgba,
  int size, {
  required bool opaqueRgb,
}) {
  final file = File(path);
  file.parent.createSync(recursive: true);

  final colorType = opaqueRgb ? 2 : 6; // 2 = RGB (no alpha), 6 = RGBA
  final bpp = opaqueRgb ? 3 : 4;
  final raw = Uint8List(size * (1 + size * bpp));
  var outIdx = 0;
  for (var y = 0; y < size; y++) {
    raw[outIdx++] = 0; // PNG filter type 0 (None)
    for (var x = 0; x < size; x++) {
      final si = (y * size + x) * 4;
      raw[outIdx++] = rgba[si];
      raw[outIdx++] = rgba[si + 1];
      raw[outIdx++] = rgba[si + 2];
      if (!opaqueRgb) {
        raw[outIdx++] = rgba[si + 3];
      }
    }
  }

  final compressed = Uint8List.fromList(zlib.encode(raw));

  final ihdr = ByteData(13)
    ..setUint32(0, size, Endian.big)
    ..setUint32(4, size, Endian.big)
    ..setUint8(8, 8) // bit depth
    ..setUint8(9, colorType)
    ..setUint8(10, 0) // compression
    ..setUint8(11, 0) // filter
    ..setUint8(12, 0); // interlace

  final out = BytesBuilder(copy: false)
    ..add(const [137, 80, 78, 71, 13, 10, 26, 10])
    ..add(_pngChunk('IHDR', ihdr.buffer.asUint8List()))
    ..add(_pngChunk('IDAT', compressed))
    ..add(_pngChunk('IEND', Uint8List(0)));

  file.writeAsBytesSync(out.toBytes());
}

Uint8List _pngChunk(String type, Uint8List data) {
  final bytes = Uint8List(12 + data.length);
  final bd = ByteData.view(bytes.buffer);
  bd.setUint32(0, data.length, Endian.big);
  for (var i = 0; i < 4; i++) {
    bytes[4 + i] = type.codeUnitAt(i);
  }
  bytes.setRange(8, 8 + data.length, data);
  final crc = _crc32(bytes, 4, 4 + data.length);
  bd.setUint32(8 + data.length, crc, Endian.big);
  return bytes;
}

final List<int> _crcTable = _buildCrcTable();

List<int> _buildCrcTable() {
  final table = List<int>.filled(256, 0);
  for (var n = 0; n < 256; n++) {
    var c = n;
    for (var k = 0; k < 8; k++) {
      c = (c & 1) != 0 ? (0xEDB88320 ^ (c >>> 1)) : (c >>> 1);
    }
    table[n] = c;
  }
  return table;
}

int _crc32(Uint8List data, int offset, int length) {
  var c = 0xFFFFFFFF;
  for (var i = 0; i < length; i++) {
    c = _crcTable[(c ^ data[offset + i]) & 0xFF] ^ (c >>> 8);
  }
  return (c ^ 0xFFFFFFFF) & 0xFFFFFFFF;
}
