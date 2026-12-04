import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';

class AuthService with ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  Stream<User?> get userStream => _auth.authStateChanges();

  User? get currentUser => _auth.currentUser;

  Stream<DocumentSnapshot> get userDataStream {
    final user = _auth.currentUser;
    if (user != null) {
      return _db.collection('users').doc(user.uid).snapshots();
    }
    return const Stream.empty();
  }

  Future<void> updatePhoneNumber(String newPhone) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({'phone': newPhone});
    }
  }

  Future<void> updateProfilePhoto(String photoData) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({'photoBase64': photoData});
    }
  }

  Future<void> requestAppPermissions() async {
    // Solicita SMS, Galeria, Localização e Câmera
    Map<Permission, PermissionStatus> statuses = await [
      Permission.sms,
      Permission.photos,
      Permission.camera,
      Permission.locationWhenInUse,
    ].request();

    debugPrint("Status das permissões: $statuses");
  }

  Future<void> addContact(Map<String, String> contact) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({
        'contacts': FieldValue.arrayUnion([contact])
      });
    }
  }

  Future<void> removeContact(Map<String, dynamic> contact) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({
        'contacts': FieldValue.arrayRemove([contact])
      });
    }
  }

  Future<void> updateContactsList(List<dynamic> newContacts) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({
        'contacts': newContacts
      });
    }
  }

  Future<void> updatePreferredMethod(String method) async {
    final user = _auth.currentUser;
    if (user != null) {
      await _db.collection('users').doc(user.uid).update({
        'preferredMethod': method
      });
    }
  }

  Future<String?> signUp({
    required String name,
    required String email,
    required String password,
    required String phone,
  }) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      User? user = result.user;

      if (user != null) {
        await _db.collection('users').doc(user.uid).set({
          'name': name,
          'email': email,
          'phone': phone,
          'contacts': [],
          'createdAt': FieldValue.serverTimestamp(),
        });
        await requestAppPermissions();
      }
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<String?> signIn({required String email, required String password}) async {
    try {
      await _auth.signInWithEmailAndPassword(email: email, password: password);
      await requestAppPermissions();
      return null;
    } on FirebaseAuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }
}
