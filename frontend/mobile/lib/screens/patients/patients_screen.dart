import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app_controller.dart';
import '../../data/api_client.dart';
import '../../data/patient.dart';
import '../../data/patient_repository.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/layout.dart';
import '../../widgets/list_group.dart';
import '../../widgets/top_controls.dart';

class PatientsScreen extends StatefulWidget {
  const PatientsScreen({super.key});

  @override
  State<PatientsScreen> createState() => _PatientsScreenState();
}

class _PatientsScreenState extends State<PatientsScreen> {
  final _search = TextEditingController();
  PatientRepository? _repository;
  Timer? _typing;

  List<Patient>? _patients;
  int _total = 0;
  int _pages = 0;
  int _request = 0;
  bool _loading = false;
  String? _error;
  bool? _wasOnline;

  String get _query => _search.text.trim();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final app = AppScope.of(context);
    if (_repository == null) {
      _repository = app.patients..addListener(_reload);
      _reload();
    } else if (_wasOnline == false && app.online && _error != null) {
      _reload();
    }
    _wasOnline = app.online;
  }

  @override
  void dispose() {
    _typing?.cancel();
    _repository?.removeListener(_reload);
    _search.dispose();
    super.dispose();
  }

  Future<void> _reload() => _load(1);

  Future<void> _load(int page) async {
    final app = AppScope.of(context);
    final request = ++_request;
    setState(() {
      _loading = true;
      _error = null;
    });
    PatientPage? result;
    String? error;
    try {
      result = await app.patients.list(search: _query, page: page);
    } on ApiUnreachableException {
      error = app.strings.errUnreachable;
      unawaited(app.checkConnection());
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted || request != _request) return;
    setState(() {
      _loading = false;
      _error = error;
      if (result == null) return;
      final known = page == 1 ? const <Patient>[] : _patients!;
      final ids = {for (final patient in known) patient.id};
      _patients = [
        ...known,
        ...result.patients.where((patient) => !ids.contains(patient.id)),
      ];
      _total = result.total;
      _pages = page;
    });
  }

  void _onTyped(String _) {
    setState(() {});
    _typing?.cancel();
    _typing = Timer(const Duration(milliseconds: 300), _reload);
  }

  void _clear() {
    _search.clear();
    _typing?.cancel();
    _reload();
  }

  void _newPatient({String? name}) => context.push(
    Uri(
      path: '/patients/new',
      queryParameters: name == null ? null : {'name': name},
    ).toString(),
  );

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final p = context.palette;

    return Scaffold(
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _newPatient,
        icon: const Icon(Icons.person_add_alt_1_rounded),
        label: Text(s.newPatient),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: RefreshIndicator(
            onRefresh: _reload,
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                TabHeader(title: s.navPatients, description: s.patientsHint),
                const SizedBox(height: 12),
                TextField(
                  controller: _search,
                  onChanged: _onTyped,
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(
                        AppLayout.controlRadius,
                      ),
                      borderSide: BorderSide(color: p.cardBorder),
                    ),
                    hintText: s.searchPatientsHint,
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _query.isEmpty
                        ? null
                        : IconButton(
                            onPressed: _clear,
                            tooltip: s.clearSearch,
                            icon: const Icon(Icons.close_rounded),
                          ),
                  ),
                ),
                const SizedBox(height: 12),
                ..._results(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  List<Widget> _results() {
    final s = AppScope.of(context).strings;
    final patients = _patients;
    final error = _error;
    return [
      if (error != null) ...[
        StatusBanner(message: error),
        const SizedBox(height: 8),
        OutlinedButton(onPressed: _reload, child: Text(s.retry)),
        const SizedBox(height: 12),
      ],
      if (patients == null) ...[
        if (error == null)
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
      ] else if (patients.isEmpty) ...[
        if (error == null && !_loading)
          _query.isEmpty
              ? EmptyState(
                  icon: Icons.people_outline_rounded,
                  message: s.noPatientsYet,
                )
              : EmptyState(
                  icon: Icons.search_off_rounded,
                  message: s.noPatientFound,
                  actionLabel: s.newPatient,
                  onAction: () => _newPatient(name: _query),
                ),
      ] else ...[
        ListSection(
          label: _query.isEmpty ? s.allPatients : s.searchResults,
          count: _total,
          children: [
            for (final patient in patients)
              ListCard(
                onTap: () => context.push('/patients/${patient.id}'),
                leading: ListAvatar(name: patient.fullName),
                title: patient.fullName,
                subtitle:
                    '${s.sexShort(patient.sex)} · ${s.ageOf(patient)} · '
                    '${patient.village}',
                trailing: Icon(
                  Icons.chevron_right_rounded,
                  color: context.palette.textSecondary,
                ),
              ),
          ],
        ),
        if (_pages * PatientRepository.pageSize < _total) ...[
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: _loading ? null : () => _load(_pages + 1),
            child: Text(s.showMore),
          ),
        ],
      ],
    ];
  }
}
