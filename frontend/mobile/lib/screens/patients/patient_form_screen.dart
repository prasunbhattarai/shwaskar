import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';

import '../../app_controller.dart';
import '../../data/api_client.dart';
import '../../data/patient.dart';
import '../../format.dart';
import '../../l10n/strings.dart';
import '../../theme/app_palette.dart';
import '../../theme/app_theme.dart';
import '../../widgets/app_card.dart';
import '../../widgets/inputs.dart';
import '../../widgets/top_controls.dart';
import '../../widgets/nav_buttons.dart';

class PatientFormScreen extends StatefulWidget {
  const PatientFormScreen({super.key, this.patientId, this.initialName});

  final String? patientId;
  final String? initialName;

  @override
  State<PatientFormScreen> createState() => _PatientFormScreenState();
}

class _PatientFormScreenState extends State<PatientFormScreen> {
  static const _maxAge = 120;

  final _name = TextEditingController();
  final _village = TextEditingController();
  final _villageFocus = FocusNode();
  final _phone = TextEditingController();

  bool _loaded = false;
  bool _missing = false;
  bool _saving = false;
  bool _showErrors = false;

  Patient? _original;
  final _newId = newId();
  String? _loadError;

  DateTime? _dateOfBirth;
  bool _approximate = false;
  int _age = 40;
  Sex? _sex;

