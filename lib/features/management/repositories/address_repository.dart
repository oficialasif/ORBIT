import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../models/address_model.dart';

final addressRepositoryProvider = Provider((ref) => AddressRepository(FirebaseFirestore.instance));

class AddressRepository {
  final FirebaseFirestore _firestore;

  AddressRepository(this._firestore);

  Stream<List<AddressModel>> getAddresses(String userId) {
    return _firestore
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => AddressModel.fromMap(doc.data()))
            .toList());
  }

  Future<void> addAddress(String userId, AddressModel address) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .doc(address.id)
        .set(address.toMap());
  }

  Future<void> deleteAddress(String userId, String addressId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('addresses')
        .doc(addressId)
        .delete();
  }
}
