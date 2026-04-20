import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_sign_in/google_sign_in.dart';

class AuthService {
  // Instancias centralizadas
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final GoogleSignIn _googleSignIn = GoogleSignIn();

  // Login con Email y Password
  Future<UserCredential> loginWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Registro con Email y Password + Guardado en Firestore
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password
    );

    await _db.collection('users').doc(userCredential.user!.uid).set({
      'email': email,
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return userCredential;
  }

  // Google Sign In (Login y Registro automático)
  Future<UserCredential?> signInWithGoogle() async {
    // 1. Flujo interactivo
    final GoogleSignInAccount? googleUser = await _googleSignIn.signIn();
    if (googleUser == null) return null;

    // 2. Autenticación
    final GoogleSignInAuthentication googleAuth = await googleUser.authentication;

    // 3. Credencial
    final AuthCredential credential = GoogleAuthProvider.credential(
      accessToken: googleAuth.accessToken,
      idToken: googleAuth.idToken,
    );

    // 4. Firebase Sign In
    UserCredential userCredential = await _auth.signInWithCredential(credential);

    // EXTRA: Si es la primera vez que entra, creamos su perfil en Firestore
    final userDoc = await _db.collection('users').doc(userCredential.user!.uid).get();
    if (!userDoc.exists) {
      await _db.collection('users').doc(userCredential.user!.uid).set({
        'email': userCredential.user!.email,
        'role': 'customer',
        'createdAt': FieldValue.serverTimestamp(),
      });
    }

    return userCredential;
  }

  // Obtener el rol del usuario
  Future<String> getUserRole(String uid) async {
    DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
    if (doc.exists && doc.data() != null) {
      return (doc.data() as Map<String, dynamic>)['role'] ?? 'customer';
    }
    return 'customer';
  }
}