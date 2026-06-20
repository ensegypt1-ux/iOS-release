class CategoryModel {
  const CategoryModel({
    required this.id,
    required this.nameAr,
    required this.nameEn,
    this.image,
    this.isActive = true,
    this.sortOrder = 0,
  });

  final int id;
  final String nameAr;
  final String nameEn;
  final String? image;
  final bool isActive;
  final int sortOrder;

  String localizedName(String locale) => locale == 'ar' ? nameAr : nameEn;

  factory CategoryModel.fromJson(Map<String, dynamic> json) {
    return CategoryModel(
      id: (json['id'] as num).toInt(),
      nameAr: json['nameAr']?.toString() ?? json['name']?.toString() ?? '',
      nameEn: json['nameEn']?.toString() ?? json['name']?.toString() ?? '',
      image: json['image']?.toString() ?? json['imageUrl']?.toString(),
      isActive: json['isActive'] != false,
      sortOrder: (json['sortOrder'] as num?)?.toInt() ?? 0,
    );
  }
}

class CategoriesPage {
  const CategoriesPage({required this.categories, required this.pagination});

  final List<CategoryModel> categories;
  final dynamic pagination;
}
