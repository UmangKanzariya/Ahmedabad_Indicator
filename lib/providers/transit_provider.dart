import 'dart:async';
import 'package:flutter/foundation.dart';
import '../core/constants.dart';
import '../core/app_translations.dart';
import '../data/local_database.dart';
import '../models/stop_model.dart';
import '../models/trip_plan.dart';
import '../models/favorite_trip.dart';
import '../models/nearby_stop_item.dart';
import '../models/nearby_direct_suggestion.dart';
import '../models/ota_sync_models.dart';
import '../services/location_service.dart';
import '../services/language_prefs.dart';
import '../services/ota_sync_service.dart';
import '../services/user_location.dart';

class TransitProvider extends ChangeNotifier {
  final LocalDatabase _db = LocalDatabase.instance;
  final OtaSyncService _otaService;
  final LocationService? _locationService;
  final Future<String?> Function() _loadSavedLanguage;
  final Future<void> Function(String) _saveLanguage;

  TransitProvider({
    OtaSyncService? otaService,
    LocationService? locationService,
    Future<String?> Function()? loadSavedLanguage,
    Future<void> Function(String)? saveLanguage,
  })  : _otaService = otaService ?? OtaSyncService.instance,
        _locationService = locationService,
        _loadSavedLanguage = loadSavedLanguage ?? LanguagePrefs.loadLanguageCode,
        _saveLanguage = saveLanguage ?? LanguagePrefs.saveLanguageCode;

  StopModel? _fromStop;
  StopModel? _toStop;
  TransitType _selectedTransitType = TransitType.all;
  AppLanguage _language = AppLanguage.en;
  bool _hasExplicitLanguageChoice = false;

  List<StopModel> _allStops = [];
  List<Map<String, StopModel>> _recentSearches = [];
  List<FavoriteTrip> _favoriteTrips = [];
  List<NearbyStopItem> _nearbyStops = [];
  UserLocation? _currentUserLocation;
  bool _isLoadingNearby = false;

  List<TripPlan> _tripResults = [];
  NearbyDirectSuggestion? _nearbyDirectSuggestion;
  bool _isLoading = false;
  bool _hasSearched = false;
  bool _isCheckingOtaUpdate = false;
  int? _otaJustUpdatedVersion;
  OtaSyncStatus? _lastManualOtaStatus;

  // Getters
  StopModel? get fromStop => _fromStop;
  StopModel? get toStop => _toStop;
  TransitType get selectedTransitType => _selectedTransitType;
  List<StopModel> get allStops => _allStops;
  NearbyDirectSuggestion? get nearbyDirectSuggestion => _nearbyDirectSuggestion;
  List<Map<String, StopModel>> get recentSearches => _recentSearches;
  List<FavoriteTrip> get favoriteTrips => _favoriteTrips;
  List<NearbyStopItem> get nearbyStops => _nearbyStops;
  List<String> get popularRouteNumbers => _db.getPopularRouteNumbers();
  UserLocation? get currentUserLocation => _currentUserLocation;
  bool get isLoadingNearby => _isLoadingNearby;
  List<TripPlan> get tripResults => _tripResults;
  bool get isLoading => _isLoading;
  bool get hasSearched => _hasSearched;
  AppLanguage get language => _language;
  bool get isGujarati => _language == AppLanguage.gu;

  int get activeDataVersion => _db.activeDataVersion;
  String get activeDataLabel => isGujarati ? _db.activeDataLabelGu : _db.activeDataLabel;
  String get activeLastUpdated => _db.activeLastUpdated;
  bool get isUsingOtaData => _db.isUsingOtaData;
  int get totalRoutesCount => _db.routesCount;
  bool get isCheckingOtaUpdate => _isCheckingOtaUpdate;

  String? get otaUpdateBanner {
    final v = _otaJustUpdatedVersion;
    if (v == null) return null;
    final count = _allStops.length;
    return isGujarati
        ? 'નવા રૂટ ડેટા v$v અપડેટ થયા ($count સ્ટોપ)'
        : 'Updated to latest route data v$v ($count stops)';
  }

