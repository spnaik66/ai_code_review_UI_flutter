import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:uuid/uuid.dart';

class AuthService {
  final FirebaseAuth _firebaseAuth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final Uuid _uuid = const Uuid();

  Stream<User?> get authStateChanges => _firebaseAuth.authStateChanges();

  User? get currentUser => _firebaseAuth.currentUser;

  // Login with Email & Password
  Future<UserCredential?> signIn(String email, String password) async {
    try {
      return await _firebaseAuth.signInWithEmailAndPassword(
        email: email,
        password: password,
      );
    } catch (e) {
      print("Error signing in: $e");
      rethrow;
    }
  }

  // Register with Email, Password, Codename & GitHub Username
  Future<UserCredential?> register(
    String email,
    String password,
    String codename,
    String githubUsername,
  ) async {
    try {
      // Create user in Firebase Auth
      UserCredential cred = await _firebaseAuth.createUserWithEmailAndPassword(
        email: email,
        password: password,
      );
      
      if (cred.user != null) {
        // Generate UUID for unique identification
        final userUuid = _uuid.v4();

        // Format codename as "codename (githubUsername)"
        final formattedCodename = '$codename ($githubUsername)';

        // Update Display Name with formatted codename
        await cred.user!.updateDisplayName(formattedCodename);
        await cred.user!.reload();

        // Save user data to Firestore with UUID as document ID (unique identification)
        await _firestore.collection('users').doc(userUuid).set({
          'uuid': userUuid, // Unique identifier (used as document ID)
          'uid': cred.user!.uid, // Firebase Auth UID (for reference)
          'email': email,
          'codename': codename,
          'githubUsername': githubUsername,
          'displayName': formattedCodename, // "codename (githubUsername)"
          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        });
      }
      
      return cred;
    } catch (e) {
      print("Error registering: $e");
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _firebaseAuth.signOut();
  }
}
