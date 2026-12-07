import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';

import '../data/app_database.dart';
import '../models/body_weight_entry.dart';

class BodyWeightTracker extends ChangeNotifier {
  final List<BodyWeightEntry> _entries = [];

  List<BodyWeightEntry> get entries => List.unmodifiable(_entries);

  BodyWeightEntry? get latestEntry =>
      _entries.isEmpty ? null : _entries.last;

  Future<void> restore() async {
    final storedEntries =
        await (appDatabase.select(appDatabase.storedBodyWeights)
              ..orderBy([
                (row) => OrderingTerm.asc(row.recordedAt),
                (row) => OrderingTerm.asc(row.id),
              ]))
            .get();

    _entries
      ..clear()
      ..addAll(
        storedEntries.map(
          (entry) => BodyWeightEntry(
            recordedAt: entry.recordedAt,
            weightKg: entry.weightKg,
          ),
        ),
      );
    notifyListeners();
  }

  Future<void> addEntry({required double weightKg, DateTime? recordedAt}) async {
    if (!weightKg.isFinite || weightKg <= 0) {
      throw ArgumentError.value(
        weightKg,
        'weightKg',
        'Body weight must be a positive finite number.',
      );
    }

    final entry = BodyWeightEntry(
      recordedAt: recordedAt ?? DateTime.now(),
      weightKg: weightKg,
    );
    _entries
      ..add(entry)
      ..sort((a, b) => a.recordedAt.compareTo(b.recordedAt));

    try {
      await appDatabase.into(appDatabase.storedBodyWeights).insert(
        StoredBodyWeightsCompanion.insert(
          recordedAt: entry.recordedAt,
          weightKg: entry.weightKg,
        ),
      );
    } catch (_) {
      _entries.remove(entry);
      rethrow;
    }

    notifyListeners();
  }
}

final bodyWeightTracker = BodyWeightTracker();
