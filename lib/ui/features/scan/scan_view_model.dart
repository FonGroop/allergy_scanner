// ignore_for_file: prefer_initializing_formals

import 'dart:async';

import 'package:flutter/foundation.dart';

import '../../../data/services/scan_failure_mapper.dart';
import '../../../domain/models/scan_failure.dart';

import '../../../domain/models/allergy_models.dart';
import '../../../domain/repositories/repositories.dart';
import '../../../domain/use_cases/household.dart';

enum ScanLoadState { idle, processing, success, failure }

class ScanViewModel extends ChangeNotifier {
  ScanViewModel({
    required ScanRepository repository,
    required SafetyProfile profile,
    List<SafetyProfile> people = const [],
    this.analysisTimeout = const Duration(seconds: 20),
  }) : _repository = repository,
       _profile = profile,
       _people = people;

  final Duration analysisTimeout;
  bool _disposed = false;
  int _attempt = 0;

  @override
  void dispose() {
    _disposed = true;
    _attempt++;
    super.dispose();
  }

  final ScanRepository _repository;
  final SafetyProfile _profile;

  /// The household members this scan is for; empty for a single profile.
  final List<SafetyProfile> _people;
  List<CheckedPerson> get _household => Household.snapshot(_people);

  ScanLoadState _state = ScanLoadState.idle;
  ScanLoadState get state => _state;

  ScanResult? _result;
  ScanResult? get result => _result;

  ScanFailureKind? _error;
  ScanFailureKind? get error => _error;

  void reset() {
    if (_disposed || _state == ScanLoadState.processing) return;
    _state = ScanLoadState.idle;
    _error = null;
    _result = null;
    notifyListeners();
  }

  Future<ScanResult?> analyzeBarcode(String barcode, String locale) async {
    if (_disposed || _state == ScanLoadState.processing) return null;
    final normalized = barcode.trim();
    if (!_isValidBarcode(normalized)) {
      _error = ScanFailureKind.invalidBarcode;
      _state = ScanLoadState.failure;
      notifyListeners();
      return null;
    }
    return _run(
      () => _repository.analyzeBarcode(
        barcode: normalized,
        profile: _profile,
        locale: locale,
        household: _household,
      ),
    );
  }

  Future<ScanResult?> analyzeIngredients({
    required String text,
    required ScanSource source,
    required bool confirmedComplete,
    required String locale,
    SafetyProfile? profile,
  }) => _run(
    () => _repository.analyzeIngredients(
      text: text,
      source: source,
      profile: profile ?? _profile,
      userConfirmedCompleteLabel: confirmedComplete,
      locale: locale,
      household: _household,
    ),
  );

  Future<ScanResult?> _run(Future<ScanResult> Function() action) async {
    if (_disposed || _state == ScanLoadState.processing) return null;
    _state = ScanLoadState.processing;
    final attempt = ++_attempt;
    _result = null;
    _error = null;
    notifyListeners();
    try {
      var result = await Future.sync(action).timeout(analysisTimeout);
      if (_disposed || attempt != _attempt) return null;
      if (_people.isNotEmpty) result = Household.apply(result, _people);
      _result = result;
      _state = ScanLoadState.success;
      notifyListeners();
      return _result;
    } catch (error) {
      if (_disposed || attempt != _attempt) return null;
      _error = scanFailureKind(error);
      _state = ScanLoadState.failure;
      notifyListeners();
      return null;
    }
  }

  bool _isValidBarcode(String value) {
    if (!RegExp(r'^\d+$').hasMatch(value) ||
        !{8, 12, 13}.contains(value.length)) {
      return false;
    }
    final digits = value.split('').map(int.parse).toList();
    final check = digits.removeLast();
    var sum = 0;
    for (
      var index = digits.length - 1, position = 0;
      index >= 0;
      index--, position++
    ) {
      sum += digits[index] * (position.isEven ? 3 : 1);
    }
    return (10 - (sum % 10)) % 10 == check;
  }
}
