import 'dart:typed_data';

import 'package:flutter_image_compress/flutter_image_compress.dart';
import 'package:image_picker/image_picker.dart';

class ImageCompressor {
  ImageCompressor._();

  static const maxBytes = 500 * 1024;
  static final _picker = ImagePicker();

  static Future<Uint8List?> pickPhoto() async {
    final file = await _picker.pickImage(source: ImageSource.gallery);
    if (file == null) return null;
    var quality = 85;
    var result = await file.readAsBytes();
    while (result.length >= maxBytes && quality >= 35) {
      result = await FlutterImageCompress.compressWithList(
        result,
        minWidth: 1600,
        minHeight: 1600,
        quality: quality,
        format: CompressFormat.jpeg,
      );
      quality -= 10;
    }
    if (result.length >= maxBytes) {
      throw StateError(
        'Ukuran foto masih lebih dari 500 KB. Pilih foto yang lebih kecil.',
      );
    }
    return result;
  }
}
