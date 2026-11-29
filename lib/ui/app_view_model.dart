import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../app/app_dependencies.dart';
import '../data/repositories/device_scan_store.dart';
import '../data/services/scan_failure_mapper.dart';
import '../domain/models/allergy_models.dart';
import '../domain/models/scan_failure.dart';
import '../domain/repositories/repositories.dart';
import '../domain/use_cases/evaluate_scan.dart';
import '../domain/use_cases/household.dart';

enum AppLoadState { loading, ready, signedOut, failure }

class AppViewModel extends ChangeNotifier {
  AppViewModel(
    this.dependencies, {
    this.historyTimeout = const Duration(seconds: 5),
  }) {
    _identitySubscription = _identity?.uidChanges.listen(_onUidChanged);
  }

  final AppDependencies dependencies;
  final Duration historyTimeout;
  late final StreamSubscription<String?>? _identitySubscription;
  final Map<String, ScanResult> _recentResults = {};
  final _evaluator = EvaluateScan();
  bool historyWarning = false;
  bool deviceHistoryWarning = false;
  bool _disposed = false;
  bool _initializing = false;
  bool _changingAccount = false;
  bool _writingSetup = false;
  int _session = 0;
  int _historyRequest = 0;
  int _setupRequest = 0;
  int _capabilityRequest = 0;
  String? _owner;
  bool _hasAi = false;
  bool _checkingAi = false;
  _LabelDraft? _labelDraft;

  DeviceScanStore? get _device => dependencies.deviceData;
  bool get hasDeviceHistory => _device != null;
  AccountIdentity? get _identity => switch (dependencies.authRepository) {
    final AccountIdentity identity => identity,
    _ => _device?.identity,
  };
  String? get deviceOwner => _identity?.currentUid;

  AppLoadState _loadState = AppLoadState.loading;
  AppLoadState get loadState => _loadState;

  ConsentRecord? _consent;
  ConsentRecord? get consent => _consent;

  SafetyProfile? _profile;
  SafetyProfile? get profile => _profile;
  DateTime? profileSavedAt;

  List<ScanResult> _onlineHistory = const [];
  List<ScanResult> get onlineHistory => _onlineHistory;
  List<ScanResult> _deviceHistory = const [];
  List<ScanResult> get deviceHistory => _deviceHistory;
  List<ScanResult> get history =>
      [..._deviceHistory, ..._onlineHistory]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

  Locale _locale = const Locale('pl');
  Locale get locale => _locale;

  ScanFailureKind? _error;
  ScanFailureKind? get error => _error;

  bool get hasConsent =>
      _consent?.adultConfirmed == true && _consent?.healthDataConsent == true;
  bool get hasProfile => _profile != null;

  List<SafetyProfile> _members = const [];

  /// Household members besides the account owner.
  List<SafetyProfile> get members => _members;

  /// Everyone in the household, the account owner first.
  List<SafetyProfile> get household => [?_profile, ..._members];
  bool get isHousehold => _members.isNotEmpty;
  bool get canAddMember => household.length < maxHouseholdSize;

  SafetyProfile? member(String id) =>
      household.where((person) => person.id == id).firstOrNull;

  Set<String> _selection = const {};

  /// Who products are checked for. Everyone, unless narrowed down on Home.
  List<SafetyProfile> get selectedPeople {
    final people = household;
    final chosen = [
      for (final person in people)
        if (_selection.contains(person.id)) person,
    ];
    return chosen.isEmpty ? people : chosen;
  }

  bool get checksEveryone => selectedPeople.length == household.length;

  /// The restrictions a scan is checked against.
  SafetyProfile? get scanProfile =>
      _profile == null ? null : Household.combine(selectedPeople);

  /// Who a scan records it was checked for; empty without household members.
  List<CheckedPerson> get scanHousehold =>
      isHousehold ? Household.snapshot(selectedPeople) : const [];

  @override
  void dispose() {
    _disposed = true;
    _session++;
    unawaited(_identitySubscription?.cancel());
    super.dispose();
  }

  @override
  void notifyListeners() {
    if (!_disposed) super.notifyListeners();
  }

  bool _current(int session) =>
      !_disposed &&
      !_changingAccount &&
      session == _session &&
      (_identity == null || _owner == deviceOwner);

  bool isCurrentDeviceOwner(String? uid) =>
      _identity == null || (uid != null && uid == _owner && uid == deviceOwner);

  void _onUidChanged(String? uid) {
    if (_disposed || _changingAccount || uid != deviceOwner || uid == _owner) {
      return;
    }
    if (_loadState == AppLoadState.signedOut) return;
    if (_initializing && _owner == null) return;
    _resetAccountState();
    unawaited(initialize());
  }

