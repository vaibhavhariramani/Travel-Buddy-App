/// Something to bring along, grouped by category.
class PackingItem {
  PackingItem({
    required this.id,
    required this.name,
    this.category = 'Essentials',
    this.packed = false,
  });

  final String id;
  String name;
  String category;
  bool packed;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'category': category,
    'packed': packed,
  };

  factory PackingItem.fromJson(Map<String, dynamic> json) => PackingItem(
    id: json['id'] as String,
    name: json['name'] as String? ?? '',
    category: json['category'] as String? ?? 'Essentials',
    packed: json['packed'] as bool? ?? false,
  );
}
