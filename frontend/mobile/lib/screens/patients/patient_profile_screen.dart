import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';

import '../../app_controller.dart';
import '../../data/api_client.dart';
import '../../data/patient.dart';
import '../../data/patient_repository.dart';
import '../../format.dart';
import '../../theme/app_palette.dart';
import '../../widgets/app_card.dart';
import '../../widgets/list_group.dart';
import '../../widgets/nav_buttons.dart';
import '../../widgets/top_controls.dart';

class PatientProfileScreen extends StatefulWidget {
  const PatientProfileScreen({super.key, required this.patientId});

  final String patientId;

  @override
  State<PatientProfileScreen> createState() => _PatientProfileScreenState();
}

class _PatientProfileScreenState extends State<PatientProfileScreen> {
  PatientRepository? _repository;
  Patient? _patient;
  String? _error;
  bool _missing = false;
  bool _deleting = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_repository != null) return;
    _repository = AppScope.of(context).patients..addListener(_load);
    _load();
  }

  @override
  void dispose() {
    _repository?.removeListener(_load);
    super.dispose();
  }

  Future<void> _load() async {
    if (_deleting) return;
    final app = AppScope.of(context);
    setState(() => _error = null);
    Patient? patient;
    String? error;
    var missing = false;
    try {
      patient = await app.patients.get(widget.patientId);
    } on ApiUnreachableException {
      error = app.strings.errUnreachable;
      unawaited(app.checkConnection());
    } on ApiException catch (e) {
      missing = e.statusCode == 404;
      error = e.message;
    }
    if (!mounted) return;
    setState(() {
      _patient = missing ? null : patient ?? _patient;
      _missing = missing;
      _error = error;
    });
  }

  Future<void> _confirmDelete(Patient patient) async {
    final app = AppScope.of(context);
    final s = app.strings;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(Icons.delete_forever_rounded, color: context.palette.error),
        title: Text(s.deletePatientTitle(patient.fullName)),
        content: Text(s.deletePatientWarning),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: context.palette.error,
            ),
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.deletePatientConfirm),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted || _deleting) return;
    setState(() => _deleting = true);
    String? error;
    try {
      await app.patients.delete(patient.id);
    } on ApiUnreachableException {
      error = s.errUnreachable;
    } on ApiException catch (e) {
      error = e.message;
    }
    if (!mounted) return;
    setState(() => _deleting = false);
    showMessage(context, error ?? s.patientDeleted(patient.fullName));
    if (error == null) context.go('/patients');
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final patient = _patient;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(s.patient),
        actions: [
          if (patient != null) ...[
            IconButton(
              onPressed: _deleting
                  ? null
                  : () => context.push('/patients/${patient.id}/edit'),
              tooltip: s.editPatient,
              icon: const Icon(Icons.edit_outlined),
            ),
            IconButton(
              onPressed: _deleting ? null : () => _confirmDelete(patient),
              tooltip: s.deletePatient,
              icon: Icon(
                Icons.delete_outline_rounded,
                color: context.palette.error,
              ),
            ),
          ],
          const ConnectionChip(compact: true),
          const SizedBox(width: 16),
        ],
      ),
      body: SafeArea(child: _body(patient)),
    );
  }

  Widget _body(Patient? patient) {
    final s = AppScope.of(context).strings;
    final error = _error;
    if (_missing) {
      return EmptyState(
        icon: Icons.person_off_outlined,
        message: s.patientNotFound,
      );
    }
    if (patient == null) {
      return error == null
          ? const Center(child: CircularProgressIndicator())
          : EmptyState(
              icon: Icons.cloud_off_rounded,
              message: error,
              actionLabel: s.retry,
              onAction: _load,
            );
    }
    final text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        for (final child in [
          if (error != null) StatusBanner(message: error),
          AppCard(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  InitialsAvatar(name: patient.fullName, size: 64),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(patient.fullName, style: text.titleLarge),
                        Text(
                          '${s.ageOf(patient)} · ${s.sexLabel(patient.sex)}',
                          style: text.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
          ListSection(
            children: [
              ListCard(
                leading: const IconDisc(icon: Icons.cake_outlined),
                title: formatDate(patient.dateOfBirth),
                subtitle: patient.dobApproximate
                    ? '${s.dateOfBirth} · ${s.estimatedFromAge}'
                    : s.dateOfBirth,
              ),
              ListCard(
                leading: const IconDisc(icon: Icons.place_outlined),
                title: patient.village,
                subtitle: s.villageOrWard,
              ),
              ListCard(
                leading: const IconDisc(icon: Icons.phone_outlined),
                title: patient.phone ?? s.noPhone,
                subtitle: s.phone,
              ),
              ListCard(
                leading: const IconDisc(icon: Icons.person_add_alt_1_outlined),
                title: formatDate(patient.createdAt),
                subtitle: s.registered,
              ),
            ],
          ),
        ])
          Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: child,
              ),
            ),
          ),
      ],
    );
  }
}
