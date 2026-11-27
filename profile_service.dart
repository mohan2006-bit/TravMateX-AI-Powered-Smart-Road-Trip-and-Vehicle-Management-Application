import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:google_sign_in/google_sign_in.dart';

class ProfileService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  User? get currentUser => _auth.currentUser;

  DocumentReference<Map<String, dynamic>> _userDocument(String uid) {
    return _firestore.collection('users').doc(uid);
  }

  Future<void> ensureUserProfileExists() async {
    final user = currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final document = _userDocument(user.uid);
    final snapshot = await document.get();

    if (!snapshot.exists) {
      await document.set({
        'uid': user.uid,
        'name': user.displayName ?? '',
        'email': user.email ?? '',
        'phone': user.phoneNumber ?? '',
        'photoUrl': user.photoURL ?? '',
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
      });
      return;
    }

    await document.set({
      'uid': user.uid,
      'email': user.email ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> getProfileStream() {
    final user = currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return _userDocument(user.uid).snapshots();
  }

  Future<DocumentSnapshot<Map<String, dynamic>>> getProfile() async {
    final user = currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    await ensureUserProfileExists();

    return _userDocument(user.uid).get();
  }

  Future<void> updateProfile({
    required String name,
    required String phone,
  }) async {
    final user = currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    final cleanName = name.trim();
    final cleanPhone = phone.trim();

    if (cleanName.isEmpty) {
      throw Exception('Name cannot be empty.');
    }

    await _userDocument(user.uid).set({
      'uid': user.uid,
      'name': cleanName,
      'email': user.email ?? '',
      'phone': cleanPhone,
      'photoUrl': user.photoURL ?? '',
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    await user.updateDisplayName(cleanName);
    await user.reload();
  }

  Future<void> signOut() async {
    try {
      await _googleSignIn.signOut();
    } catch (_) {
      // Ignore when the user did not sign in using Google.
    }

    await _auth.signOut();
  }
}