
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get the current user's document reference.
  DocumentReference<Map<String, dynamic>> get _userDocument {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return _firestore.collection('users').doc(user.uid);
  }

  // Get a collection inside the current user's document.
  CollectionReference<Map<String, dynamic>> userCollection(
    String collectionName,
  ) {
    return _userDocument.collection(collectionName);
  }
}
