import 'dart:math';

final _random = Random();

/// Short, collision-resistant id for locally created records.
String newId() {
  final time = DateTime.now().microsecondsSinceEpoch.toRadixString(36);
  final noise = _random.nextInt(1 << 32).toRadixString(36);
  return '$time$noise';
}
