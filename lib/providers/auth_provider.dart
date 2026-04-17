import 'package:flutter/material.dart';
import 'package:ocean_rent/models/user_model.dart';
import 'package:ocean_rent/services/firebase_auth_service.dart';

class AuthProvider extends ChangeNotifier {
  final AuthService _authService = AuthService();
  UserModel? _userModel;
  bool _isLoading = false;

  UserModel? get user => _userModel;
  bool get isLoading => _isLoading;

  // Lógica de Login + Carga de Rol
  Future<void> signIn(String email, String password) async {
    _isLoading = true;
    notifyListeners(); // Notifica a la UI que estamos cargando

    try {
      // 1. Auth en Firebase
      final userCredential = await _authService.loginWithEmail(email, password);

      if (userCredential.user != null) {
        // 2. Fetch de Rol en Firestore
        final String role = await _authService.getUserRole(userCredential.user!.uid);

        // 3. Setear _userModel
        _userModel = UserModel(
          uid: userCredential.user!.uid,
          email: email,
          role: role,
        );
      }
    } catch (e) {
      debugPrint("Error en el login: $e");
      rethrow; // Para manejar el error en la UI (ej. mostrar un SnackBar)
    } finally {
      _isLoading = false;
      notifyListeners(); // Notifica que terminó la carga
    }
  }

  // Método para cerrar sesión
  void signOut() {
    _userModel = null;
    notifyListeners();
  }
}