import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Semantic feedback events designed so optional soft audio cues can later
/// hook into the exact same triggers without modifying screen widgets.
enum FeedbackCue { selection, softTap, success, breathingPhase }

typedef HapticInvoker = Future<void> Function();

class HapticsService {
  HapticsService._({
    HapticInvoker? selectionInvoker,
    HapticInvoker? lightInvoker,
    HapticInvoker? mediumInvoker,
  }) : _selectionInvoker = selectionInvoker ?? HapticFeedback.selectionClick,
       _lightInvoker = lightInvoker ?? HapticFeedback.lightImpact,
       _mediumInvoker = mediumInvoker ?? HapticFeedback.mediumImpact;

  @visibleForTesting
  factory HapticsService.forTest({
    bool initialEnabled = true,
    HapticInvoker? selectionInvoker,
    HapticInvoker? lightInvoker,
    HapticInvoker? mediumInvoker,
  }) {
    final service = HapticsService._(
      selectionInvoker: selectionInvoker,
      lightInvoker: lightInvoker,
      mediumInvoker: mediumInvoker,
    );
    service._enabled = initialEnabled;
    service._loaded = true;
    return service;
  }

  static final HapticsService instance = HapticsService._();

  static const String prefEnabledKey = 'volver_a_mi_haptics_enabled';

  final HapticInvoker _selectionInvoker;
  final HapticInvoker _lightInvoker;
  final HapticInvoker _mediumInvoker;

  bool _enabled = true;
  bool _loaded = false;

  bool get isEnabled => _enabled;

  Future<bool> load() async {
    if (_loaded) return _enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      _enabled = prefs.getBool(prefEnabledKey) ?? true;
    } catch (_) {
      _enabled = true;
    }
    _loaded = true;
    return _enabled;
  }

  Future<void> setEnabled(
    bool enabled, {
    bool persist = true,
    bool emitFeedback = true,
  }) async {
    _enabled = enabled;
    _loaded = true;

    if (persist) {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool(prefEnabledKey, enabled);
      } catch (_) {
        // Keep preference in memory even if SharedPreferences is unavailable.
      }
    }

    if (enabled && emitFeedback) {
      await trigger(FeedbackCue.selection);
    }
  }

  Future<void> trigger(FeedbackCue cue) async {
    if (!_enabled) return;
    try {
      switch (cue) {
        case FeedbackCue.selection:
          await _selectionInvoker();
        case FeedbackCue.softTap:
        case FeedbackCue.breathingPhase:
          await _lightInvoker();
        case FeedbackCue.success:
          await _mediumInvoker();
      }
    } catch (_) {
      // Ignore haptics errors on unsupported platforms (e.g. Web/desktop).
    }
  }

  Future<void> selectionClick() => trigger(FeedbackCue.selection);

  Future<void> lightImpact() => trigger(FeedbackCue.softTap);

  Future<void> mediumImpact() => trigger(FeedbackCue.success);

  Future<void> breathingPhasePulse() => trigger(FeedbackCue.breathingPhase);
}
