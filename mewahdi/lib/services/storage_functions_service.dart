import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class StorageFunctionService {
  final FirebaseStorage _storage = FirebaseStorage.instance;

  /// Upload ID image and return download URL
  Future<String> uploadIdImage(String uid, File imageFile) async {
    final ref = _storage.ref().child('id_images').child('$uid.jpg');

    final uploadTask = await ref.putFile(
      imageFile,
      SettableMetadata(contentType: 'image/jpeg'),
    );

    return await uploadTask.ref.getDownloadURL();
  }

  /// Generic file upload
  Future<String> uploadFile({
    required String path,
    required File file,
    required String contentType,
  }) async {
    final ref = _storage.ref().child(path);

    final uploadTask = await ref.putFile(
      file,
      SettableMetadata(contentType: contentType),
    );

    return await uploadTask.ref.getDownloadURL();
  }

  /// Delete file using download URL
  Future<void> deleteFile(String downloadUrl) async {
    final ref = _storage.refFromURL(downloadUrl);
    await ref.delete();
  }
}
