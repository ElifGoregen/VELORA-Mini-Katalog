
class Product {
  final int id;
  final String name;
  final String description;
  final String category;
  final double price;
  final String image;
  final String ingredients;
  final String usageInstructions;
  final String usageFrequency;
  final String warnings;
  final double? oldPrice;
  final int? discountPercentage;

  const Product({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.price,
    required this.image,
    this.ingredients = '',
    this.usageInstructions = '',
    this.usageFrequency = '',
    this.warnings = '',
    this.oldPrice,
    this.discountPercentage,
  });

  factory Product.fromJson(Map<String, dynamic> json) {
    return Product(
      id: json['id'] as int,
      name: json['name'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      price: (json['price'] as num).toDouble(),
      image: json['image'] as String,
      ingredients: json['ingredients'] as String? ?? '',
      usageInstructions: json['usageInstructions'] as String? ?? '',
      usageFrequency: json['usageFrequency'] as String? ?? '',
      warnings: json['warnings'] as String? ?? '',
      oldPrice: (json['oldPrice'] as num?)?.toDouble(),
      discountPercentage: json['discountPercentage'] as int?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'category': category,
      'price': price,
      'image': image,
      'ingredients': ingredients,
      'usageInstructions': usageInstructions,
      'usageFrequency': usageFrequency,
      'warnings': warnings,
      'oldPrice': oldPrice,
      'discountPercentage': discountPercentage,
    };
  }

  bool get hasDiscount =>
      oldPrice != null && oldPrice! > price;
}
