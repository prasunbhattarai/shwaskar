import 'package:flutter/foundation.dart';

import 'api_client.dart';
import 'patient.dart';

class PatientPage {
  const PatientPage(this.patients, this.total);

  final List<Patient> patients;
  final int total;
}

class PatientRepository extends ChangeNotifier {
  PatientRepository(this._api);

  final ApiClient _api;

  static const pageSize = 50;

  Future<PatientPage> list({String search = '', int page = 1}) async {
    final body = await _api.request(
      'GET',
      '/patients',
      query: {
        if (search.isNotEmpty) 'search': search,
        'page': '$page',
        'limit': '$pageSize',
      },
    );
    final data = body['data'] as Map<String, dynamic>;
    final meta = body['meta'] as Map<String, dynamic>;
    final pagination = meta['pagination'] as Map<String, dynamic>;
    return PatientPage([
      for (final item in data['patients'] as List<dynamic>)
        Patient.fromJson(item as Map<String, dynamic>),
    ], (pagination['totalRecords'] as num).toInt());
  }

  Future<Patient> get(String id) async =>
      Patient.fromJson(await _api.json('GET', '/patients/$id'));

  Future<void> create(Patient patient) async {
    await _api.json('POST', '/patients', body: patient.toJson());
    notifyListeners();
  }

  Future<void> update(Patient patient) async {
    await _api.json('PUT', '/patients/${patient.id}', body: patient.toJson());
    notifyListeners();
  }

  Future<void> delete(String id) async {
    try {
      await _api.request('DELETE', '/patients/$id');
    } on ApiException catch (e) {
      if (e.statusCode != 404) rethrow;
    }
    notifyListeners();
  }
}
