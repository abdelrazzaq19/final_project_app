import 'dart:io';

import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';

/// Uploads user-supplied images to Firebase Storage.
class StorageService {
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();

  /// Picks an avatar and returns its download URL, or null if the user backed
  /// out of the picker.
  ///
  /// The image is resized and re-compressed on device first: full-resolution
  /// camera shots are several megabytes, which is slow to upload and slow to
  /// render in every list that shows the avatar.
  Future<String?> pickAndUploadAvatar({
    required String uid,
    required ImageSource source,
  }) async {
    final picked = await _picker.pickImage(
      source: source,
      maxWidth: 720,
      maxHeight: 720,
      imageQuality: 80,
    );
    if (picked == null) return null;

    final ref = _storage.ref().child('avatars/$uid.jpg');
    await ref.putFile(
      File(picked.path),
      SettableMetadata(contentType: 'image/jpeg'),
    );
    return ref.getDownloadURL();
  }

  Future<void> deleteAvatar(String uid) async {
    try {
      await _storage.ref().child('avatars/$uid.jpg').delete();
    } on FirebaseException catch (e) {
      // Nothing to delete is a success as far as the caller is concerned.
      if (e.code != 'object-not-found') rethrow;
    }
  }
}
