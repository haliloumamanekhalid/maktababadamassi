class CategoryModel {
  final String id;
  final String name;
  final String? nameAr;

  CategoryModel({required this.id, required this.name, this.nameAr});

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: json['id'],
      name: json['name'] ?? '',
      nameAr: json['name_ar'],
    );
  }
}
