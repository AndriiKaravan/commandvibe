import 'dart:async';

import 'package:commandvibe/core/api/api_exception.dart';
import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/realtime/live_loader.dart';
import 'package:commandvibe/features/santa/data/santa_models.dart';
import 'package:commandvibe/features/santa/data/santa_repository.dart';
import 'package:flutter/foundation.dart';
import 'package:ks_core/ks_core.dart';

/// Why the last action did not go through.
enum SantaFailure { tooFew, alreadyDrawn, network, other }

/// The group's Secret Santa, kept live; field rules match the server's.
class SantaViewModel extends ChangeNotifier {
  SantaViewModel(
    this._repository,
    RealtimeClient realtime, {
    required this.groupId,
  }) : _loader = LiveLoader<SantaState>(
         realtime,
         topic: 'group:$groupId',
         reloadOn: const {'santa.changed', 'member.removed'},
         load: () => _repository.load(groupId),
       );

  final SantaRepository _repository;
  final String groupId;
  final LiveLoader<SantaState> _loader;

  bool _busy = false;
  SantaFailure? _failure;
  FieldProblem? _wishlistProblem;
  FieldProblem? _hintProblem;
  FieldProblem? _budgetProblem;

  SantaState? get state => _loader.value;
  bool get loadFailed => _loader.loadFailed;
  bool get busy => _busy;
  SantaFailure? get failure => _failure;
  FieldProblem? get wishlistProblem => _wishlistProblem;
  FieldProblem? get hintProblem => _hintProblem;
  FieldProblem? get budgetProblem => _budgetProblem;

  void start() {
    _loader
      ..addListener(notifyListeners)
      ..start();
  }

  Future<void> reload() => _loader.reload();

  Future<void> join(String rawWishlist) async {
    _wishlistProblem = checkText(rawWishlist, max: maxSantaWishlist);
    if (_wishlistProblem != null) {
      notifyListeners();
      return;
    }
    await _act(() => _repository.join(groupId, rawWishlist.trim()));
  }

  Future<void> leave() => _act(() => _repository.leave(groupId));

  Future<void> draw() => _act(() => _repository.draw(groupId));

  Future<void> disable() => _act(() => _repository.disable(groupId));

  /// Returns true once the hint went out, so the field can be cleared.
  Future<bool> hint(String rawText) async {
    _hintProblem = checkText(rawText, max: maxSantaHint);
    if (_hintProblem != null) {
      notifyListeners();
      return false;
    }
    await _act(() => _repository.hint(groupId, rawText.trim()));
    return _failure == null;
  }

  Future<void> configure({
    required DateTime drawAt,
    required String budget,
    String? exchangeDate,
  }) async {
    final trimmed = budget.trim();
    _budgetProblem = trimmed.length > maxSantaBudget
        ? FieldProblem.tooLong
        : null;
    if (_budgetProblem != null) {
      notifyListeners();
      return;
    }
    await _act(
      () => _repository.configure(
        groupId,
        drawAt: drawAt,
        budget: trimmed.isEmpty ? null : trimmed,
        exchangeDate: exchangeDate,
      ),
    );
  }

  Future<void> _act(Future<Object?> Function() action) async {
    _busy = true;
    _failure = null;
    notifyListeners();
    try {
      await action();
      await _loader.reload();
    } on ApiException catch (error) {
      _failure = switch (error.code) {
        'santa_too_few' => SantaFailure.tooFew,
        'santa_drawn' => SantaFailure.alreadyDrawn,
        _ => SantaFailure.other,
      };
    } on NetworkException {
      _failure = SantaFailure.network;
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  @override
  void dispose() {
    _loader
      ..removeListener(notifyListeners)
      ..dispose();
    super.dispose();
  }
}
