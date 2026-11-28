/// Les valeurs de l'énumération sont identiques à celles du backend.
enum OrderStatus {
  received('Reçue'),
  preparing('En préparation'),
  ready('Prête'),
  collected('Récupérée'),
  cancelled('Annulée');

  const OrderStatus(this.label);
  final String label;

  /// Étape suivante autorisée pour le personnel (section 6.1).
  /// L'annulation dépend d'une règle commune : elle n'est pas gérée ici.
  OrderStatus? get next => switch (this) {
    received => preparing,
    preparing => ready,
    ready => collected,
    collected || cancelled => null,
  };
}

class OrderItem {
  const OrderItem(this.dishName, this.quantity, this.unitPrice);
  final String dishName;
  final int quantity;
  final int unitPrice;
}

class Order {
  const Order({
    required this.id,
    required this.studentName,
    required this.timeSlot,
    required this.items,
    required this.totalAmount,
    required this.status,
  });

  final String id;
  final String studentName;
  final String timeSlot;
  final List<OrderItem> items;
  final int totalAmount; // calculé par le serveur
  final OrderStatus status;

  Order copyWith({OrderStatus? status}) => Order(
    id: id,
    studentName: studentName,
    timeSlot: timeSlot,
    items: items,
    totalAmount: totalAmount,
    status: status ?? this.status,
  );
}
