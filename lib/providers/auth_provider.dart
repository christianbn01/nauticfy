import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:ocean_rent/models/user_model.dart';
import 'package:ocean_rent/services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  final FirebaseAuth _auth = FirebaseAuth.instance;
  UserModel? _userModel;
  bool _isLoading = false;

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
  }

  Future<void> _fetchUserProfile(String uid) async {
    try {
      DocumentSnapshot doc = await FirebaseFirestore.instance.collection('admins').doc(uid).get();

      if (!doc.exists) {
        doc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
      }

      if (doc.exists && doc.data() != null) {
        final data = Map<String, dynamic>.from(doc.data() as Map);

        data['uid'] = doc.id;
        data['firstName'] = data['firstname'] ?? data['firstName'] ?? '';
        data['lastName'] = data['lastname'] ?? data['lastName'] ?? '';
        data['role'] = data['role'] ?? 'customer';

        if (data['created_at'] == null) {
          data['created_at'] = Timestamp.now();
        }

        _userModel = UserModel.fromMap(data, doc.id);
        debugPrint("✅ Perfil cargado desde ${doc.reference.parent.id}: ${_userModel?.email} | Rol: ${_userModel?.role}");
      } else {
        debugPrint("⚠️ Usuario $uid no encontrado en admins ni users");
        _userModel = null;
      }

      notifyListeners();
    } catch (e) {
      debugPrint("❌ Error al recuperar perfil: $e");
      _userModel = null;
      notifyListeners();
    }
  }

  Future<void> signUp({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    required String phoneNumber,
    String? assetImagePath,
    String? assetLicensePath,
  }) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signUpWithEmail(email, password);
      if (userCredential.user != null) {
        final uid = userCredential.user!.uid;

        final dataToSave = {
          'email': email,
          'firstname': firstName,
          'lastname': lastName,
          'phoneNumber': phoneNumber,
          'profile_image_url': assetImagePath ?? '',
          'role': 'customer',
          'nautical_license': {
            'document_url': assetLicensePath ?? '',
            'rejection_reason': '',
            'status': (assetLicensePath != null && assetLicensePath.isNotEmpty) ? 'pending' : 'none',
            'type': 'none'
          },
          'created_at': FieldValue.serverTimestamp(),
        };

        await FirebaseFirestore.instance.collection('users').doc(uid).set(dataToSave);
        await _fetchUserProfile(uid);
      }
    } catch (e) {
      debugPrint("Error en signUp: $e");
      rethrow;
    } finally {
      _setLoading(false);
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

          final newUser = {
            'email': userCredential.user!.email ?? '',
            'firstname': nameParts.isNotEmpty ? nameParts[0] : '',
            'lastname': nameParts.length > 1 ? nameParts.sublist(1).join(' ') : '',
            'profile_image_url': userCredential.user!.photoURL ?? '',
            'role': 'customer',
            'phoneNumber': '',
            'nautical_license': {
              'document_url': '',
              'status': 'none',
              'rejection_reason': '',
              'type': 'none'
            },
            'created_at': FieldValue.serverTimestamp(),
          };

          await FirebaseFirestore.instance.collection('users').doc(uid).set(newUser);
          await _fetchUserProfile(uid);
        }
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
      final collection = _userModel!.role == 'admin' ? 'admins' : 'users';

      final Map<String, dynamic> updates = {
        'firstname': firstName,
        'lastname': lastName,
        'phoneNumber': phoneNumber,
      };

      if (assetImagePath != null) updates['profile_image_url'] = assetImagePath;
      if (assetLicensePath != null) {
        updates['nautical_license.document_url'] = assetLicensePath;
        updates['nautical_license.status'] = 'pending';
      }

      await FirebaseFirestore.instance.collection(collection).doc(_userModel!.uid).update(updates);
      await _fetchUserProfile(_userModel!.uid);
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> changeUserRole(String uid, String newRole) async {
    _setLoading(true);
    try {
      final db = FirebaseFirestore.instance;

      DocumentSnapshot userDoc = await db.collection('admins').doc(uid).get();
      String currentColl = 'admins';

      if (!userDoc.exists) {
        userDoc = await db.collection('users').doc(uid).get();
        currentColl = 'users';
      }
      if (!userDoc.exists) throw Exception("Usuario no encontrado.");

      final targetColl = (newRole == 'admin') ? 'admins' : 'users';
      if (currentColl == targetColl) return;
      final userData = Map<String, dynamic>.from(userDoc.data() as Map);

      userData['role'] = newRole;
      userData.remove('uid');

      WriteBatch batch = db.batch();
      batch.set(db.collection(targetColl).doc(uid), userData);
      batch.delete(db.collection(currentColl).doc(uid));

      await batch.commit();

      if (_userModel?.uid == uid) {
        await _fetchUserProfile(uid);
      } else {
        notifyListeners();
      }
    } catch (e) {
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.loginWithEmail(email, password);
      if (userCredential.user != null) {
        await _fetchUserProfile(userCredential.user!.uid);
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