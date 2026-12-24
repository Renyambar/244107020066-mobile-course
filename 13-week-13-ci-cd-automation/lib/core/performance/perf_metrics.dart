import 'package:flutter/foundation.dart';

/// Pelacak metrik performa ringan untuk memverifikasi optimasi (bukan placebo).
class PerfMetricsTracker extends ChangeNotifier {
  final Map<String, int> _rebuildCounts = <String, int>{};
  int _cacheHits = 0;
  int _cacheMisses = 0;
  int _networkRetries = 0;
  double? _lastFrameBuildMs;

  Map<String, int> get rebuildCounts => Map.unmodifiable(_rebuildCounts);
  int get cacheHits => _cacheHits;
  int get cacheMisses => _cacheMisses;
  int get networkRetries => _networkRetries;
  double? get lastFrameBuildMs => _lastFrameBuildMs;

  void recordRebuild(String widgetName) {
    _rebuildCounts[widgetName] = (_rebuildCounts[widgetName] ?? 0) + 1;
  }

  void recordCacheHit() {
    _cacheHits++;
    notifyListeners();
  }

  void recordCacheMiss() {
    _cacheMisses++;
    notifyListeners();
  }

  void recordRetry() {
    _networkRetries++;
    notifyListeners();
  }

  void recordFrameBuildMs(double ms) {
    _lastFrameBuildMs = ms;
    notifyListeners();
  }

  int countFor(String widgetName) => _rebuildCounts[widgetName] ?? 0;

  void reset() {
    _rebuildCounts.clear();
    _cacheHits = 0;
    _cacheMisses = 0;
    _networkRetries = 0;
    _lastFrameBuildMs = null;
    notifyListeners();
  }
}
