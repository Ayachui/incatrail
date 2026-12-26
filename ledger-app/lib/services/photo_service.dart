import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

class CompressedPhotoResult {
  const CompressedPhotoResult({
    required this.bytes,
    required this.width,
    required this.height,
  });

  final Uint8List bytes;
  final int width;
  final int height;
}

/// Pure-Dart image compression: bakes EXIF orientation, downscales so the
/// longest side is at most [maxLongSide] pixels (never upscaling smaller images),
/// and encodes as JPEG.
CompressedPhotoResult compressPhotoBytes(
  Uint8List rawBytes, {
  int maxLongSide = 1200,
  int quality = 82,
}) {
  final decoded = img.decodeImage(rawBytes);
  if (decoded == null) {
    throw const FormatException('Не удалось прочитать изображение');
  }

  var oriented = img.bakeOrientation(decoded);
  final w = oriented.width;
  final h = oriented.height;
  final longSide = w > h ? w : h;

  if (longSide > maxLongSide) {
    if (w >= h) {
      final targetH = (h * maxLongSide / w).round().clamp(1, maxLongSide);
      oriented = img.copyResize(
        oriented,
        width: maxLongSide,
        height: targetH,
        interpolation: img.Interpolation.linear,
      );
    } else {
      final targetW = (w * maxLongSide / h).round().clamp(1, maxLongSide);
      oriented = img.copyResize(
        oriented,
        width: targetW,
        height: maxLongSide,
        interpolation: img.Interpolation.linear,
      );
    }
  }

  final jpg = Uint8List.fromList(img.encodeJpg(oriented, quality: quality));
  return CompressedPhotoResult(
    bytes: jpg,
    width: oriented.width,
    height: oriented.height,
  );
}

class PhotoService {
  PhotoService({ImagePicker? picker}) : _picker = picker ?? ImagePicker();

  final ImagePicker _picker;

  Future<String?> pickAndSavePhoto(ImageSource source) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 1200,
      maxHeight: 1200,
      imageQuality: 85,
    );
    if (picked == null) return null;

    final rawBytes = await picked.readAsBytes();
    final compressed = compressPhotoBytes(rawBytes, maxLongSide: 1200, quality: 82);

    final docsDir = await getApplicationDocumentsDirectory();
    final receiptsDir = Directory(p.join(docsDir.path, 'receipts'));
    if (!await receiptsDir.exists()) {
      await receiptsDir.create(recursive: true);
    }

    final fileName = 'receipt_${DateTime.now().microsecondsSinceEpoch}.jpg';
    final file = File(p.join(receiptsDir.path, fileName));
    await file.writeAsBytes(compressed.bytes, flush: true);
    return file.path;
  }

  Future<void> deletePhotoFile(String? path) async {
    if (path == null || path.isEmpty) return;
    try {
      final file = File(path);
      if (await file.exists()) {
        await file.delete();
      }
    } catch (_) {
      // Ignore cleanup errors for missing/inaccessible files.
    }
  }

  Future<({int width, int height, int bytes})?> inspectPhoto(String? path) async {
    if (path == null || path.isEmpty) return null;
    try {
      final file = File(path);
      if (!await file.exists()) return null;
      final data = await file.readAsBytes();
      final decoded = img.decodeImage(data);
      if (decoded == null) {
        return (width: 0, height: 0, bytes: data.length);
      }
      return (width: decoded.width, height: decoded.height, bytes: data.length);
    } catch (_) {
      return null;
    }
  }
}
