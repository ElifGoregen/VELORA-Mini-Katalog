import 'dart:convert';
import 'package:flutter/services.dart';
import '../models/product.dart';

Future<List<Product>> loadProducts() async {
  final jsonString = await rootBundle.loadString(
    'assets/data/products.json',
  );

  final List<dynamic> decoded = jsonDecode(jsonString);

  return decoded
      .map(
        (item) => Product.fromJson(
          item as Map<String, dynamic>,
        ),
      )
      .toList();
}