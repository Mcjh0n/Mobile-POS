class ProductCategory {
  const ProductCategory({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.isActive,
    required this.isDefault,
    this.productCount = 0,
  });

  final int id;
  final String name;
  final int sortOrder;
  final bool isActive;
  final bool isDefault;
  final int productCount;
}

class CategoryMigrationEntry {
  const CategoryMigrationEntry({
    required this.fromName,
    required this.toName,
    required this.productCount,
  });

  final String fromName;
  final String toName;
  final int productCount;
}

enum UnknownCategoryPolicy { create, others }
