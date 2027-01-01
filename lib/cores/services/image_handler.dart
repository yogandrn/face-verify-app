import 'dart:math';
import 'dart:developer' as dev;
import 'dart:typed_data';
import 'package:image/image.dart' as img;

/// NV21 rapat (tanpa padding). rotation = derajat agar gambar tegak.
class FrameData {
  const FrameData(this.nv21, this.width, this.height, this.rotation);
  final Uint8List nv21;
  final int width, height, rotation;
}

typedef _Transform = ({
  double a,
  double b,
  double d,
  double tx,
  double ty,
  double u0,
  double v0,
});

abstract final class ImageHandler {
  /// align: p1/p2 = mata. Mode box: p1 = kiri atas, p2 = kanan bawah.
  static _Transform _transform(Point<int> p1, Point<int> p2) {
    final tx = (p1.x + p2.x) / 2, ty = (p1.y + p2.y) / 2;
    var w = p2.x - p1.x, h = p2.y - p1.y;
    w = h = max(w, h);
    return (a: w / 112, b: 0, d: h / 112, tx: tx, ty: ty, u0: 55.5, v0: 55.5);
  }

  static img.Image frameToImage(FrameData f) {
    final now = DateTime.now();
    final out = img.Image(width: f.width, height: f.height);
    for (var x = 0; x < f.width; x++) {
      for (var y = 0; y < f.height; y++) {
        final i = f.width * f.height + (y ~/ 2) * f.width + (x ~/ 2) * 2;
        final l = f.nv21[y * f.width + x];
        final v = f.nv21[i] - 128, u = f.nv21[i + 1] - 128;
        out.setPixel(
          x,
          y,
          img.ColorRgb8(
            (l + 1.402 * v).round().clamp(0, 255),
            (l - 0.344 * u - 0.714 * v).round().clamp(0, 255),
            (l + 1.772 * u).round().clamp(0, 255),
          ),
        );
      }
    }
    final result = f.rotation == 0
        ? out
        : img.copyRotate(out, angle: f.rotation);
    dev.log(
      "[ImageHandler] frameToImage takes ${DateTime.now().difference(now).inMilliseconds} ms",
    );
    return result;
  }

  /// p1 = sudut kiri atas, p2 = sudut kanan bawah kotak wajah.
  static img.Image alignFace(img.Image src, Point<int> p1, Point<int> p2) {
    final t = _transform(p1, p2);
    final out = img.Image(width: 112, height: 112);
    for (var y = 0; y < 112; y++) {
      for (var x = 0; x < 112; x++) {
        final u = x - t.u0, v = y - t.v0;
        final sx = t.tx + t.a * u - t.b * v;
        final sy = t.ty + t.b * u + t.d * v;
        // di luar gambar dibiarkan hitam
        if (sx < 0 || sy < 0 || sx > src.width - 1 || sy > src.height - 1) {
          continue;
        }
        out.setPixel(
          x,
          y,
          src.getPixelInterpolate(
            sx,
            sy,
            interpolation: img.Interpolation.linear,
          ),
        );
      }
    }
    return out;
  }

  static Float32List toModelInput(img.Image face) {
    assert(face.width == 112 && face.height == 112);
    final input = Float32List(112 * 112 * 3);
    var i = 0;
    for (final p in face) {
      input[i++] = (p.r - 127.5) / 128;
      input[i++] = (p.g - 127.5) / 128;
      input[i++] = (p.b - 127.5) / 128;
    }
    return input;
  }

  static Uint8List encodeJpeg(img.Image image) =>
      img.encodeJpg(image, quality: 80);

  static Uint8List embeddingToBytes(Float32List e) => Uint8List.fromList(
    e.buffer.asUint8List(e.offsetInBytes, e.lengthInBytes),
  );

  /// Disalin dulu agar alignment 4 byte terjamin.
  static Float32List bytesToEmbedding(Uint8List bytes) =>
      Uint8List.fromList(bytes).buffer.asFloat32List();

  static Float32List listToEmbedding(List<dynamic> values) =>
      Float32List.fromList([for (final v in values) (v as num).toDouble()]);
}
