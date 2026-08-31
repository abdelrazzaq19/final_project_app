import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
import 'package:zego_uikit_signaling_plugin/zego_uikit_signaling_plugin.dart';
import 'package:zego_zimkit/zego_zimkit.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  User? get currentUser => _auth.currentUser;

  String? get currentUserId => _auth.currentUser?.uid;

  Stream<User?> get authStateChanges => _auth.authStateChanges();

  Future<UserModel?> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    try {
      final userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user == null) return null;

      await user.updateDisplayName(name);

      final userModel = UserModel(
        uid: user.uid,
        email: email,
        name: name,
        photoUrl: getUserAvatar(name),
        createdAt: DateTime.now(),
        isOnline: true,
      );
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(userModel.toMap());

      return userModel;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      final userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      final user = userCredential.user;
      if (user == null) return null;

      await updateUserOnlineStatus(user.uid, true);

      final userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .get();

      if (userDoc.exists) return UserModel.fromDocument(userDoc);

      // The auth account exists but its profile document does not (for example
      // it was removed manually). Recreate it so the rest of the app has data
      // to work with instead of bouncing the user back to login.
      final restored = UserModel(
        uid: user.uid,
        email: user.email ?? email,
        name: user.displayName ?? email.split('@').first,
        photoUrl: getUserAvatar(user.displayName ?? email),
        createdAt: DateTime.now(),
        isOnline: true,
      );
      await _firestore
          .collection(AppConstants.usersCollection)
          .doc(user.uid)
          .set(restored.toMap());
      return restored;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occurred: $e';
    }
  }

  /// Connects the chat/calling SDK for [user].
  ///
  /// Safe to call when Zego is not configured yet: it simply does nothing so
  /// the rest of the app keeps working.
  Future<void> connectRealtime(UserModel user) async {
    if (!AppConstants.isZegoConfigured) return;
    await ZIMKit().connectUser(id: user.uid, name: user.name);
    await ZegoUIKitPrebuiltCallInvitationService().init(
      appID: AppConstants.zegoAppID,
      appSign: AppConstants.zegoAppSign,
      userID: user.uid,
      userName: user.name,
      plugins: [ZegoUIKitSignalingPlugin()],
    );
  }

  Future<void> signOut() async {
    // Presence and the realtime SDK are best-effort: a failure there must not
    // stop the user from actually signing out.
    try {
      if (currentUserId != null) {
        await updateUserOnlineStatus(currentUserId!, false);
      }
    } catch (e) {
      debugPrint('Failed to clear presence on sign out: $e');
    }

    if (AppConstants.isZegoConfigured) {
      try {
        await ZegoUIKitPrebuiltCallInvitationService().uninit();
        await ZIMKit().disconnectUser();
      } catch (e) {
        debugPrint('Failed to disconnect realtime SDK: $e');
      }
    }

    await _auth.signOut();
  }

  Future<UserModel?> getUserData(String uid) async {
    final userDoc = await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .get();
    return userDoc.exists ? UserModel.fromDocument(userDoc) : null;
  }

  Future<UserModel?> getCurrentUserData() async {
    final uid = currentUserId;
    return uid == null ? null : getUserData(uid);
  }

  /// Live view of the signed-in user's own profile, so edits made on one screen
  /// show up everywhere without a manual refresh.
  Stream<UserModel?> currentUserStream() {
    final uid = currentUserId;
    if (uid == null) return Stream.value(null);
    return _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .snapshots()
        .map((doc) => doc.exists ? UserModel.fromDocument(doc) : null);
  }

  Future<void> updateUserProfile({
    String? name,
    String? photoUrl,
    String? bio,
  }) async {
    final uid = currentUserId;
    if (uid == null) throw 'No user logged in';

    final updates = <String, dynamic>{};
    if (name != null) updates['name'] = name;
    if (photoUrl != null) updates['photoUrl'] = photoUrl;
    if (bio != null) updates['bio'] = bio;
    if (updates.isEmpty) return;

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .update(updates);

    if (name != null) await currentUser?.updateDisplayName(name);
  }

  Future<void> updateUserOnlineStatus(String uid, bool isOnline) async {
    try {
      await _firestore.collection(AppConstants.usersCollection).doc(uid).update(
        {
          'isOnline': isOnline,
          'lastSeen': DateTime.now().millisecondsSinceEpoch,
        },
      );
    } catch (e) {
      // Presence is not critical; never let it break a sign in or sign out.
      debugPrint('Error updating online status: $e');
    }
  }

  /// All users except the signed-in one.
  ///
  /// The exclusion is done client-side: an `isNotEqualTo` filter in Firestore
  /// silently drops documents that are missing the field and needs its own
  /// index, which made the list come back empty.
  Stream<List<UserModel>> getAllUsers() {
    return _firestore
        .collection(AppConstants.usersCollection)
        .orderBy('name')
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
              .map(UserModel.fromDocument)
              .where((user) => user.uid != currentUserId)
              .toList(),
        );
  }

  /// Server-side prefix search on the user's name.
  ///
  /// The upper bound used to repeat `isGreaterThanOrEqualTo`, which made the
  /// range unbounded and returned every user after the query alphabetically.
  Future<List<UserModel>> searchUsers(String query) async {
    final term = query.trim();
    if (term.isEmpty) return [];

    final snapshot = await _firestore
        .collection(AppConstants.usersCollection)
        .where('name', isGreaterThanOrEqualTo: term)
        .where('name', isLessThanOrEqualTo: '$term')
        .get();

    return snapshot.docs
        .map(UserModel.fromDocument)
        .where((user) => user.uid != currentUserId)
        .toList();
  }

  Future<void> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'Error sending reset email: $e';
    }
  }

  /// Deletes the auth account first, then the profile document.
  ///
  /// The old order deleted the profile up front, so when Firebase rejected the
  /// account deletion (it requires a recent login) the user was left signed in
  /// with no profile data.
  Future<void> deleteAccount() async {
    final uid = currentUserId;
    if (uid == null) throw 'No user logged in';

    try {
      await currentUser!.delete();
    } on FirebaseAuthException catch (e) {
      if (e.code == 'requires-recent-login') {
        throw 'For security, please sign in again before deleting your account.';
      }
      throw _handleAuthException(e);
    }

    await _firestore
        .collection(AppConstants.usersCollection)
        .doc(uid)
        .delete();
  }

  String _handleAuthException(FirebaseAuthException e) {
    switch (e.code) {
      case 'weak-password':
        return 'The password provided is too weak.';
      case 'email-already-in-use':
        return 'An account already exists for this email.';
      case 'invalid-email':
        return 'The email address is not valid.';
      case 'user-disabled':
        return 'This user account has been disabled.';
      case 'user-not-found':
      case 'wrong-password':
      case 'invalid-credential':
        return 'Incorrect email or password.';
      case 'too-many-requests':
        return 'Too many attempts. Please try again later.';
      case 'operation-not-allowed':
        return 'This operation is not allowed.';
      case 'network-request-failed':
        return AppConstants.networkError;
      default:
        return 'Authentication error: ${e.message}';
    }
  }
}