  void _resetAccountState() {
    _session++;
    _historyRequest++;
    _setupRequest++;
    _capabilityRequest++;
    _owner = null;
    _initializing = false;
    _consent = null;
    _profile = null;
    _members = const [];
    _selection = const {};
    profileSavedAt = null;
    _recentResults.clear();
    _onlineHistory = const [];
    _deviceHistory = const [];
    historyWarning = false;
    deviceHistoryWarning = false;
    _labelDraft = null;
    _hasAi = false;
    _checkingAi = false;
    _writingSetup = false;
  }

  Future<void> initialize() async {
    if (_disposed || _initializing || _changingAccount) return;
    _initializing = true;
    final session = _session;
    _error = null;
    _loadState = AppLoadState.loading;
    notifyListeners();
    try {
      final preferences = await SharedPreferences.getInstance();
      if (_disposed || session != _session) return;
      final language = preferences.getString('app_language');
      if (language == 'pl' || language == 'en') _locale = Locale(language!);
      final device = _device;
      final uid = deviceOwner;
      if (_identity != null && uid == null) {
        _loadState = AppLoadState.signedOut;
        notifyListeners();
        return;
      }
      _owner = uid;
      if (device == null) {
        final consent = await dependencies.profileRepository.loadConsent();
        if (!_current(session)) return;
        _consent = consent;
        final profile = await dependencies.profileRepository
            .loadPrimaryProfile();
        if (!_current(session)) return;
        _profile = profile;
        _members = await _loadMembers(_members);
        if (!_current(session)) return;
        await _loadSelection();
        if (!_current(session)) return;
        await refreshHistory();
        if (!_current(session)) return;
      } else {
        device.verifyUid(uid!);
        SavedScanSetup? saved;
        try {
          saved = await device.loadSetup(uid);
        } catch (_) {
          // A corrupt or unavailable copy can be replaced after online setup.
        }
        if (!_current(session)) return;
        if (saved != null) {
          _useSavedSetup(saved);
        } else {
          await _refreshSetup(session, uid);
        }
        if (!_current(session)) return;
        await _loadSelection();
        if (!_current(session)) return;
        if (hasConsent && hasProfile) await _loadDeviceHistory(session);
        if (!_current(session)) return;
        _loadState = AppLoadState.ready;
        if (saved != null) {
          unawaited(refreshOnline());
        } else {
          unawaited(refreshHistory());
          unawaited(_refreshAiAvailability(session));
        }
      }
      _loadState = AppLoadState.ready;
    } catch (error) {
      if (_disposed || session != _session) return;
      _error = scanFailureKind(error);
      _loadState = AppLoadState.failure;
    } finally {
      if (session == _session) _initializing = false;
    }
    notifyListeners();
  }

  void _useSavedSetup(SavedScanSetup setup) {
    _consent = setup.consent;
    _profile = setup.profile;
    _members = setup.members;
    profileSavedAt = setup.savedAt;
  }

  Future<void> _refreshSetup(int session, String uid) async {
    if (_writingSetup) return;
    final request = ++_setupRequest;
    final repo = dependencies.profileRepository;
    final consent = await repo.loadConsent();
    if (!_current(session) || request != _setupRequest) return;
    final profile = await repo.loadPrimaryProfile();
    if (!_current(session) || request != _setupRequest) return;
    final members = await _loadMembers(_members);
    if (!_current(session) || request != _setupRequest) return;
    if (profile != null && consent != null) {
      final setup = SavedScanSetup(
        profile,
        consent,
        DateTime.now().toUtc(),
        members: members,
      );
      if (setup.isValid) {
        await _device!.saveSetup(uid, setup);
        if (!_current(session) || request != _setupRequest) return;
        _useSavedSetup(setup);
        return;
      }
    }
    // A successful response with missing setup supersedes a previous copy.
    await _device!.clearSetup(uid);
    if (!_current(session) || request != _setupRequest) return;
    _consent = consent?.version == SavedScanSetup.consentVersion
        ? consent
        : null;
    _profile = hasConsent ? profile : null;
    profileSavedAt = null;
    _labelDraft = null;
  }

  Future<void> _refreshAiAvailability(int session) async {
    final request = ++_capabilityRequest;
    final corrections = dependencies.labelCorrections;
    if (corrections == null || !hasConsent || !hasProfile) return;
    var available = false;
    try {
      available = await corrections.isAvailable(_locale.languageCode);
    } catch (_) {
      // An older server or an unreachable backend can still serve local scans.
    }
    if (!_current(session) || request != _capabilityRequest) return;
    _hasAi = available;
    notifyListeners();
  }

