import 'dart:convert';

import 'package:injectable/injectable.dart';
import 'package:medi_connect/core/network/supabase_service.dart';
import 'package:medi_connect/core/services/app_logger.dart';
import 'package:medi_connect/core/services/secure_storage_service.dart';
import 'package:medi_connect/features/common/dashboard/domain/entities/pharmacy_item_entity.dart';

/// A computed pharmacy stock update for one prescribed medicine.
class MedicineStockDeduction {
  final String pharmacyItemId;
  final int newStock;

  const MedicineStockDeduction({
    required this.pharmacyItemId,
    required this.newStock,
  });
}

/// Persists consultation EMR records and computes pharmacy stock updates.
/// Extracted from presentation widgets so that data access and business
/// calculations live outside the widget layer.
@lazySingleton
class EmrSubmissionService {
  final SupabaseService _supabaseService;
  final SecureStorageService _secureStorage;

  EmrSubmissionService(this._supabaseService, this._secureStorage);

  /// Inserts the EMR record into Supabase and mirrors it in local storage.
  ///
  /// Returns `true` when the remote insert succeeded. When `false`, only the
  /// local mirror was written and the record still needs to be synced later.
  Future<bool> submitEmrRecord(Map<String, dynamic> emrRecordData) async {
    var savedToSupabase = false;
    try {
      await _supabaseService.client.from('emr_records').insert(emrRecordData);
      savedToSupabase = true;
    } catch (e, stackTrace) {
      AppLogger.error('EMR remote insert failed', e, stackTrace);
    }

    try {
      final localDataStr = await _secureStorage.read('emr_records');
      var list = <dynamic>[];
      if (localDataStr != null) {
        list = jsonDecode(localDataStr) as List<dynamic>;
      }
      final localRecord = Map<String, dynamic>.from(emrRecordData);
      localRecord['id'] ??= DateTime.now().millisecondsSinceEpoch.toString();
      list.add(localRecord);
      await _secureStorage.write('emr_records', jsonEncode(list));
    } catch (e, stackTrace) {
      AppLogger.error('Local EMR storage write failed', e, stackTrace);
    }

    return savedToSupabase;
  }

  /// Computes pharmacy stock deductions for prescribed medicines.
  ///
  /// Frequency is either a single number or a dash-separated list such as
  /// '1-0-1-0' (doses per day). Ten units are assumed per strip.
  List<MedicineStockDeduction> computeStockDeductions(
    List<Map<String, String>> medicines,
    List<PharmacyItemEntity> pharmacyItems,
  ) {
    final deductions = <MedicineStockDeduction>[];
    for (final med in medicines) {
      final name = (med['name'] ?? '').toLowerCase();
      if (name.isEmpty) continue;
      final match = pharmacyItems.firstWhere(
        (item) => item.name.toLowerCase() == name,
        orElse: () => PharmacyItemEntity(
          id: '',
          name: '',
          stock: 0,
          category: '',
          status: '',
        ),
      );
      if (match.id.isEmpty || match.stock <= 0) continue;

      final days = int.tryParse(med['days'] ?? '7') ?? 7;
      final freqStr = med['frequency'] ?? '';
      var dailyCount = 0.0;
      if (freqStr.contains('-')) {
        final parts = freqStr.split('-');
        var sum = 0.0;
        for (final part in parts) {
          sum += double.tryParse(part.trim()) ?? 0.0;
        }
        dailyCount = sum;
      } else {
        dailyCount = double.tryParse(freqStr) ?? 1.0;
      }
      final stripsToDeduct = (dailyCount * days / 10.0)
          .ceil()
          .clamp(1, 999);
      final newStock = (match.stock - stripsToDeduct).clamp(0, 999999);
      deductions.add(
        MedicineStockDeduction(pharmacyItemId: match.id, newStock: newStock),
      );
    }
    return deductions;
  }
}
