import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AuthService {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // Login con Email y Password
  Future<UserCredential> loginWithEmail(String email, String password) async {
    return await _auth.signInWithEmailAndPassword(email: email, password: password);
  }

  // Registro con Email y Password + Guardado en Firestore
  Future<UserCredential> signUpWithEmail(String email, String password) async {
    // Usamos _auth (la instancia de FirebaseAuth)
    UserCredential userCredential = await _auth.createUserWithEmailAndPassword(
        email: email,
        password: password
    );

    // Creamos el documento del usuario en Firestore
    await _db.collection('users').doc(userCredential.user!.uid).set({
      'email': email,
      'role': 'customer',
      'createdAt': FieldValue.serverTimestamp(),
    });

    return userCredential;
  }

  // Obtener el rol del usuario desde Firestore
  Future<String> getUserRole(String uid) async {
    DocumentSnapshot doc = await _db.collection('users').doc(uid).get();
    return doc.exists ? (doc.data() as Map<String, dynamic>)['role'] : 'customer';
  }
}