  Future<void> refreshOnline() async {
    if (_disposed || _changingAccount || _loadState != AppLoadState.ready) {
      return;
    }
    final uid = _owner;
    if (_device == null) {
      await refreshHistory();
      return;
    }
    if (uid == null || !isCurrentDeviceOwner(uid)) return;
    final session = _session;
    await Future.wait([
      () async {
        try {
          await _refreshSetup(session, uid);
        } catch (_) {
          // Keep the previously verified profile during a connection failure.
        }
        if (_current(session)) notifyListeners();
      }(),
      refreshHistory(),
      _refreshAiAvailability(session),
    ]);
  }

  Future<void> _loadDeviceHistory(int session) async {
    try {
      final results = await _device!.loadHistory();
      if (!_current(session)) return;
      _deviceHistory = results;
      deviceHistoryWarning = false;
    } catch (_) {
      if (!_current(session)) return;
      deviceHistoryWarning = true;
    }
  }

  // Linking preserves the anonymous UID, so the loaded data stays valid.
  void accountLinked() => notifyListeners();

  Future<void> acceptConsent({required bool guardianConfirmed}) async {
    final session = _session;
    final record = ConsentRecord(
      version: SavedScanSetup.consentVersion,
      acceptedAt: DateTime.now().toUtc(),
      adultConfirmed: true,
      healthDataConsent: true,
      guardianConfirmed: guardianConfirmed,
    );
    _setupRequest++;
    _writingSetup = true;
    try {
      await dependencies.profileRepository.saveConsent(record);
      if (!_current(session)) return;
      _consent = record;
      notifyListeners();
    } finally {
      if (session == _session) _writingSetup = false;
    }
  }

