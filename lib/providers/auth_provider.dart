import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ocean_rent/models/user_model.dart';
import 'package:ocean_rent/services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  UserModel? _userModel;
  bool _isLoading = true;

  UserModel? get user => _userModel;
  bool get isLoading => _isLoading;

  AuthProvider() {
    _checkCurrentUser();
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  Future<void> _checkCurrentUser() async {
    final User? firebaseUser = _auth.currentUser;
    if (firebaseUser != null) {
      await _fetchUserProfile(firebaseUser.uid);
    }
    _setLoading(false);
  }

  Future<void> _fetchUserProfile(String uid) async {
    try {
      final doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      if (doc.exists) {
        _userModel = UserModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }
    } catch (e) {
      debugPrint("Error al recuperar perfil: $e");
    }
  }

  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signInWithGoogle();
      if (userCredential != null && userCredential.user != null) {
        final uid = userCredential.user!.uid;
        await _fetchUserProfile(uid);

        if (_userModel == null) {
          String fullName = userCredential.user!.displayName ?? "";
          List<String> nameParts = fullName.split(' ');
          _userModel = UserModel(
            uid: uid,
            email: userCredential.user!.email ?? '',
            firstName: nameParts.isNotEmpty ? nameParts[0] : '',
            lastName: nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '',
            profileImageUrl: '',
            role: 'customer',
            nauticalLicense: {
              'document_url': '',
              'rejection_reason': '',
              'status': 'none',
              'type': 'none'
            },
          );
          await FirebaseFirestore.instance.collection('users').doc(uid).set(_userModel!.toMap());
        }
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> updateUserData({
    required String firstName,
    required String lastName,
    required String phoneNumber,
    String? assetLicensePath,
    String? assetImagePath,
  }) async {
    if (_userModel == null) return;

    _setLoading(true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(_userModel!.uid).update({
        'firstName': firstName,
        'lastName': lastName,
        'phoneNumber': phoneNumber,
        'profile_image_url': assetImagePath ?? '',
        'nautical_license.document_url': assetLicensePath ?? '',
        'nautical_license.status': (assetLicensePath != null && assetLicensePath.isNotEmpty) ? 'pending' : 'none',
      });

      await _fetchUserProfile(_userModel!.uid);
      notifyListeners();
    } catch (e) {
      debugPrint("Error al actualizar perfil: $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signIn(String email, String password, {Function? onFetchData}) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.loginWithEmail(email, password);
      if (userCredential.user != null) {
        await _fetchUserProfile(userCredential.user!.uid);
        if (onFetchData != null) await onFetchData();
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signUpWithEmail(email, password);
      if (userCredential.user != null) {
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          firstName: firstName,
          lastName: lastName,
          phoneNumber: phoneNumber,
          profileImageUrl: '',
          role: 'customer',
          nauticalLicense: {
            'document_url': '',
            'rejection_reason': '',
            'status': 'none',
            'type': 'none'
          },
        );
        await FirebaseFirestore.instance.collection('users').doc(_userModel!.uid).set(_userModel!.toMap());
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signOut() async {
    await _authService.signOut();
    _userModel = null;
    notifyListeners();
  }
}