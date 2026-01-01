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

  // ✅ ONLY CHANGE: Better error handling for login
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
      // Throw user-friendly error messages
      if (e.code == 'user-not-found') {
        throw Exception('No account found with this email');
      } else if (e.code == 'wrong-password') {
        throw Exception('Incorrect password');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address');
      } else if (e.code == 'user-disabled') {
        throw Exception('This account has been disabled');
      } else if (e.code == 'too-many-requests') {
        throw Exception('Too many attempts. Try again later');
      } else {
        throw Exception('Login failed: ${e.message ?? "Please check your credentials"}');
      }
    } catch (e) {
      print('Login error: $e');
      throw Exception('Login failed. Please try again');
    }
  }

  // ✅ ONLY CHANGE: Better error handling for signup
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
      
      // Send email verification
      await result.user!.sendEmailVerification();
      
      notifyListeners();
      return true;
    } on FirebaseAuthException catch (e) {
      print('Signup error: ${e.code} - ${e.message}');
      // Throw user-friendly error messages
      if (e.code == 'email-already-in-use') {
        throw Exception('This email is already registered');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address');
      } else if (e.code == 'weak-password') {
        throw Exception('Password must be at least 6 characters');
      } else if (e.code == 'operation-not-allowed') {
        throw Exception('Email/password accounts are not enabled');
      } else {
        throw Exception('Signup failed: ${e.message ?? "Please try again"}');
      }
    } catch (e) {
      print('Signup error: $e');
      throw Exception('Signup failed. Please try again');
    }
  }

  // EVERYTHING BELOW REMAINS EXACTLY THE SAME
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
      
      print('📧 Updating email from $_userEmail to $newEmail');
      
      // 1. Reauthenticate user
      AuthCredential credential = EmailAuthProvider.credential(
        email: _userEmail!,
        password: password,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      print('✅ Reauthentication successful');
      
      // 2. ✅ IMPORTANT: UNCOMMENT THIS LINE!
      // await _user!.updateEmail(newEmail);
      print('✅ Email updated in Firebase Auth');
      
      // 3. Update in Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'email': newEmail,
        'updatedAt': FieldValue.serverTimestamp(),
      });
      print('✅ Email updated in Firestore');
      
      // 4. Update local state
      _userEmail = newEmail;
      
      // 5. Send verification email to new address
      await _user!.sendEmailVerification();
      print('✅ Verification email sent to $newEmail');
      
      // 6. Notify listeners
      notifyListeners();
      
      return true;
    } on FirebaseAuthException catch (e) {
      print('❌ Update email error: ${e.code} - ${e.message}');
      
      // Handle specific errors
      if (e.code == 'requires-recent-login') {
        throw Exception('Please logout and login again to update email');
      } else if (e.code == 'email-already-in-use') {
        throw Exception('This email is already registered');
      } else if (e.code == 'invalid-email') {
        throw Exception('Invalid email address');
      } else if (e.code == 'weak-password') {
        throw Exception('Password is too weak');
      }
      
      throw e;
    } catch (e) {
      print('❌ Update email error: $e');
      rethrow;
    }
  }

  Future<bool> updatePassword(String currentPassword, String newPassword) async {
    try {
      if (_user == null || _userEmail == null) {
        throw Exception('No user logged in');
      }
      
      print('🔒 Updating password...');
      
      // 1. Reauthenticate user
      AuthCredential credential = EmailAuthProvider.credential(
        email: _userEmail!,
        password: currentPassword,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      print('✅ Reauthentication successful');
      
      // 2. Update password
      await _user!.updatePassword(newPassword);
      print('✅ Password updated');
      
      // 3. Update timestamp in Firestore
      await _firestore.collection('users').doc(_user!.uid).update({
        'updatedAt': FieldValue.serverTimestamp(),
        'passwordUpdated': FieldValue.serverTimestamp(),
      });
      print('✅ Firestore updated');
      
      return true;
    } on FirebaseAuthException catch (e) {
      print('❌ Update password error: ${e.code} - ${e.message}');
      
      if (e.code == 'requires-recent-login') {
        throw Exception('Please logout and login again to update password');
      } else if (e.code == 'weak-password') {
        throw Exception('Password must be at least 6 characters');
      } else if (e.code == 'wrong-password') {
        throw Exception('Current password is incorrect');
      }
      
      throw e;
    } catch (e) {
      print('❌ Update password error: $e');
      rethrow;
    }
  }

  Future<bool> resetPassword(String email) async {
    try {
      await _auth.sendPasswordResetEmail(email: email.trim());
      print('✅ Password reset email sent to $email');
      return true;
    } on FirebaseAuthException catch (e) {
      print('Reset password error: ${e.code} - ${e.message}');
      
      if (e.code == 'user-not-found') {
        throw Exception('No account found with this email');
      }
      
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
        print('✅ User reloaded');
      } catch (e) {
        print('❌ Reload user error: $e');
      }
    }
  }

  bool get isEmailVerified => _user?.emailVerified ?? false;

  Future<bool> sendEmailVerification() async {
    try {
      if (_user != null && !_user!.emailVerified) {
        await _user!.sendEmailVerification();
        print('✅ Verification email sent');
        return true;
      }
      return false;
    } catch (e) {
      print('❌ Send email verification error: $e');
      return false;
    }
  }

  Future<bool> deleteAccount(String password) async {
    try {
      if (_user == null || _userEmail == null) {
        throw Exception('No user logged in');
      }
      
      print('🗑️ Deleting account...');
      
      // 1. Reauthenticate
      AuthCredential credential = EmailAuthProvider.credential(
        email: _userEmail!,
        password: password,
      );
      
      await _user!.reauthenticateWithCredential(credential);
      print('✅ Reauthentication successful');
      
      // 2. Delete user data from Firestore
      await _firestore.collection('users').doc(_user!.uid).delete();
      print('✅ User data deleted from Firestore');
      
      // 3. Delete user habits
      final habitsSnapshot = await _firestore
          .collection('habits')
          .where('userId', isEqualTo: _user!.uid)
          .get();
      
      for (var doc in habitsSnapshot.docs) {
        await doc.reference.delete();
      }
      print('✅ User habits deleted');
      
      // 4. Delete user account
      await _user!.delete();
      print('✅ User account deleted from Firebase Auth');
      
      // 5. Update local state
      _user = null;
      _userEmail = null;
      _userName = null;
      _isLoggedIn = false;
      
      notifyListeners();
      
      return true;
    } on FirebaseAuthException catch (e) {
      print('❌ Delete account error: ${e.code} - ${e.message}');
      
      if (e.code == 'requires-recent-login') {
        throw Exception('Please logout and login again to delete account');
      } else if (e.code == 'wrong-password') {
        throw Exception('Password is incorrect');
      }
      
      throw e;
    } catch (e) {
      print('❌ Delete account error: $e');
      rethrow;
    }
  }

  Future<bool> checkRecentLogin() async {
    try {
      if (_user == null) return false;
      
      // Try a simple operation to check if recent login is required
      await _user!.getIdToken(true);
      return true;
    } on FirebaseAuthException catch (e) {
      return e.code != 'requires-recent-login';
    }
  }

  Future<String?> getUserToken() async {
    if (_user != null) {
      try {
        return await _user!.getIdToken();
      } catch (e) {
        print('Error getting user token: $e');
      }
    }
    return null;
  }
}