  Future<void> saveProfile(SafetyProfile profile) async {
    final session = _session;
    _setupRequest++;
    final value = profile.copyWith(
      version: (_profile?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    _writingSetup = true;
    try {
      await dependencies.profileRepository.savePrimaryProfile(value);
      if (!_current(session)) return;
      if (_device case final device?) {
        final consent = _consent;
        if (consent == null) {
          throw const ScanFailure(ScanFailureKind.authenticationFailed);
        }
        final setup = SavedScanSetup(
          value,
          consent,
          DateTime.now().toUtc(),
          members: _members,
        );
        await device.saveSetup(device.requireUid(), setup);
        if (!_current(session)) return;
        _useSavedSetup(setup);
        if (_deviceHistory.isEmpty) await _loadDeviceHistory(session);
        if (!_current(session)) return;
        unawaited(_refreshAiAvailability(session));
      } else {
        _profile = value;
      }
      notifyListeners();
    } finally {
      if (session == _session) _writingSetup = false;
    }
  }

  // A server that predates household profiles has no member list; the
  // account owner's profile then still works on its own.
  Future<List<SafetyProfile>> _loadMembers(List<SafetyProfile> fallback) async {
    try {
      return await dependencies.profileRepository.loadMembers();
    } catch (_) {
      return fallback;
    }
  }

  String get _selectionKey =>
      'household_selection_v1:${deviceOwner ?? 'local'}';

  Future<void> _loadSelection() async {
    final saved = (await SharedPreferences.getInstance()).getStringList(
      _selectionKey,
    );
    final ids = {for (final person in household) person.id};
    _selection = {...?saved}.intersection(ids);
  }

  /// Chooses who products are checked for. An empty or complete set means
  /// everyone, which also includes people added later.
  Future<void> setSelection(Set<String> ids) async {
    final known = {for (final person in household) person.id};
    final chosen = ids.intersection(known);
    _selection = chosen.length == known.length ? const {} : chosen;
    notifyListeners();
    final preferences = await SharedPreferences.getInstance();
    await preferences.setStringList(_selectionKey, _selection.toList());
  }

  /// Adds or updates a household member. A new member gets an id here.
  Future<SafetyProfile> saveMember(SafetyProfile member) async {
    if (member.id == primaryProfileId) {
      throw ArgumentError('Use saveProfile for the account owner');
    }
    final existing = _members.where((item) => item.id == member.id).firstOrNull;
    if (existing == null && !canAddMember) {
      throw StateError('Household is full');
    }
    final session = _session;
    final value = member.copyWith(
      id: existing?.id ?? 'm-${const Uuid().v4()}',
      version: (existing?.version ?? 0) + 1,
      updatedAt: DateTime.now().toUtc(),
    );
    await dependencies.profileRepository.saveMember(value);
    if (!_current(session)) return value;
    await _storeMembers([
      for (final item in _members)
        if (item.id == value.id) value else item,
      if (existing == null) value,
    ]);
    return value;
  }

  Future<void> deleteMember(String id) async {
    if (id == primaryProfileId) return;
    final session = _session;
    await dependencies.profileRepository.deleteMember(id);
    if (!_current(session)) return;
    _selection = {..._selection}..remove(id);
    await _storeMembers([
      for (final item in _members)
        if (item.id != id) item,
    ]);
  }

  Future<void> _storeMembers(List<SafetyProfile> members) async {
    _members = List.unmodifiable(members);
    final device = _device;
    final profile = _profile;
    final consent = _consent;
    if (device != null && profile != null && consent != null) {
      try {
        await device.saveSetup(
          device.requireUid(),
          SavedScanSetup(
            profile,
            consent,
            DateTime.now().toUtc(),
            members: _members,
          ),
        );
      } catch (_) {
        // The server copy is current; the offline copy refreshes next launch.
      }
    }
    notifyListeners();
  }

  void acceptScanResult(
    ScanResult result, {
    String? labelText,
    SafetyProfile? analyzedProfile,
    String? analyzedUid,
  }) {
    if (_device != null && result.source != ScanSource.barcode) {
      if (!isCurrentDeviceOwner(analyzedUid)) return;
      _deviceHistory = [
        result,
        ..._deviceHistory.where((scan) => scan.id != result.id),
      ];
      _labelDraft =
          result.source == ScanSource.labelOcr &&
              analyzedProfile != null &&
              labelText != null
          ? _LabelDraft(result.id, labelText, analyzedProfile, analyzedUid!)
          : null;
      notifyListeners();
      return;
    }
    _recentResults[result.id] = result;
    _onlineHistory = [
      result,
      ..._onlineHistory.where((scan) => scan.id != result.id),
    ];
    notifyListeners();
    unawaited(refreshHistory());
  }

  bool isDeviceResult(String id) =>
      _deviceHistory.any((result) => result.id == id);

  ScanResult? deviceResult(String id) =>
      _deviceHistory.where((result) => result.id == id).firstOrNull;

  bool canCheckLabel(String id) {
    final draft = _labelDraft;
    return _hasAi &&
        hasConsent &&
        draft != null &&
        draft.id == id &&
        isDeviceResult(id) &&
        isCurrentDeviceOwner(draft.uid) &&
        _sameRestrictions(draft.profile, scanProfile);
  }

  // Refreshing the cache can update its timestamp without changing the analysis.
  bool _sameRestrictions(SafetyProfile a, SafetyProfile? b) =>
      b != null &&
      a.id == b.id &&
      a.version == b.version &&
      a.subjectType == b.subjectType &&
      listEquals(a.restrictions, b.restrictions);

  Future<bool> checkLabel(String id) async {
    final draft = _labelDraft;
    final service = dependencies.labelCorrections;
    final result = deviceResult(id);
    if (_checkingAi ||
        draft == null ||
        service == null ||
        result == null ||
        !canCheckLabel(id)) {
      return false;
    }
    _checkingAi = true;
    final session = _session;
    try {
      final corrections = await service.check(draft.text, _locale.languageCode);
      if (!_current(session) || _labelDraft != draft || !canCheckLabel(id)) {
        return false;
      }
      final updated = _evaluator.addPossibleMatches(
        result: result,
        profile: draft.profile,
        corrections: corrections,
      );
      final changed = updated != result;
      if (changed && await _device!.updateResult(draft.uid, updated)) {
        if (!_current(session) || !isDeviceResult(id)) return false;
        _deviceHistory = [
          for (final item in _deviceHistory)
            if (item.id == id) updated else item,
        ];
      }
      if (!_current(session) || _labelDraft != draft) return false;
      _labelDraft = null;
      notifyListeners();
      return changed;
    } finally {
      if (session == _session) _checkingAi = false;
    }
  }

  Future<void> refreshHistory() async {
    final session = _session;
    final request = ++_historyRequest;
    if (!_current(session) ||
        (_device != null && (!hasConsent || !hasProfile))) {
      return;
    }
    try {
      final history = await dependencies.scanRepository.loadHistory().timeout(
        historyTimeout,
      );
      if (!_current(session) || request != _historyRequest) return;
      for (final scan in history) {
        _recentResults.remove(scan.id);
      }
      _onlineHistory = [..._recentResults.values, ...history]
        ..sort((a, b) => b.createdAt.compareTo(a.createdAt));
      historyWarning = false;
    } catch (_) {
      if (!_current(session) || request != _historyRequest) return;
      historyWarning = true;
    }
    notifyListeners();
  }

  Future<void> deleteScan(String id) async {
    final session = _session;
    if (_device != null && isDeviceResult(id)) {
      await _device!.deleteScan(id);
      if (!_current(session)) return;
      if (_labelDraft?.id == id) _labelDraft = null;
      _deviceHistory = _deviceHistory.where((scan) => scan.id != id).toList();
      notifyListeners();
      return;
    }
    await dependencies.scanRepository.deleteScan(id);
    if (!_current(session)) return;
    _recentResults.remove(id);
    _onlineHistory = _onlineHistory.where((scan) => scan.id != id).toList();
    notifyListeners();
    await refreshHistory();
  }

  Future<void> deleteDeviceScans() async {
    final session = _session;
    await _device?.deleteAllScans();
    if (!_current(session)) return;
    _deviceHistory = const [];
    _labelDraft = null;
    deviceHistoryWarning = false;
    notifyListeners();
  }

  Future<void> deleteAllScans() async {
    final session = _session;
    await dependencies.scanRepository.deleteAllScans();
    if (!_current(session)) return;
    _historyRequest++;
    _recentResults.clear();
    _onlineHistory = const [];
    notifyListeners();
    await refreshHistory();
  }

  Future<void> deleteAllData() async {
    if (_changingAccount) return;
    final accountService = dependencies.accountService;
    final device = _device;
    final uid = _owner;
    _changingAccount = true;
    try {
      if (accountService != null) {
        await accountService.deleteAccount(_locale.languageCode);
      } else {
        await dependencies.scanRepository.deleteAllScans();
        await dependencies.profileRepository.deletePrimaryProfile();
        for (final member in _members) {
          await dependencies.profileRepository.deleteMember(member.id);
        }
      }
      _resetAccountState();
      notifyListeners();
      try {
        if (device != null && uid != null) await device.clearAccount(uid);
      } finally {
        await dependencies.authRepository.deleteAccount();
      }
    } finally {
      _changingAccount = false;
      if (_identity != null && _owner == null && !_disposed) {
        unawaited(initialize());
      }
    }
  }

  Future<void> signOut() async {
    if (_changingAccount) return;
    _changingAccount = true;
    try {
      await dependencies.authRepository.signOut();
      _resetAccountState();
      _loadState = AppLoadState.signedOut;
      notifyListeners();
    } finally {
      _changingAccount = false;
    }
  }

  /// Signs a guest in to an existing account. Unlike linking, this replaces the
  /// anonymous UID, so the guest's device copy cannot follow the new account
  /// and is erased; the signed-in account's own data is then loaded.
  ///
  /// Completes as soon as the provider accepts the sign-in, so a dialog that
  /// awaits it can close before the app shows its loading screen.
  Future<void> signInFromGuest(Future<void> Function() signIn) async {
    if (_changingAccount) return;
    final device = _device;
    final guestUid = deviceOwner;
    _changingAccount = true;
    try {
      await signIn();
    } finally {
      _changingAccount = false;
    }
    if (_disposed) return;
    if (_identity != null && deviceOwner == guestUid) {
      // The provider kept the guest UID, so the loaded data is still valid.
      notifyListeners();
      return;
    }
    _resetAccountState();
    _loadState = AppLoadState.loading;
    notifyListeners();
    unawaited(() async {
      if (device != null && guestUid != null) {
        try {
          await device.clearAccount(guestUid);
        } catch (_) {
          // An unreadable leftover copy must not block the signed-in account.
        }
      }
      await initialize();
    }());
  }

  Future<String> exportData() async {
    final service = dependencies.accountService;
    if (service == null) {
      throw const ScanFailure(ScanFailureKind.networkUnavailable);
    }
    final session = _session;
    final data = await service.exportAccount(_locale.languageCode);
    if (!_current(session)) {
      throw const ScanFailure(ScanFailureKind.authenticationFailed);
    }
    return data;
  }

  Future<void> setLocale(Locale locale) async {
    if (!['pl', 'en'].contains(locale.languageCode)) return;
    if (locale == _locale) return;
    _locale = locale;
    notifyListeners();
    await (await SharedPreferences.getInstance()).setString(
      'app_language',
      locale.languageCode,
    );
  }
}

class _LabelDraft {
  const _LabelDraft(this.id, this.text, this.profile, this.uid);

  final String id;
  final String text;
  final SafetyProfile profile;
  final String uid;
}
