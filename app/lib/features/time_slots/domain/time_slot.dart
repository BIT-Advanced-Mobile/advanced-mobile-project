class TimeSlot {
  const TimeSlot({
    required this.id,
    required this.date,
    required this.startTime,
    required this.endTime,
    required this.capacity,
    this.booked = 0,
    this.isActive = true,
  });

  final String id; // vide pour un nouveau créneau
  final String date; // AAAA-MM-JJ
  final String startTime; // HH:MM
  final String endTime;
  final int capacity;
  final int booked; // à fournir par le backend (à confirmer)
  final bool isActive;

  int get remaining => capacity - booked;

  TimeSlot copyWith({String? id, bool? isActive}) => TimeSlot(
    id: id ?? this.id,
    date: date,
    startTime: startTime,
    endTime: endTime,
    capacity: capacity,
    booked: booked,
    isActive: isActive ?? this.isActive,
  );
}
