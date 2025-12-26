import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AuthService extends ChangeNotifier {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  
  User? _user;
  String? _userEmail;
  String? _userName;
  bool _isLoggedIn = false;

  User? get user => _user;
  String? get userEmail => _userEmail;
  String? get userName => _userName;
  bool get isLoggedIn => _isLoggedIn;

  AuthService() {
    _auth.authStateChanges().listen((User? user) {
      _user = user;
      _isLoggedIn = user != null;
      if (user != null) {
        _userEmail = user.email;
        _loadUserData(user.uid);
      } else {
        _userEmail = null;
        _userName = null;
      }
      notifyListeners();
    });
  }

  Future<void> _loadUserData(String userId) async {
    try {
      DocumentSnapshot userDoc = await _firestore
          .collection('users')
          .doc(userId)
          .get();
      
      if (userDoc.exists && userDoc.data() != null) {
        final data = userDoc.data() as Map<String, dynamic>;
        _userName = data['name'] as String? ?? user?.email?.split('@').first ?? 'User';
      } else {
        _userName = _user?.email?.split('@').first ?? 'User';
      }
      notifyListeners();
    } catch (e) {
      print('Error loading user data: $e');
    }
  }

  Future<bool> login(String email, String password) async {
    try {
      UserCredential result = await _auth.signInWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      _user = result.user;
      _userEmail = email;
      _isLoggedIn = true;
      
      await _loadUserData(result.user!.uid);
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      print('Login error: ${e.code} - ${e.message}');
      throw e; // Rethrow for UI to handle specific errors
    } catch (e) {
      print('Login error: $e');
      rethrow;
    }
  }

  Future<bool> signup(String name, String email, String password) async {
    try {
      UserCredential result = await _auth.createUserWithEmailAndPassword(
        email: email.trim(),
        password: password,
      );
      
      _user = result.user;
      _userEmail = email;
      _userName = name;
      _isLoggedIn = true;
      
      // Save user data to Firestore
      await _firestore.collection('users').doc(result.user!.uid).set({
        'name': name,
        'email': email,
        'createdAt': FieldValue.serverTimestamp(),
        'uid': result.user!.uid,
      });
      
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      print('Signup error: ${e.code} - ${e.message}');
      throw e;
    } catch (e) {
      print('Signup error: $e');
      rethrow;
    }
  }

  Future<void> logout() async {
    try {
      await _auth.signOut();
      _user = null;
      _userEmail = null;
      _userName = null;
      _isLoggedIn = false;
      notifyListeners();
    } catch (e) {
      print('Logout error: $e');
      rethrow;
    }
  }

  Future<bool> updateEmail(String newEmail, String password) async {
    try {
      if (_user == null || _userEmail == null) {
        throw Exception('No user logged in');
      }
      
      // Reauthenticate user
      AuthCredential credential = EmailAuthProvider.credential(
        email: _userEmail!,
        password: password,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      
      // IMPORTANT: Uncomment this line!
      // await _user!.updateEmail(newEmail);
      
      // Update in Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'email': newEmail,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      _userEmail = newEmail;
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      print('Update email error: ${e.code} - ${e.message}');
      throw e;
    } catch (e) {
      print('Update email error: $e');
      rethrow;
    }
  }

  Future<bool> updatePassword(String currentPassword, String newPassword) async {
    try {
      if (_user == null || _userEmail == null) {
        throw Exception('No user logged in');
      }
      
      // Reauthenticate user
      AuthCredential credential = EmailAuthProvider.credential(
        email: _userEmail!,
        password: currentPassword,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      
      // Update password
      await _user!.updatePassword(newPassword);
      
      // Update timestamp in Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'updatedAt': FieldValue.serverTimestamp(),
      });
      
      return true;
    } on FirebaseAuthException catch (e) {
      print('Update password error: ${e.code} - ${e.message}');
      throw e;
    } catch (e) {
      print('Update password error: $e');
      rethrow;
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      return true;
    } on FirebaseAuthException catch (e) {
      print('Reset password error: ${e.code} - ${e.message}');
      throw e;
    }
  }

  Future<void> reloadUser() async {
    if (_user != null) {
      try {
        await _user!.reload();
        _user = _auth.currentUser;
        _userEmail = _user?.email;
        notifyListeners();
      } catch (e) {
        print('Reload user error: $e');
      }
    }
  }

  bool get isEmailVerified => _user?.emailVerified ?? false;

  Future<bool> sendEmailVerification() async {
    try {
      if (_user != null && !_user!.emailVerified) {
        await _user!.sendEmailVerification();
        return true;
      }
      return false;
    } catch (e) {
      print('Send email verification error: $e');
      return false;
    }
  }
}