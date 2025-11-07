import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/item.dart';

class FirestoreService {
  FirestoreService._();
  static final instance = FirestoreService._();

  final _itemsCol = FirebaseFirestore.instance.collection('items');

  Future<void> addItem(Item item) async {
    await _itemsCol.add(item.toMap());
  }

  Stream<List<Item>> getItemsStream() {
    return _itemsCol
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
            .map((d) => Item.fromMap(d.id, d.data()))
            .toList());
  }

  Future<void> updateItem(Item item) async {
    if (item.id == null) return;
    await _itemsCol.doc(item.id).update(item.toMap());
  }

  Future<void> deleteItem(String itemId) async {
    await _itemsCol.doc(itemId).delete();
  }
}
