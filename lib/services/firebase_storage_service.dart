import 'dart:io';
import 'dart:typed_data';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:file_picker/file_picker.dart';

class FirebaseStorageService {
  FirebaseStorageService._();

  static final FirebaseStorageService instance = FirebaseStorageService._();
  static const int _maxImageBytes = 10 * 1024 * 1024;

  Future<String?> pickAndUploadCourseImage(String courseId) async {
    final result = await FilePicker.pickFiles(
      type: FileType.image,
    );
    if (result.isEmpty) return null;

    final file = result.first;
    final path = file.path;
    if (path == null || path.isEmpty) {
      throw StateError('The selected image could not be read.');
    }
    final bytes = await File(path).readAsBytes();
    if (bytes.isEmpty) {
      throw StateError('The selected image could not be read.');
    }
    if (bytes.length > _maxImageBytes) {
      throw ArgumentError('Choose an image smaller than 10 MB.');
    }

    final contentType = _imageContentType(file.extension);
    final reference = FirebaseStorage.instance
        .ref()
        .child('course-images')
        .child(courseId)
        .child('cover');
    await reference.putData(
      Uint8List.fromList(bytes),
      SettableMetadata(contentType: contentType),
    );
    return reference.getDownloadURL();
  }

  Future<void> deleteCourseImage(String courseId) async {
    try {
      await FirebaseStorage.instance
          .ref()
          .child('course-images')
          .child(courseId)
          .child('cover')
          .delete();
    } on FirebaseException catch (error) {
      if (error.code != 'object-not-found') rethrow;
    }
  }

  String _imageContentType(String? extension) {
    switch (extension?.toLowerCase()) {
      case 'jpg':
      case 'jpeg':
        return 'image/jpeg';
      case 'png':
        return 'image/png';
      case 'webp':
        return 'image/webp';
      case 'gif':
        return 'image/gif';
      default:
        throw ArgumentError('Choose a JPG, PNG, WebP, or GIF image.');
    }
  }
}
