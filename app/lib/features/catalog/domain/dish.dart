class Dish {
  const Dish({
    required this.id,
    required this.name,
    required this.description,
    required this.price,
    this.image = '',
    this.isAvailable = true,
  });

  final String id; // vide pour un nouveau plat
  final String name;
  final String description;
  final int price;
  final String image;
  final bool isAvailable;

  Dish copyWith({String? id, bool? isAvailable}) => Dish(
    id: id ?? this.id,
    name: name,
    description: description,
    price: price,
    image: image,
    isAvailable: isAvailable ?? this.isAvailable,
  );
}