  @override
  void initState() {
    super.initState();
    _name.text = widget.initialName ?? '';
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_loaded) return;
    _loaded = true;
    if (widget.patientId != null) _load();
  }

  Future<void> _load() async {
    final app = AppScope.of(context);
    setState(() => _loadError = null);
    try {
      final original = await app.patients.get(widget.patientId!);
      if (!mounted) return;
      setState(() {
        _original = original;
        _name.text = original.fullName;
        _village.text = original.village;
        _phone.text = original.phone ?? '';
        _sex = original.sex;
        _approximate = original.dobApproximate;
        _dateOfBirth = original.dateOfBirth;
        _age = ageInYears(original.dateOfBirth);
      });
    } on ApiUnreachableException {
      if (mounted) setState(() => _loadError = app.strings.errUnreachable);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _missing = e.statusCode == 404;
        _loadError = e.message;
      });
    }
  }

  @override
  void dispose() {
    _name.dispose();
    _village.dispose();
    _villageFocus.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<List<String>> _villagesLike(String typed) async {
    final query = typed.trim().toLowerCase();
    if (query.length < 2) return const [];
    final patients = AppScope.of(context).patients;
    await Future<void>.delayed(const Duration(milliseconds: 300));
    if (!mounted || _village.text.trim().toLowerCase() != query) {
      return const [];
    }
    try {
      final page = await patients.list(search: query);
      final villages = {
        for (final patient in page.patients)
          if (patient.village.toLowerCase().contains(query) &&
              patient.village.toLowerCase() != query)
            patient.village,
      };
      return villages.toList()..sort();
    } on ApiException {
      return const [];
    } on ApiUnreachableException {
      return const [];
    }
  }

  void _refreshErrors(String _) {
    if (_showErrors) setState(() {});
  }

  DateTime? get _birthDate {
    if (!_approximate) return _dateOfBirth;
    final original = _original;
    if (original != null &&
        original.dobApproximate &&
        ageInYears(original.dateOfBirth) == _age) {
      return original.dateOfBirth;
    }
    final now = DateTime.now();
    return DateTime(now.year - _age, now.month, now.day);
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: _dateOfBirth ?? DateTime(now.year - 40),
      firstDate: DateTime(now.year - _maxAge),
      lastDate: now,
    );
    if (picked != null) setState(() => _dateOfBirth = picked);
  }

  Future<void> _save() async {
    final name = _name.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final village = _village.text.trim().replaceAll(RegExp(r'\s+'), ' ');
    final birthDate = _birthDate;
    final sex = _sex;
    if (name.isEmpty || village.isEmpty || birthDate == null || sex == null) {
      setState(() => _showErrors = true);
      return;
    }

    final app = AppScope.of(context);
    final s = app.strings;
    final phone = _phone.text.trim();
    final original = _original;
    final patient = Patient(
      id: original?.id ?? _newId,
      fullName: name,
      dateOfBirth: birthDate,
      dobApproximate: _approximate,
      sex: sex,
      village: village,
      phone: phone.isEmpty ? null : phone,
      heightCm: original?.heightCm,
      createdAt: original?.createdAt ?? DateTime.now(),
      version: original?.version ?? 0,
    );

    setState(() => _saving = true);
    try {
      final similar = await _findSimilar(patient);
      if (!mounted) return;
      if (similar != null) {
        final openExisting = await _askAboutDuplicate(similar);
        if (!mounted || openExisting == null) return;
        if (openExisting) {
          context.pushReplacement('/patients/${similar.id}');
          return;
        }
      }
      if (original == null) {
        await app.patients.create(patient);
      } else {
        await app.patients.update(patient);
      }
      if (!mounted) return;
      showMessage(context, s.patientSaved);
      if (original == null) {
        context.pushReplacement('/patients/${patient.id}');
      } else if (context.canPop()) {
        context.pop();
      } else {
        context.go('/patients/${patient.id}');
      }
    } on ApiUnreachableException {
      if (mounted) showMessage(context, s.notSaved);
    } on ApiException catch (e) {
      if (!mounted) return;
      if (e.code == 'VERSION_CONFLICT') {
        await _askToLoadLatest();
      } else if (e.code == 'PATIENT_DELETED') {
        showMessage(context, s.deletedElsewhere);
        context.go('/patients');
      } else {
        showMessage(context, e.message);
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<Patient?> _findSimilar(Patient patient) async {
    final page = await AppScope.of(context).patients
        .list(search: patient.fullName);
    return page.patients
        .where(
          (other) =>
              other.id != patient.id &&
              other.fullName.toLowerCase() == patient.fullName.toLowerCase() &&
              other.village.toLowerCase() == patient.village.toLowerCase() &&
              ageInYears(other.dateOfBirth) == ageInYears(patient.dateOfBirth),
        )
        .firstOrNull;
  }

  Future<void> _askToLoadLatest() async {
    final s = AppScope.of(context).strings;
    final load = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(s.changedElsewhereTitle),
        content: Text(s.changedElsewhereBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(s.cancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(s.loadLatest),
          ),
        ],
      ),
    );
    if (load == true && mounted) await _load();
  }

  Future<bool?> _askAboutDuplicate(Patient existing) {
    final s = AppScope.of(context).strings;
    return showModalBottomSheet<bool>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(s.similarPatientExists, style: theme.textTheme.titleLarge),
                const SizedBox(height: 16),
                Row(
                  children: [
                    InitialsAvatar(name: existing.fullName),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            existing.fullName,
                            style: theme.textTheme.titleMedium,
                          ),
                          Text(
                            '${s.ageOf(existing)} · ${existing.village}',
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.pop(context, true),
                  child: Text(s.openThatPatient),
                ),
                const SizedBox(height: 8),
                OutlinedButton(
                  onPressed: () => Navigator.pop(context, false),
                  child: Text(s.continueAnyway),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppScope.of(context).strings;
    final editing = widget.patientId != null;

    return Scaffold(
      appBar: AppBar(
        leading: const AppBackButton(),
        title: Text(editing ? s.editPatient : s.newPatient),
        actions: const [ConnectionChip(compact: true), SizedBox(width: 16)],
      ),
      body: SafeArea(
        child: _missing
            ? EmptyState(
                icon: Icons.person_off_outlined,
                message: s.patientNotFound,
              )
            : editing && _original == null
            ? _loadError == null
                  ? const Center(child: CircularProgressIndicator())
                  : EmptyState(
                      icon: Icons.cloud_off_rounded,
                      message: _loadError!,
                      actionLabel: s.retry,
                      onAction: _load,
                    )
            : SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: AppCard(
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 20),
                        child: _fields(s),
                      ),
                    ),
                  ),
                ),
              ),
      ),
      bottomNavigationBar: _missing || (editing && _original == null)
          ? null
          : Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(context).bottom,
              ),
              child: SafeArea(
                minimum: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: Center(
                  heightFactor: 1,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 560),
                    child: SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: _saving ? null : _save,
                        child: Text(s.save),
                      ),
                    ),
                  ),
                ),
              ),
            ),
    );
  }

  Widget _fields(S s) {
    final theme = Theme.of(context);
    final p = context.palette;
    String? requiredIf(bool missing) =>
        _showErrors && missing ? s.requiredField : null;

    Widget label(String text) => Padding(
      padding: const EdgeInsets.only(top: 18, bottom: 6),
      child: Text(text, style: theme.textTheme.labelMedium),
    );

    Widget error(String? message) => message == null
        ? const SizedBox.shrink()
        : Padding(
            padding: const EdgeInsets.only(top: 8),
            child: IconLabel(
              icon: Icons.warning_amber_rounded,
              label: message,
              iconColor: p.error,
              textColor: p.error,
            ),
          );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        label(s.fullName),
        TextField(
          controller: _name,
          onChanged: _refreshErrors,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.next,
          decoration: InputDecoration(
            errorText: requiredIf(_name.text.trim().isEmpty),
          ),
        ),

        label(_approximate ? s.age : s.dateOfBirth),
        if (_approximate)
          NumberStepper(
            value: _age,
            max: _maxAge,
            label: s.ageYears(_age),
            onChanged: (age) => setState(() => _age = age),
          )
        else ...[
          _DateField(
            text: _dateOfBirth == null ? null : formatDate(_dateOfBirth!),
            placeholder: s.selectDate,
            onTap: _pickDate,
          ),
          error(requiredIf(_dateOfBirth == null)),
        ],
        SwitchListTile(
          value: _approximate,
          onChanged: (value) => setState(() => _approximate = value),
          title: Text(s.ageIsApproximate, style: theme.textTheme.bodyLarge),
          contentPadding: EdgeInsets.zero,
        ),

        label(s.sex),
        Row(
          children: [
            for (final (i, (sex, icon)) in const [
              (Sex.female, Icons.female_rounded),
              (Sex.male, Icons.male_rounded),
              (Sex.other, Icons.person_outline_rounded),
            ].indexed) ...[
              if (i > 0) const SizedBox(width: 12),
              Expanded(
                child: _ChoiceCard(
                  icon: icon,
                  label: s.sexLabel(sex),
                  selected: _sex == sex,
                  onTap: () => setState(() => _sex = sex),
                ),
              ),
            ],
          ],
        ),
        error(requiredIf(_sex == null)),

        label(s.villageOrWard),
        Autocomplete<String>(
          textEditingController: _village,
          focusNode: _villageFocus,
          optionsBuilder: (value) => _villagesLike(value.text),
          fieldViewBuilder: (context, controller, focusNode, onSubmitted) =>
              TextField(
                controller: controller,
                onChanged: _refreshErrors,
                focusNode: focusNode,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                decoration: InputDecoration(
                  errorText: requiredIf(controller.text.trim().isEmpty),
                ),
              ),
        ),

        label(s.phoneOptional),
        TextField(
          controller: _phone,
          keyboardType: TextInputType.phone,
          textInputAction: TextInputAction.done,
          inputFormatters: [
            FilteringTextInputFormatter.allow(RegExp(r'[0-9+ ]')),
          ],
        ),
      ],
    );
  }
}

class _DateField extends StatelessWidget {
  const _DateField({
    required this.text,
    required this.placeholder,
    required this.onTap,
  });

  final String? text;
  final String placeholder;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const radius = BorderRadius.all(Radius.circular(AppLayout.controlRadius));
    return Material(
      color: p.surface,
      shape: RoundedRectangleBorder(
        borderRadius: radius,
        side: BorderSide(color: p.borderInput),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: AppLayout.touchTarget),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    text ?? placeholder,
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                      color: text == null ? p.textSecondary : p.text,
                    ),
                  ),
                ),
                Icon(Icons.calendar_today_outlined, color: p.textSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  const _ChoiceCard({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final p = context.palette;
    const radius = BorderRadius.all(Radius.circular(AppLayout.controlRadius));
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      excludeSemantics: true,
      child: Material(
        color: selected ? p.primaryTint1 : p.surface,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? p.primary : p.cardBorder,
            width: selected ? 2 : 1,
          ),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
            child: Column(
              children: [
                Icon(
                  selected ? Icons.check_circle_rounded : icon,
                  size: 28,
                  color: selected ? p.primary : p.textSecondary,
                ),
                const SizedBox(height: 8),
                Text(
                  label,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelMedium,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
