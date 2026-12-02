import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:carofee_management_systm/data/data_store.dart';
import '../models/models.dart';

class UserProfile {
  final String uid;
  final String name;
  final String email;
  final String role;

  UserProfile({
    required this.uid,
    required this.name,
    required this.email,
    required this.role,
  });

  Map<String, dynamic> toMap() {
    return {
      'uid': uid,
      'name': name,
      'email': email,
      'role': role,
    };
  }

  factory UserProfile.fromMap(Map<String, dynamic> map) {
    return UserProfile(
      uid: map['uid'] ?? '',
      name: map['name'] ?? '',
      email: map['email'] ?? '',
      role: map['role'] ?? '',
    );
  }
}

class AuthService extends ChangeNotifier {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  UserProfile? _currentUserProfile;
  bool _isLoading = true;

  AuthService._internal() {
    _auth.authStateChanges().listen(_onAuthStateChanged);
  }

  UserProfile? get currentUserProfile => _currentUserProfile;
  User? get currentUser => _auth.currentUser;
  bool get isLoading => _isLoading;

  Future<void> _onAuthStateChanged(User? user) async {
    _isLoading = true;
    notifyListeners();

    if (user == null) {
      _currentUserProfile = null;
      _isLoading = false;
      DataStore().clear();
      notifyListeners();
    } else {
      await fetchUserProfile(user.uid);
      // Re-initialize Firestore streams now that user is authenticated
      DataStore().reinitialize();
    }
  }

  Future<void> fetchUserProfile(String uid) async {
    try {
      final doc = await _firestore.collection('users').doc(uid).get();
      if (doc.exists && doc.data() != null) {
        _currentUserProfile = UserProfile.fromMap(doc.data()!);
      } else {
        // Fallback profile if Firestore doc doesn't exist yet
        _currentUserProfile = UserProfile(
          uid: uid,
          name: _auth.currentUser?.displayName ?? 'User',
          email: _auth.currentUser?.email ?? '',
          role: 'Staff',
        );
      }
    } catch (e) {
      debugPrint('Error fetching user profile: $e');
      _currentUserProfile = UserProfile(
        uid: uid,
        name: _auth.currentUser?.displayName ?? 'User',
        email: _auth.currentUser?.email ?? '',
        role: 'Staff',
      );
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<UserCredential> signInWithEmailAndPassword(String email, String password) async {
    try {
      _isLoading = true;
      notifyListeners();
      final credential = await _auth.signInWithEmailAndPassword(email: email, password: password);
      await fetchUserProfile(credential.user!.uid);
      return credential;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<UserCredential> signUpWithEmailAndPassword({
    required String name,
    required String email,
    required String password,
    required String role,
  }) async {
    try {
      _isLoading = true;
      notifyListeners();
      
      final credential = await _auth.createUserWithEmailAndPassword(email: email, password: password);
      final uid = credential.user!.uid;

      // Update Firebase Auth display name
      await credential.user!.updateDisplayName(name);

      final profile = UserProfile(
        uid: uid,
        name: name,
        email: email,
        role: role,
      );

      // Save to Firestore
      await _firestore.collection('users').doc(uid).set(profile.toMap());
      _currentUserProfile = profile;
      
      _isLoading = false;
      notifyListeners();
      return credential;
    } catch (e) {
      _isLoading = false;
      notifyListeners();
      rethrow;
    }
  }

  Future<void> signOut() async {
    await _auth.signOut();
  }

  /// Checks if the current user is authorized to delete a return report.
  /// Allowed ONLY if the user is an Admin OR the user who created/submitted the return report.
  bool canDeleteReturn(ReturnReport report) {
    final profile = currentUserProfile;

    // Admin role can delete any return
    if (profile != null && profile.role.toLowerCase() == 'admin') {
      return true;
    }

    // Match creator UID
    final currentUid = profile?.uid ?? currentUser?.uid;
    if (currentUid != null && report.creatorUid != null && report.creatorUid!.isNotEmpty) {
      if (report.creatorUid == currentUid) {
        return true;
      }
    }

    // Fallback for legacy data: match responsiblePerson with current user's display name
    final currentName = profile?.name;
    if (currentName != null &&
        currentName.isNotEmpty &&
        report.responsiblePerson.isNotEmpty &&
        report.responsiblePerson.trim().toLowerCase() == currentName.trim().toLowerCase()) {
      return true;
    }

    return false;
  }
}
