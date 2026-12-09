enum FridgeSpace {
  fridge('Fridge'),
  freezer('Freezer'),
  pantry('Pantry');

  const FridgeSpace(this.label);
  final String label;

  static FridgeSpace fromApi(String value) {
    return FridgeSpace.values.firstWhere(
      (e) => e.name == value.toLowerCase(),
      orElse: () => FridgeSpace.fridge,
    );
  }
}

class FridgeItem {
  FridgeItem({
    required this.id,
    required this.name,
    required this.quantity,
    required this.unit,
    required this.space,
    this.expiry,
  });

  final String id;
  final String name;
  final double quantity;
  final String unit;
  final FridgeSpace space;
  final DateTime? expiry;

  int? get daysLeft {
    final e = expiry;
    if (e == null) return null;
    final now = DateTime.now();
    return DateTime(e.year, e.month, e.day)
        .difference(DateTime(now.year, now.month, now.day))
        .inDays;
  }

  factory FridgeItem.fromJson(Map<String, dynamic> json) {
    final rawUnit = (json['unit'] as String? ?? 'pcs').trim();
    return FridgeItem(
      id: json['id'].toString(),
      name: json['name'] as String,
      quantity: double.tryParse(json['amount'].toString()) ?? 0,
      unit: rawUnit.toLowerCase() == 'l' ? 'L' : rawUnit,
      space: FridgeSpace.fromApi(json['place'] as String? ?? 'fridge'),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'amount': quantity,
      'unit': unit.toLowerCase(),
      'place': space.name,
    };
  }
}