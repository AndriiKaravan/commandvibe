import 'dart:typed_data';

import 'package:commandvibe/core/api/api_client.dart';
import 'package:commandvibe/features/final/data/final_models.dart';

abstract interface class FinalRepository {
  Future<FinalData> load(String groupId);

  /// The JPEG collage of the most liked photos.
  Future<Uint8List> collage(String groupId);

  /// Organizer only.
  Future<HrReport> report(String groupId);

  Future<String> reportCsv(String groupId);
}

class ApiFinalRepository implements FinalRepository {
  ApiFinalRepository(this._api);

  final ApiClient _api;

  @override
  Future<FinalData> load(String groupId) async => FinalData.fromJson(
    await _api.get('/groups/$groupId/final') as Map<String, dynamic>,
  );

  @override
  Future<Uint8List> collage(String groupId) =>
      _api.getBytes('/groups/$groupId/final/collage');

  @override
  Future<HrReport> report(String groupId) async => HrReport.fromJson(
    await _api.get('/groups/$groupId/report') as Map<String, dynamic>,
  );

  @override
  Future<String> reportCsv(String groupId) =>
      _api.getText('/groups/$groupId/report.csv');
}
