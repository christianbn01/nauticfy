import 'package:flutter/material.dart';
import 'package:ocean_rent/models/user_model.dart';
import 'package:ocean_rent/services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _userModel;
  bool _isLoading = false;

  UserModel? get user => _userModel;
  bool get isLoading => _isLoading;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  // Lógica de Login con Email
  Future<void> signIn(String email, String password) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.loginWithEmail(email, password);
      if (userCredential.user != null) {
        // Obtenemos el rol real de Firestore
        final String role = await _authService.getUserRole(userCredential.user!.uid);
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          role: role,
        );
        notifyListeners(); // Aseguramos que la UI sepa que ya hay usuario
      }
    } catch (e) {
      debugPrint("Error en el login: $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Lógica de Registro con Email
  Future<void> signUp(String email, String password) async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signUpWithEmail(email, password);
      if (userCredential.user != null) {
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          role: 'customer',
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error en el registro: $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  // Google Sign In (Login y Registro)
  Future<void> signInWithGoogle() async {
    _setLoading(true);
    try {
      final userCredential = await _authService.signInWithGoogle();

      if (userCredential != null && userCredential.user != null) {
        // IMPORTANTE: Obtenemos el rol desde Firestore
        final String role = await _authService.getUserRole(userCredential.user!.uid);

        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: userCredential.user!.email ?? '',
          role: role,
        );
        notifyListeners();
      }
    } catch (e) {
      debugPrint("Error en Google Sign-In: $e");
      rethrow;
    } finally {
      _setLoading(false);
    }
  }

  void signOut() {
    _userModel = null;
    notifyListeners();
  }
}