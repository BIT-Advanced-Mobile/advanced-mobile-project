import 'package:equatable/equatable.dart';

class Dish extends Equatable {
  const Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    required this.imageAsset,
    required this.category,
    this.imageUrl,
    this.available = true,
  });

  final String id;
  final String name;
  final String description;
  final double price;
  final String imageAsset;
  final String? imageUrl;
  final String category;
  final bool available;

  factory Dish.fromJson(Map<String, dynamic> json) {
    final name = '${json['name'] ?? json['nom'] ?? 'Plat'}';
    final rawAsset = json['imageAsset'];
    final rawImage = json['imageUrl'] ?? json['image'] ?? json['photo'];
    return Dish(
      id: '${json['_id'] ?? json['id']}',
      name: name,
      description: '${json['description'] ?? ''}',
      price: ((json['price'] ?? json['prix'] ?? 0) as num).toDouble(),
      imageAsset: rawAsset is String && rawAsset.startsWith('assets/images/')
          ? rawAsset
          : fallbackImageFor(name),
      imageUrl: rawImage is String && rawImage.startsWith('http')
          ? rawImage
          : null,
      category: '${json['category'] ?? 'Menu'}',
      available: (json['isAvailable'] ?? json['available']) as bool? ?? true,
    );
  }

  static String fallbackImageFor(String name) {
    final normalized = name.toLowerCase();
    if (normalized.contains('soumbala')) {
      return 'assets/images/riz_soumbala.jpg';
    }
    if (normalized.contains('attieke') || normalized.contains('attiéké')) {
      return 'assets/images/attieke.jpg';
    }
    if (normalized.contains('poulet') || normalized.contains('chicken')) {
      return 'assets/images/poulet_braise.jpg';
    }
    if (normalized.contains('tomate') || normalized.contains('jollof')) {
      return 'assets/images/riz_tomate.jpg';
    }
    return 'assets/images/riz_gras.jpg';
  }

  @override
  List<Object?> get props => [
    id,
    name,
    description,
    price,
    imageAsset,
    imageUrl,
    category,
    available,
  ];
}