  String? get otaLastCheckNotice {
    final status = _lastManualOtaStatus;
    if (status == null) return null;
    switch (status) {
      case OtaSyncStatus.updated:
        final count = _allStops.length;
        return isGujarati
            ? 'અપડેટ થયું: v${_db.activeDataVersion} ($count સ્ટોપ)'
            : 'Updated to v${_db.activeDataVersion} ($count stops)';
      case OtaSyncStatus.upToDate:
      case OtaSyncStatus.cooldownSkipped:
        return isGujarati
            ? 'ડેટા પહેલેથી જ અપ-ટૂ-ડેટ છે (v${_db.activeDataVersion})'
            : 'Routes are up to date (v${_db.activeDataVersion})';
      case OtaSyncStatus.notConfigured:
        return isGujarati
            ? 'ઑફલાઇન બંડલ ડેટા સક્રિય છે (v${_db.activeDataVersion})'
            : 'Using bundled offline data (v${_db.activeDataVersion})';
      case OtaSyncStatus.incompatibleAppBuild:
        return isGujarati
            ? 'નવા ડેટા માટે Play Store માંથી એપ અપડેટ કરો'
            : 'Update app from Play Store for latest route format';
      case OtaSyncStatus.failed:
        return isGujarati
            ? 'અપડેટ તપાસી શકાયું નથી (ઇન્ટરનેટ ચકાસો)'
            : 'Could not check updates (check internet connection)';
    }
  }

  void dismissOtaBanner() {
    _otaJustUpdatedVersion = null;
    notifyListeners();
  }

  void toggleLanguage() {
    setLanguage(_language == AppLanguage.en ? AppLanguage.gu : AppLanguage.en);
  }

  void setLanguage(AppLanguage lang) {
    _hasExplicitLanguageChoice = true;
    _language = lang;
    AppTranslations.currentLanguage = _language;
    notifyListeners();
    unawaited(_persistLanguage(lang));
  }

  Future<void> _persistLanguage(AppLanguage lang) async {
    try {
      await _saveLanguage(lang.name);
    } catch (e) {
      debugPrint('Failed to persist language preference: $e');
    }
  }

  Future<void> _restoreSavedLanguage() async {
    try {
      final savedCode = await _loadSavedLanguage();
      if (_hasExplicitLanguageChoice || savedCode == null) return;
      final restored = savedCode == AppLanguage.gu.name
          ? AppLanguage.gu
          : (savedCode == AppLanguage.en.name ? AppLanguage.en : null);
      if (restored != null) {
        _language = restored;
        AppTranslations.currentLanguage = restored;
      }
    } catch (e) {
      debugPrint('Failed to restore language preference: $e');
    }
  }

