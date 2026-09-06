import 'dart:async';
import 'dart:convert';

import 'package:flutter/widgets.dart';

import '../app/app_dependencies.dart';
import '../domain/models/allergy_models.dart';

enum AppLoadState { loading, ready, failure }

class AppViewModel extends ChangeNotifier {
  AppViewModel(
    this.dependencies, {
    this.historyTimeout = const Duration(seconds: 5),
  });

  final Duration historyTimeout;
  bool historyWarning = false;
  bool _disposed = false;
  int _historyRequest = 0;
  final Map<String, ScanResult> _recentResults = {};

  @override
  void dispose() {
    _disposed = true;
    _historyRequest++;
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  final AppDependencies dependencies;

  AppLoadState _loadState = AppLoadState.loading;
  AppLoadState get loadState => _loadState;

  ConsentRecord? _consent;
  ConsentRecord? get consent => _consent;

  SafetyProfile? _profile;
  SafetyProfile? get profile => _profile;

  List<ScanResult> _history = const [];
  List<ScanResult> get history => _history;

  Locale _locale = const Locale('pl');
  Locale get locale => _locale;

  String? _error;
  String? get error => _error;

  bool get hasConsent =>
      _consent?.adultConfirmed == true && _consent?.healthDataConsent == true;
  bool get hasProfile => _profile != null;

  Future<void> initialize() async {
    try {
      _consent = await dependencies.profileRepository.loadConsent();
      _profile = await dependencies.profileRepository.loadPrimaryProfile();
      await refreshHistory();
      _loadState = AppLoadState.ready;
    } catch (error) {
      _error = error.toString();
      _loadState = AppLoadState.failure;
    }
    notifyListeners();
  }

  Future<void> acceptConsent({required bool guardianConfirmed}) async {
    final record = ConsentRecord(
      version: '2026-08',
      acceptedAt: DateTime.now().toUtc(),
      adultConfirmed: true,
      healthDataConsent: true,
      guardianConfirmed: guardianConfirmed,
    );
    await dependencies.profileRepository.saveConsent(record);
    _consent = record;
    notifyListeners();
  }

  Future<void> saveProfile(SafetyProfile profile) async {
    final value = profile.copyWith(
      version: (_profile?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await dependencies.profileRepository.savePrimaryProfile(value);
    _profile = value;
    notifyListeners();
  }

  void acceptScanResult(ScanResult result) {
    _recentResults[result.id] = result;
    _history = [result, ..._history.where((scan) => scan.id != result.id)];
    notifyListeners();
    unawaited(refreshHistory());
  }

  Future<void> refreshHistory() async {
    final request = ++_historyRequest;
    try {
      final history = await dependencies.scanRepository.loadHistory().timeout(
        historyTimeout,
      );
      if (_disposed || request != _historyRequest) return;
      for (final scan in history) {
        _recentResults.remove(scan.id);
      }
      _history = [..._recentResults.values, ...history]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      historyWarning = false;
    } catch (_) {
      if (_disposed || request != _historyRequest) return;
      historyWarning = true;
    }
    notifyListeners();
  }

  Future<void> deleteScan(String id) async {
    await dependencies.scanRepository.deleteScan(id);
    _recentResults.remove(id);
    await refreshHistory();
  }

  Future<void> deleteAllScans() async {
    await dependencies.scanRepository.deleteAllScans();
    _historyRequest++;
    _recentResults.clear();
    _history = const [];
    notifyListeners();
    await refreshHistory();
  }

  Future<void> deleteAllData() async {
    final accountService = dependencies.accountService;
    if (accountService != null) {
      await accountService.deleteAccount(_locale.languageCode);
    } else {
      await dependencies.scanRepository.deleteAllScans();
      await dependencies.profileRepository.deletePrimaryProfile();
    }
    await dependencies.authRepository.deleteAccount();
    _consent = null;
    _profile = null;
    _historyRequest++;
    _recentResults.clear();
    _history = const [];
    notifyListeners();
  }

  Future<String> exportData() async {
    final accountService = dependencies.accountService;
    if (accountService != null) {
      return accountService.exportAccount(_locale.languageCode);
    }
    return const JsonEncoder.withIndent('  ').convert({
      'profile': _profile?.toJson(),
      'consent': _consent?.toJson(),
      'scans': _history.map((scan) => scan.toJson()).toList(),
    });
  }

  void setLocale(Locale locale) {
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
  }
}
