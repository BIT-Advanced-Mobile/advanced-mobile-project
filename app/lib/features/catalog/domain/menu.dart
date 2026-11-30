class Menu {
  const Menu({
    required this.id,
    required this.date,
    required this.title,
    required this.dishIds,
    this.isPublished = false,
  });

  final String id; // vide pour un nouveau menu
  final String date; // AAAA-MM-JJ
  final String title;
  final List<String> dishIds;
  final bool isPublished;

  Menu copyWith({String? id, bool? isPublished}) => Menu(
    id: id ?? this.id,
    date: date,
    title: title,
    dishIds: dishIds,
    isPublished: isPublished ?? this.isPublished,
  );
}