  Future<void> initialize() async {
    _isLoading = true;
    notifyListeners();

    try {
      await _restoreSavedLanguage();
      await _db.loadFullDataset(otaService: _otaService);
      _allStops = await _db.getAllStops();
      _recentSearches = await _db.getRecentSearches();
      _favoriteTrips = await _db.getFavoriteTrips();
    } catch (e) {
      debugPrint('Initialization error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }

    // Silent non-blocking OTA check after offline UI is ready
    if (_otaService.manifestUrl.trim().isNotEmpty) {
      unawaited(checkForOtaUpdates(force: false));
    }
  }

  /// Checks CDN manifest & silently applies new stops/routes Over-The-Air.
  Future<OtaSyncStatus> checkForOtaUpdates({bool force = true}) async {
    if (_isCheckingOtaUpdate) return OtaSyncStatus.cooldownSkipped;
    _isCheckingOtaUpdate = true;
    if (force) {
      _lastManualOtaStatus = null;
      notifyListeners();
    }

    try {
      final result = await _otaService.checkAndSync(force: force);
      if (result.didUpdate && result.metadata != null) {
        _db.applyOtaDataset(result.decodedDataset!, result.metadata!);
        _allStops = await _db.getAllStops();
        _otaJustUpdatedVersion = result.metadata!.activeVersion;
        if (force) {
          _lastManualOtaStatus = OtaSyncStatus.updated;
        }
        if (_fromStop != null && _toStop != null) {
          await searchRoutes();
        }
      } else if (force) {
        _lastManualOtaStatus = result.status;
      }
      return result.status;
    } catch (e) {
      debugPrint('OTA sync check error: $e');
      if (force) {
        _lastManualOtaStatus = OtaSyncStatus.failed;
      }
      return OtaSyncStatus.failed;
    } finally {
      _isCheckingOtaUpdate = false;
      notifyListeners();
    }
  }

  // FAVORITES MANAGEMENT
  Future<void> loadFavorites() async {
    _favoriteTrips = await _db.getFavoriteTrips();
    notifyListeners();
  }

  bool isCurrentFavorite(StopModel? from, StopModel? to) {
    if (from == null || to == null) return false;
    return _favoriteTrips.any((f) => f.fromStop.id == from.id && f.toStop.id == to.id);
  }

  Future<void> toggleFavorite(StopModel from, StopModel to, {String? customLabel}) async {
    final existingIdx = _favoriteTrips.indexWhere(
        (f) => f.fromStop.id == from.id && f.toStop.id == to.id);

    if (existingIdx != -1) {
      final existingId = _favoriteTrips[existingIdx].id;
      await _db.deleteFavoriteTrip(existingId);
    } else {
      final fav = FavoriteTrip(
        id: 'fav_${from.id}_${to.id}',
        label: (customLabel != null && customLabel.trim().isNotEmpty)
            ? customLabel.trim()
            : '${from.name} ➔ ${to.name}',
        fromStop: from,
        toStop: to,
        timestamp: DateTime.now().millisecondsSinceEpoch,
      );
      await _db.saveFavoriteTrip(fav);
    }
    _favoriteTrips = await _db.getFavoriteTrips();
    notifyListeners();
  }

  Future<void> removeFavorite(String id) async {
    await _db.deleteFavoriteTrip(id);
    _favoriteTrips = await _db.getFavoriteTrips();
    notifyListeners();
  }

  void selectFavorite(FavoriteTrip fav) {
    _fromStop = fav.fromStop;
    _toStop = fav.toStop;
    searchRoutes();
  }

  // NEAR ME SPATIAL SEARCH
  Future<void> fetchNearbyStops({
    UserLocation? manualLocation,
    TransitType filter = TransitType.all,
    bool forceRefreshLocation = false,
  }) async {
    _isLoadingNearby = true;
    notifyListeners();

    try {
      UserLocation? location = manualLocation;
      if (location == null && !forceRefreshLocation) {
        location = _currentUserLocation;
      }
      location ??= await (_locationService ?? LocationService.instance)
          .getCurrentLocation();
      _currentUserLocation = location;

      if (location != null) {
        _nearbyStops = await _db.findNearbyStops(
          latitude: location.latitude,
          longitude: location.longitude,
          transitType: filter,
          maxRadiusMeters: 3000,
          limit: 25,
        );
      } else {
        _nearbyStops = [];
      }
    } catch (e) {
      debugPrint('Error finding nearby stops: $e');
      _nearbyStops = [];
    } finally {
      _isLoadingNearby = false;
      notifyListeners();
    }
  }

  void setFromStop(StopModel? stop) {
    _fromStop = stop;
    _hasSearched = false;
    _nearbyDirectSuggestion = null;
    notifyListeners();
  }

  void setToStop(StopModel? stop) {
    _toStop = stop;
    _hasSearched = false;
    _nearbyDirectSuggestion = null;
    notifyListeners();
  }

  void swapStops() {
    final temp = _fromStop;
    _fromStop = _toStop;
    _toStop = temp;
    _hasSearched = false;
    _nearbyDirectSuggestion = null;
    notifyListeners();
  }

  Future<void> switchToNearbyDirectStop(StopModel newOrigin) async {
    _fromStop = newOrigin;
    _nearbyDirectSuggestion = null;
    await searchRoutes();
  }

  void setTransitType(TransitType type) {
    _selectedTransitType = type;
    if (_fromStop != null && _toStop != null) {
      searchRoutes();
    } else {
      notifyListeners();
    }
  }

  Future<void> searchRoutes() async {
    if (_fromStop == null || _toStop == null) return;
    if (_fromStop!.id == _toStop!.id) return;

    _isLoading = true;
    _hasSearched = true;
    notifyListeners();

    // Yield to the event loop so Flutter immediately paints the loading indicator and button ripple
    await Future.delayed(Duration.zero);

    try {
      _tripResults = await _db.findTripPlans(
        origin: _fromStop!,
        destination: _toStop!,
        transitFilter: _selectedTransitType,
      );

      // Intelligent fallback: if selected mode filter found 0 routes (e.g. user selected Metro filter but picked BRTS stop),
      // fallback to all transit so user ALWAYS gets valid routes!
      if (_tripResults.isEmpty && _selectedTransitType != TransitType.all) {
        _tripResults = await _db.findTripPlans(
          origin: _fromStop!,
          destination: _toStop!,
          transitFilter: TransitType.all,
        );
      }

      // Proactive Smart Alternative: If selected origin has NO direct routes,
      // search for adjacent sister/hub stops within walking distance that offer direct bus routes!
      if (_tripResults.isNotEmpty && !_tripResults.any((p) => p.isDirect)) {
        _nearbyDirectSuggestion = await _db.findNearbyDirectSuggestion(
          origin: _fromStop!,
          destination: _toStop!,
          currentPlans: _tripResults,
          transitFilter: _selectedTransitType,
        );
      } else {
        _nearbyDirectSuggestion = null;
      }

      // Save into recent searches
      await _db.saveRecentSearch(_fromStop!.id, _toStop!.id);
      _recentSearches = await _db.getRecentSearches();
    } catch (e) {
      debugPrint('Error searching routes: $e');
      _tripResults = [];
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  void selectRecentSearch(StopModel from, StopModel to) {
    _fromStop = from;
    _toStop = to;
    searchRoutes();
  }

  Future<void> clearRecentSearches() async {
    await _db.clearRecentSearches();
    _recentSearches = [];
    notifyListeners();
  }
}
