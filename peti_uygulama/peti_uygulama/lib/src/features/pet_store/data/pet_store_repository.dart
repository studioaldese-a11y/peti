import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/product.dart';

class PetStoreRepository {
  Future<List<Product>> getProducts() async {
    await Future.delayed(const Duration(seconds: 1)); // Mock network delay
    return [
      const Product(
        id: '1',
        name: 'Premium Dog Food',
        description: 'High protein dry food for adult dogs.',
        price: 450.0,
        imageUrl: 'https://placeholder.com/dog_food.png',
        category: 'Food',
        rating: 4.8,
      ),
      const Product(
        id: '2',
        name: 'Cat Salmon Treats',
        description: 'Delicious salmon treats for cats.',
        price: 120.0,
        imageUrl: 'https://placeholder.com/cat_treats.png',
        category: 'Treats',
        rating: 4.9,
      ),
      const Product(
        id: '3',
        name: 'Dog Leash',
        description: 'Durable retractable leash.',
        price: 250.0,
        imageUrl: 'https://placeholder.com/leash.png',
        category: 'Accessories',
        rating: 4.5,
      ),
      const Product(
        id: '4',
        name: 'Cat Scratching Post',
        description: 'Sisal scratching post with toy.',
        price: 850.0,
        imageUrl: 'https://placeholder.com/scratching_post.png',
        category: 'Furniture',
        rating: 4.7,
      ),
    ];
  }

  Future<Product?> getProduct(String id) async {
    final products = await getProducts();
    try {
      return products.firstWhere((p) => p.id == id);
    } catch (e) {
      return null;
    }
  }
}

final petStoreRepositoryProvider = Provider<PetStoreRepository>((ref) {
  return PetStoreRepository();
});

final productsProvider = FutureProvider<List<Product>>((ref) {
  return ref.watch(petStoreRepositoryProvider).getProducts();
});

final productProvider = FutureProvider.family<Product?, String>((ref, id) {
  return ref.watch(petStoreRepositoryProvider).getProduct(id);
});
