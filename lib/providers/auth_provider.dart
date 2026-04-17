import 'package:flutter/material.dart';
import 'package:ocean_rent/models/user_model.dart';
import 'package:ocean_rent/services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _userModel;
  bool _isLoading = false;

  UserModel? get user => _userModel;
  bool get isLoading => _isLoading;

  // Lógica de Login
  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userCredential = await _authService.loginWithEmail(email, password);
      if (userCredential.user != null) {
        final String role = await _authService.getUserRole(userCredential.user!.uid);
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          role: role,
        );
      }
    } catch (e) {
      debugPrint("Error en el login: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Lógica de Registro
  Future<void> signUp(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final userCredential = await _authService.signUpWithEmail(email, password);
      if (userCredential.user != null) {
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          role: 'customer',
        );
      }
    } catch (e) {
      debugPrint("Error en el registro: $e");
      rethrow;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void signOut() {
    _userModel = null;
    notifyListeners();
  }
}