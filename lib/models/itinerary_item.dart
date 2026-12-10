import 'package:material_ui/material_ui.dart';

enum ItineraryKind {
  sight('Sightseeing', Icons.photo_camera),
  food('Food', Icons.ramen_dining),
  transport('Transport', Icons.flight),
  stay('Check-in', Icons.bed),
  activity('Activity', Icons.hiking),
  note('Note', Icons.sticky_note_2);

  const ItineraryKind(this.label, this.icon);
  final String label;
  final IconData icon;

  static ItineraryKind fromName(String? name) => ItineraryKind.values
      .firstWhere((k) => k.name == name, orElse: () => ItineraryKind.note);
}

/// One planned stop or activity on a given day of the trip.
class ItineraryItem {
  ItineraryItem({
    required this.id,
    required this.dayIndex,
    required this.title,
    this.minutesOfDay = 9 * 60,
    this.place = '',
    this.notes = '',
    this.kind = ItineraryKind.sight,
    this.done = false,
  });

  final String id;

  /// 0-based day of the trip this item belongs to.
  int dayIndex;
  String title;

  /// Start time, in minutes after midnight.
  int minutesOfDay;
  String place;
  String notes;
  ItineraryKind kind;
  bool done;

  TimeOfDay get time =>
      TimeOfDay(hour: minutesOfDay ~/ 60, minute: minutesOfDay % 60);

  Map<String, dynamic> toJson() => {
    'id': id,
    'dayIndex': dayIndex,
    'title': title,
    'minutesOfDay': minutesOfDay,
    'place': place,
    'notes': notes,
    'kind': kind.name,
    'done': done,
  };

  factory ItineraryItem.fromJson(Map<String, dynamic> json) => ItineraryItem(
    id: json['id'] as String,
    dayIndex: json['dayIndex'] as int? ?? 0,
    title: json['title'] as String? ?? '',
    minutesOfDay: json['minutesOfDay'] as int? ?? 9 * 60,
    place: json['place'] as String? ?? '',
    notes: json['notes'] as String? ?? '',
    kind: ItineraryKind.fromName(json['kind'] as String?),
    done: json['done'] as bool? ?? false,
  );
}
