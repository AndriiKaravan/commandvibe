import 'package:flutter/foundation.dart';

/// Matches the server's limit on a prize name.
const maxPrizeName = 60;

/// Prize names; [hidden] means the organizer keeps them as a surprise for the final.
@immutable
class Prizes {
  const Prizes({
    this.places = const [],
    this.fastest,
    this.popular,
    this.sympathy,
    this.showNow = false,
    this.hidden = false,
  });

  factory Prizes.fromJson(Map<String, dynamic> json) => Prizes(
    places: (json['places'] as List<dynamic>? ?? const []).cast<String>(),
    fastest: json['fastest'] as String?,
    popular: json['popular'] as String?,
    sympathy: json['sympathy'] as String?,
    showNow: json['showNow'] as bool? ?? false,
    hidden: json['hidden'] as bool? ?? false,
  );

  /// Prizes for 1st, 2nd and 3rd place, in order.
  final List<String> places;
  final String? fastest;
  final String? popular;
  final String? sympathy;
  final bool showNow;
  final bool hidden;

  bool get isEmpty =>
      places.isEmpty && fastest == null && popular == null && sympathy == null;
}
