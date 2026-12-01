import 'package:flutter/foundation.dart';

/// How many anonymous hints a giver may send; matches the server.
const maxSantaHints = 3;
const maxSantaWishlist = 500;
const maxSantaHint = 200;
const maxSantaBudget = 60;

@immutable
class SantaPerson {
  const SantaPerson({
    required this.memberId,
    required this.displayName,
    this.avatar,
  });

  factory SantaPerson.fromJson(Map<String, dynamic> json) => SantaPerson(
    memberId: json['memberId'] as String,
    displayName: json['displayName'] as String,
    avatar: json['avatar'] as String?,
  );

  final String memberId;
  final String displayName;
  final String? avatar;
}

/// The person this giver gives to, their wishlist and the hints already sent.
@immutable
class SantaAssignment extends SantaPerson {
  const SantaAssignment({
    required super.memberId,
    required super.displayName,
    super.avatar,
    required this.wishlist,
    required this.hintsSent,
  });

  factory SantaAssignment.fromJson(Map<String, dynamic> json) =>
      SantaAssignment(
        memberId: json['memberId'] as String,
        displayName: json['displayName'] as String,
        avatar: json['avatar'] as String?,
        wishlist: json['wishlist'] as String,
        hintsSent: (json['hintsSent'] as List<dynamic>).cast<String>(),
      );

  final String wishlist;
  final List<String> hintsSent;
}

/// What this person may see of the group's Secret Santa.
@immutable
class SantaState {
  const SantaState({
    required this.enabled,
    this.drawAt,
    this.budget,
    this.exchangeDate,
    this.drawn = false,
    this.drawnAt,
    this.tooFew = false,
    this.participants = 0,
    this.names,
    this.myWishlist,
    this.assignment,
    this.hintsReceived = const [],
    this.revealedGiver,
  });

  factory SantaState.fromJson(Map<String, dynamic> json) {
    if (json['enabled'] != true) {
      return const SantaState(enabled: false);
    }
    return SantaState(
      enabled: true,
      drawAt: DateTime.parse(json['drawAt'] as String),
      budget: json['budget'] as String?,
      exchangeDate: json['exchangeDate'] as String?,
      drawn: json['drawn'] as bool,
      drawnAt: switch (json['drawnAt']) {
        final String value => DateTime.parse(value),
        _ => null,
      },
      tooFew: json['tooFew'] as bool,
      participants: json['participants'] as int,
      names: (json['names'] as List<dynamic>?)?.cast<String>(),
      myWishlist: (json['me'] as Map<String, dynamic>?)?['wishlist'] as String?,
      assignment: switch (json['assignment']) {
        final Map<String, dynamic> map => SantaAssignment.fromJson(map),
        _ => null,
      },
      hintsReceived: (json['hintsReceived'] as List<dynamic>).cast<String>(),
      revealedGiver: switch (json['revealedGiver']) {
        final Map<String, dynamic> map => SantaPerson.fromJson(map),
        _ => null,
      },
    );
  }

  final bool enabled;
  final DateTime? drawAt;
  final String? budget;

  /// Local date (YYYY-MM-DD) of the gift exchange.
  final String? exchangeDate;
  final bool drawn;

  /// When the draw was held; null before it, and for an answer of an older server.
  final DateTime? drawnAt;

  /// The draw date came with fewer than three participants.
  final bool tooFew;
  final int participants;

  /// Organizer only: who takes part.
  final List<String>? names;
  final String? myWishlist;
  final SantaAssignment? assignment;
  final List<String> hintsReceived;
  final SantaPerson? revealedGiver;

  bool get isParticipant => myWishlist != null;

  bool get canSendHint =>
      assignment != null && assignment!.hintsSent.length < maxSantaHints;
}
