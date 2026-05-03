import 'dart:io';
import 'package:flutter_image_compress/flutter_image_compress.dart';

class ImageCompressor {
  static Future<File> compress(File file) async {
    try {
      if (!await file.exists()) return file;
      if (await file.length() < 200 * 1024) return file;

      final ext = file.path.split('.').last.toLowerCase();
      final isPng = ext == 'png';
      final targetPath = file.path.replaceAll(
        RegExp(r'\.\w+$'),
        isPng ? '_c.png' : '_c.jpg',
      );

      final result = await FlutterImageCompress.compressAndGetFile(
        file.absolute.path,
        targetPath,
        quality: isPng ? 80 : 70,
        minWidth: 1080,
        minHeight: 1080,
        keepExif: false,
        format: isPng ? CompressFormat.png : CompressFormat.jpeg,
      );

      return result != null ? File(result.path) : file;
    } catch (_) {
      return file;
    }
  }
}
