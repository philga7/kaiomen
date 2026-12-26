import 'package:kindling/core/services/analytics_service.dart';

/// [AnalyticsBackend] without Firebase. Records every call in order; each one
/// then throws [error] when it is set.
class FakeAnalyticsBackend implements AnalyticsBackend {
  FakeAnalyticsBackend({this.error});

  Object? error;

  /// `true` or `false` for a collection change, a name and its parameters for
  /// an event.
  final List<Object> calls = [];

  List<(String, Map<String, Object>)> get events =>
      calls.whereType<(String, Map<String, Object>)>().toList();

  @override
  Future<void> setCollectionEnabled(bool enabled) async {
    calls.add(enabled);
    if (error case final error?) throw error;
  }

  @override
  Future<void> logEvent(String name, Map<String, Object> parameters) async {
    calls.add((name, parameters));
    if (error case final error?) throw error;
  }
}
