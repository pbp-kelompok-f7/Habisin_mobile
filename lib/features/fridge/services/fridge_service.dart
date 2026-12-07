import 'package:flutter/foundation.dart';
import 'package:habisin_mobile/features/fridge/models/fridge_item.dart';

class FridgeService extends ChangeNotifier {
  FridgeService._();
  static final FridgeService instance = FridgeService._();

  final List<FridgeItem> _items = [];

  List<FridgeItem> itemsIn(
    FridgeSpace space, {
    String query = '',
    bool ascending = true,
  }) {
    final q = query.trim().toLowerCase();
    final list = _items
        .where((i) => i.space == space && i.name.toLowerCase().contains(q))
        .toList()
      ..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return ascending ? list : list.reversed.toList();
  }

  int countIn(FridgeSpace space) =>
      _items.where((i) => i.space == space).length;

  Future<void> add(FridgeItem item) async {
    _items.add(item);
    notifyListeners();
  }

  Future<void> update(FridgeItem item) async {
    final index = _items.indexWhere((i) => i.id == item.id);
    if (index == -1) return;
    _items[index] = item;
    notifyListeners();
  }

  Future<void> remove(String id) async {
    _items.removeWhere((i) => i.id == id);
    notifyListeners();
  }

  Future<void> restore(FridgeItem item) async {
    if (_items.any((i) => i.id == item.id)) return;
    _items.add(item);
    notifyListeners();
  }
}