import '../../../core/errors/app_exception.dart';
import '../../stations/data/station_models.dart';
import '../data/air_quality_models.dart';

class AirQualityState {
  const AirQualityState({
    required this.activeStation,
    this.snapshot,
    this.isLoading = false,
    this.isRefreshing = false,
    this.isFromCache = false,
    this.error,
    this.hasToken = true,
  });

  final SavedStation activeStation;
  final AirQualitySnapshot? snapshot;
  final bool isLoading;
  final bool isRefreshing;
  final bool isFromCache;
  final AppException? error;
  final bool hasToken;

  bool get isOffline =>
      error?.type == AppErrorType.networkUnavailable ||
      error?.type == AppErrorType.timeout;

  bool get isStale => snapshot?.isStale ?? false;

  AirQualityState copyWith({
    SavedStation? activeStation,
    AirQualitySnapshot? snapshot,
    bool clearSnapshot = false,
    bool? isLoading,
    bool? isRefreshing,
    bool? isFromCache,
    AppException? error,
    bool clearError = false,
    bool? hasToken,
  }) {
    return AirQualityState(
      activeStation: activeStation ?? this.activeStation,
      snapshot: clearSnapshot ? null : (snapshot ?? this.snapshot),
      isLoading: isLoading ?? this.isLoading,
      isRefreshing: isRefreshing ?? this.isRefreshing,
      isFromCache: isFromCache ?? this.isFromCache,
      error: clearError ? null : (error ?? this.error),
      hasToken: hasToken ?? this.hasToken,
    );
  }
}
