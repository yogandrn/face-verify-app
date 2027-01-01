import 'dart:async';
import 'dart:math';
import 'dart:developer' as dev;
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_litert/flutter_litert.dart' show Interpreter;
import 'package:image/image.dart' as img;
import 'image_handler.dart';

typedef _Out = ({Float32List embedding, int preUs, int inferUs});

class MlService {
  static const inputSize = 112;
  static const outputSize = 192;
  static const channel = 3;
  static const modelPath = 'assets/models/mobile_facenet.tflite';
  static const threshold = 0.75;

  Interpreter? _interpreter;
  Future<void>? _starting;
  var _busy = false;

  Future<void> initialize() => _starting ??= _start().catchError((Object e) {
    dispose();
    throw e;
  });

  Future<void> _start() async {
    final data = await rootBundle.load(modelPath);
    _interpreter = Interpreter.fromBuffer(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
    );
  }

  Future<Float32List?> predictFromCameraImage(
    FrameData frame,
    Point<int> p1,
    Point<int> p2,
  ) async {
    if (_busy) return null;
    _busy = true;
    try {
      return _predict((frame, p1, p2));
    } finally {
      _busy = false;
    }
  }

  Future<Float32List> predictFromImageBytes(Uint8List bytes) async =>
      _predict(bytes);

  Float32List _predict(Object payload) {
    final interpreter = _interpreter;
    if (interpreter == null) throw StateError('MlService belum initialize');
    final total = Stopwatch()..start();
    final out = _infer(interpreter, payload);
    _report(out, total);
    return out.embedding;
  }

  static _Out _infer(Interpreter interpreter, Object payload) {
    final watch = Stopwatch()..start();
    final img.Image face;
    if (payload is Uint8List) {
      face = img.decodeImage(payload)!;
    } else {
      final (frame, p1, p2) = payload as (FrameData, Point<int>, Point<int>);
      face = ImageHandler.alignFace(ImageHandler.frameToImage(frame), p1, p2);
    }
    final input = ImageHandler.toModelInput(face);
    final preUs = watch.elapsedMicroseconds;
    final output = Float32List(outputSize);
    interpreter.run(input.buffer.asUint8List(), output.buffer);
    return (
      embedding: output,
      preUs: preUs,
      inferUs: watch.elapsedMicroseconds - preUs,
    );
  }

  static void _report(_Out out, Stopwatch total) {
    String ms(int us) => (us / 1000).toStringAsFixed(1);
    final t = total.elapsedMicroseconds;
    debugPrint(
      '[MlService][main] total=${ms(t)}ms pre=${ms(out.preUs)}ms '
      'infer=${ms(out.inferUs)}ms overhead=${ms(t - out.preUs - out.inferUs)}ms',
    );
    dev.log(
      '[MlService][main] total=${ms(t)}ms pre=${ms(out.preUs)}ms '
      'infer=${ms(out.inferUs)}ms overhead=${ms(t - out.preUs - out.inferUs)}ms',
    );
  }

  static bool isMatch(Float32List a, Float32List b) {
    if (a.length != outputSize || b.length != outputSize) return false;
    var dot = 0.0;
    for (var i = 0; i < outputSize; i++) {
      dot += a[i] * b[i];
    }
    return dot > threshold;
  }

  void dispose() {
    _interpreter?.close();
    _interpreter = null;
    _starting = null;
    _busy = false;
  }
}
