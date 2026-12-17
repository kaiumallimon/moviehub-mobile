class MovieCategory {
  const MovieCategory({required this.id, required this.name, this.type});
  final int id;
  final String name;
  final String? type;
  factory MovieCategory.fromJson(Map<String, dynamic> j) => MovieCategory(
      id: (j['id'] as num?)?.toInt() ?? 0,
      name: j['name']?.toString() ?? 'Category',
      type: j['type']?.toString());
}
