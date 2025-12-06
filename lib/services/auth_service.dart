import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:final_project_app/models/user_model.dart';
import 'package:final_project_app/utils/constants.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:zego_uikit_prebuilt_call/zego_uikit_prebuilt_call.dart';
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
      UserCredential userCredential = await _auth
          .createUserWithEmailAndPassword(email: email, password: password);
      User? user = userCredential.user;

      if (user != null) {
        await user.updateDisplayName(name);

        UserModel userModel = UserModel(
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
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occured: $e';
    }
  }

  Future<UserModel?> signIn({
    required String email,
    required String password,
  }) async {
    try {
      UserCredential userCredential = await _auth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = userCredential.user;

      if (user != null) {
        await user.updateUserOnlineStatus(user.uid, true);
        DocumentSnapshot userDoc = await _firestore
            .collection(AppConstants.usersCollection)
            .doc(user.uid)
            .get();

        if (userDoc.exists) {
          return UserModel.fromDocument(userDoc);
        }
      }
      return null;
    } on FirebaseAuthException catch (e) {
      throw _handleAuthException(e);
    } catch (e) {
      throw 'An unexpected error occured: $e';
    }
  }

  Future<void> signOut() async {
    try {
      if (currentUser != null) {
        await updateUserOnlineStatus(currentUserId!, false);
      }
      await ZegoUIKitPrebuiltCallInvitationService().uninit();
      await ZIMKit().disconnectUser();

      await _auth.signOut();
    } catch (e) {
      throw 'Error signing out: $e';
    }
  }

  Future<UserModel?> getUserData(String uid) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection(AppConstants.usersCollection)
          .doc(uid)
          .get();

      if (userDoc.exists) {
        return UserModel.fromDocument(userDoc);
      }
      return null;
    } catch (e) {
      throw 'Error getting user data: $e';
    }
  }

  Future<UserModel?> getCurrentUserData() async {
    if (currentUserId != null) {
      return await getUserData(currentUserId!);
    }
    return null;
  }

  Future<void> updateUserProfile({
    String? name,
    String? photoUrl,
    String? bio,
  }) async {
    try {
      if (currentUserId == null) throw 'No user logged in';
      Map<String, dynamic> updates = {};
      if (name != null) updates['name'] = name;
      if (photoUrl != null) updates['photoUrl'] = photoUrl;
      if (bio != null) updates['bio'] = bio;
      if (updates.isNotEmpty) {
        await _firestore
            .collection(AppConstants.usersCollection)
            .doc(currentUserId)
            .update(updates);

        if (name != null) {
          await currentUser?.updateDisplayName(name);
        }
      }
    } catch (e) {
      throw 'Error updating profile: $e';
    }
  }
}
