import '../data/station_models.dart';

class StationsState {
  const StationsState({
    required this.stations,
    required this.activeStationId,
    this.searchResults = const [],
    this.isSearching = false,
    this.searchError,
    this.isAdding = false,
  });

  final List<SavedStation> stations;
  final String activeStationId;
  final List<StationSearchResult> searchResults;
  final bool isSearching;
  final String? searchError;
  final bool isAdding;

  SavedStation get activeStation => stations.firstWhere(
    (s) => s.id == activeStationId,
    orElse: () =>
        stations.isNotEmpty ? stations.first : SavedStation.defaultKragujevac(),
  );

  SavedStation get defaultStation => stations.firstWhere(
    (s) => s.isDefault,
    orElse: () =>
        stations.isNotEmpty ? stations.first : SavedStation.defaultKragujevac(),
  );

  StationsState copyWith({
    List<SavedStation>? stations,
    String? activeStationId,
    List<StationSearchResult>? searchResults,
    bool? isSearching,
    String? searchError,
    bool clearSearchError = false,
    bool? isAdding,
  }) {
    return StationsState(
      stations: stations ?? this.stations,
      activeStationId: activeStationId ?? this.activeStationId,
      searchResults: searchResults ?? this.searchResults,
      isSearching: isSearching ?? this.isSearching,
      searchError: clearSearchError ? null : (searchError ?? this.searchError),
      isAdding: isAdding ?? this.isAdding,
    );
  }
}
