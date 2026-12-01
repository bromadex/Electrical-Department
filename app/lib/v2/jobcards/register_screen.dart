import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../assets/asset_picker.dart';
import '../assets/models.dart';
import '../assets/repository.dart' show assetProvider;
import '../reference/reference_data.dart';
import '../requests/models.dart';
import '../requests/repository.dart';
import '../../services/session_controller.dart';
import '../theme/tokens.dart';
import '../ui/bits.dart';
import '../ui/format.dart';
import '../ui/forms.dart';
import '../ui/media.dart';
import '../ui/page.dart';
import '../ui/panels.dart';
import '../ui/status.dart';
import 'models.dart';
import 'repository.dart';

/// Stage 1: receive and register a job card, directly or from a request
/// another department submitted.
class RegisterJobCardScreen extends ConsumerWidget {
  const RegisterJobCardScreen({
    super.key,
    this.requestId,
    this.title,
    this.description,
    this.assetId,
    this.kind,
    this.projectId,
    this.siteId,
    this.editRef,
  });

  final String? requestId;

  /// Edit this job card's details (number or id) instead of registering.
  final String? editRef;

  /// Started from a project: the job card joins it, at its site.
  final String? projectId;
  final String? siteId;

  /// 'fault' or 'work' (planned work), from the ➕ sheet; the form asks
  /// when it is not given.
  final String? kind;

  /// Prefill for a new job card started elsewhere (a chat message, an
  /// equipment page).
  final String? title;
  final String? description;
  final String? assetId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final refData = ref.watch(referenceDataProvider);
    if (editRef case final edit?) {
      final job = ref.watch(jobCardProvider(edit));
      return AsyncView(
        value: refData,
        onRetry: () => ref.invalidate(referenceDataProvider),
        data: (data) => AsyncView(
          value: job,
          onRetry: () => ref.invalidate(jobCardProvider(edit)),
          data: (j) => _RegisterForm(reference: data, job: j),
        ),
      );
    }
    if (requestId == null) {
      return AsyncView(
        value: refData,
        onRetry: () => ref.invalidate(referenceDataProvider),
        data: (data) => _RegisterForm(
          reference: data,
          title: title,
          description: description,
          assetId: assetId,
          kind: kind,
          projectId: projectId,
          siteId: siteId,
        ),
      );
    }
    final request = ref.watch(serviceRequestProvider(requestId!));
    return AsyncView(
      value: refData,
      onRetry: () => ref.invalidate(referenceDataProvider),
      data: (data) => AsyncView(
        value: request,
        onRetry: () => ref.invalidate(serviceRequestProvider(requestId!)),
        data: (r) => _RegisterForm(reference: data, request: r, kind: kind),
      ),
    );
  }
}

class _RegisterForm extends ConsumerStatefulWidget {
  const _RegisterForm({
    required this.reference,
    this.request,
    this.title,
    this.description,
    this.assetId,
    this.kind,
    this.projectId,
    this.siteId,
    this.job,
  });

  /// Editing this job card's details.
  final JobCard? job;
  final ReferenceData reference;
  final String? kind;
  final String? projectId;
  final String? siteId;
  final ServiceRequest? request;
  final String? title;
  final String? description;
  final String? assetId;

  @override
  ConsumerState<_RegisterForm> createState() => _RegisterFormState();
}

class _RegisterFormState extends ConsumerState<_RegisterForm> {
  final _form = GlobalKey<FormState>();
  late final _reporter = TextEditingController(
    text: widget.request?.reporterName,
  );
  late final _location = TextEditingController(text: widget.request?.location);
  late final _equipment = TextEditingController(
    text: widget.request?.equipmentText,
  );
  final _assetNo = TextEditingController();
  final _equipmentLocation = TextEditingController();
  late final _title = TextEditingController(
    text: widget.request?.title ?? widget.title,
  );
  late final _description = TextEditingController(
    text: widget.request?.description ?? widget.description,
  );

  String? _siteId;
  String? _areaId;
  String? _departmentId;
  String? _categoryId;
  Asset? _asset;
  String? _impact;
  String? _priority;
  DateTime? _receivedAt;
  DateTime? _requestedCompletion;
  List<PickedFile> _files = const [];
  bool _busy = false;

  /// Where the job comes from: a fault, a response, electrical works or
  /// maintenance. Null until chosen (the form asks).
  late JobOrigin? _origin = JobOrigin.parse(widget.kind);

  /// Planned work (works, maintenance) rather than something gone wrong.
  bool get _work => _origin?.planned ?? false;

  /// job_cards.maintenance_type, from the origin (and its type).
  late String? _workType = _origin?.types.length == 1
      ? _origin!.types.first.$1
      : null;

  /// Planned work disrupts nothing and is seldom urgent.
  void _workDefaults() {
    _impact ??= 'none';
    _priority ??= 'P4';
  }

  @override
  void initState() {
    super.initState();
    final r = widget.request;
    _siteId = r?.siteId ?? widget.siteId ?? ref.read(currentSiteProvider)?.id;
    _areaId = r?.areaId;
    _departmentId = r?.departmentId;
    _impact = r?.impact?.db;
    if (_work) _workDefaults();
    if (widget.job case final j?) {
      _siteId = j.siteId;
      _areaId = j.areaId;
      _departmentId = j.s('requesting_department_id');
      _categoryId = j.s('category_id');
      _impact = j.impact?.db;
      _priority = j.priority.code;
      _requestedCompletion = j.t('requested_completion_at');
      _reporter.text = j.reporterName;
      _location.text = j.location ?? '';
      _title.text = j.title;
      _description.text = j.description;
      if (j.assetId == null) {
        _equipment.text = j.s('equipment_name') ?? '';
        _assetNo.text = j.s('equipment_asset_no') ?? '';
        _equipmentLocation.text = j.equipmentLocation ?? '';
      }
    }
    final assetId = widget.assetId ?? widget.job?.assetId;
    if (assetId != null) {
      ref.read(assetProvider(assetId).future).then((a) {
        if (mounted && _asset == null) {
          setState(() {
            _asset = a;
            _siteId = a.siteId;
          });
        }
      }, onError: (_) {});
    }
  }

  @override
  void dispose() {
    for (final c in [
      _reporter,
      _location,
      _equipment,
      _assetNo,
      _equipmentLocation,
      _title,
      _description,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    if (_impact == null || _priority == null) {
      showSnack(context, 'Choose the operational impact and the priority.');
      return;
    }
    if (widget.job == null && _origin == null) {
      showSnack(context, 'Choose what kind of job it is.');
      return;
    }
    if (widget.job == null && _workType == null) {
      showSnack(context, 'Choose the type of work.');
      return;
    }
    if (_areaId == null &&
        _asset == null &&
        _location.text.trim().isEmpty &&
        widget.request?.assetId == null) {
      showSnack(
        context,
        'Say where the work is: a work area, a location or the equipment.',
      );
      return;
    }
    setState(() => _busy = true);
    if (widget.job case final j?) {
      try {
        await ref
            .read(jobCardActionsProvider)
            .edit(
              j.id,
              areaId: _areaId,
              location: _location.text,
              reporterName: _reporter.text,
              departmentId: _departmentId,
              assetId: _asset?.id,
              equipmentName: _asset == null ? _equipment.text : null,
              equipmentAssetNo: _asset == null ? _assetNo.text : null,
              equipmentLocation: _asset == null
                  ? _equipmentLocation.text
                  : null,
              categoryId: _categoryId,
              title: _title.text,
              description: _description.text,
              impact: _impact!,
              priority: _priority!,
              requestedCompletionAt: _requestedCompletion,
            );
        if (!mounted) return;
        showSnack(context, '${j.number} updated');
        ref.invalidate(jobCardProvider(j.number));
        context.pop();
      } catch (e) {
        if (mounted) {
          setState(() => _busy = false);
          showError(context, e);
        }
      }
      return;
    }
    try {
      final number = await ref
          .read(jobCardActionsProvider)
          .register(
            requestId: widget.request?.id,
            siteId: _siteId!,
            areaId: _areaId,
            location: _location.text,
            receivedAt: widget.request == null ? _receivedAt : null,
            reporterName: _reporter.text,
            departmentId: _departmentId,
            assetId: _asset?.id,
            equipmentName: _asset == null ? _equipment.text : null,
            equipmentAssetNo: _asset == null ? _assetNo.text : null,
            equipmentLocation: _asset == null ? _equipmentLocation.text : null,
            categoryId: _categoryId,
            title: _title.text,
            description: _description.text,
            impact: _impact,
            priority: _priority!,
            requestedCompletionAt: _requestedCompletion,
            files: _files,
            workType: _workType,
            projectId: widget.projectId,
          );
      if (!mounted) return;
      showSnack(context, 'Registered $number');
      context.pushReplacement('/jobs/$number');
    } catch (e) {
      if (mounted) {
        setState(() => _busy = false);
        showError(context, e);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final session = ref.watch(sessionProvider);
    final data = widget.reference;
    final request = widget.request;
    final sites = [
      for (final s in session.mySites)
        if (session.can('jc.register', siteId: s.id)) s,
    ];
    if (sites.isEmpty) {
      return const EmptyState(
        icon: Icons.lock_outline_rounded,
        title: 'You cannot register job cards',
        message: 'Ask a system administrator if you should be able to.',
      );
    }
    if (_siteId == null || !sites.any((s) => s.id == _siteId)) {
      _siteId = sites.first.id;
    }
    final areas = session.areasAt(_siteId!);
    final priority = _priority == null ? null : data.priority(_priority!);

    final editing = widget.job;
    return AppPage(
      title: editing != null
          ? 'Edit ${editing.number}'
          : request == null
          ? (_origin?.title ?? 'New job card')
          : 'Register ${request.requestNo}',
      subtitle: editing != null
          ? 'Correct the details. Every change is kept in the activity.'
          : request == null
          ? (_origin?.hint ?? 'Choose what kind of job it is')
          : 'Submitted by ${request.requesterName ?? request.reporterName} · ${fmtDateTime(request.submittedAt)}',
      maxWidth: 1000,
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (request != null) ...[
              Panel(
                title: 'The request',
                icon: Icons.move_to_inbox_outlined,
                child: Text(
                  'The request becomes a job card only when you register it here. '
                  'Fields are filled in from the request; correct anything that is wrong.',
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ),
              const SizedBox(height: Space.sm),
            ],
            Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (editing == null)
                    FormSection(
                      title: 'What is it?',
                      children: [
                        FullWidth(
                          child: ChoiceField<JobOrigin>(
                            label: 'Kind of job *',
                            value: _origin,
                            onChanged: (o) => setState(() {
                              _origin = o;
                              _workType = o.types.length == 1
                                  ? o.types.first.$1
                                  : null;
                              if (o.planned) _workDefaults();
                            }),
                            options: [
                              for (final o in JobOrigin.values)
                                (o, o.label, o.icon, o.color),
                            ],
                          ),
                        ),
                        if ((_origin?.types.length ?? 0) > 1)
                          FullWidth(
                            child: ChoiceField<String>(
                              label: 'Type of work *',
                              value: _workType,
                              onChanged: (v) => setState(() => _workType = v),
                              options: [
                                for (final (k, label, icon) in _origin!.types)
                                  (k, label, icon, _origin!.color),
                              ],
                            ),
                          ),
                      ],
                    ),
                  FormSection(
                    title: 'Reception',
                    children: [
                      DropdownField<String>(
                        label: 'Site',
                        required: true,
                        value: _siteId,
                        items: [
                          for (final s in sites)
                            (s.id, '${s.name} (${s.code})'),
                        ],
                        onChanged: request != null || editing != null
                            ? null
                            : (v) => setState(() {
                                _siteId = v;
                                _areaId = null;
                                _asset = null;
                              }),
                      ),
                      if (request == null && editing == null)
                        DateTimeField(
                          label: 'Date and time received',
                          value: _receivedAt,
                          helper: _receivedAt == null
                              ? 'Now, unless you set an earlier time'
                              : null,
                          lastDate: SiteTime.now(),
                          onChanged: (v) => setState(() => _receivedAt = v),
                        ),
                      TextFormField(
                        controller: _reporter,
                        decoration: InputDecoration(
                          labelText: _work ? 'Requested by *' : 'Reported by *',
                        ),
                        validator: Valid.length(
                          2,
                          120,
                          'The name of the person reporting',
                        ),
                      ),
                      DropdownField<String>(
                        label: 'Requesting department',
                        value: _departmentId,
                        items: [
                          for (final d in data.activeDepartments)
                            (d.id, d.name),
                        ],
                        onChanged: (v) => setState(() => _departmentId = v),
                      ),
                    ],
                  ),
                  FormSection(
                    title: 'Where',
                    subtitle:
                        'A work area, a location or the equipment is required.',
                    children: [
                      DropdownField<String>(
                        label: 'Work area / plant section',
                        value: _areaId,
                        items: [for (final a in areas) (a.id, a.name)],
                        onChanged: (v) => setState(() => _areaId = v),
                      ),
                      TextFormField(
                        controller: _location,
                        decoration: const InputDecoration(
                          labelText: 'Location details',
                        ),
                      ),
                    ],
                  ),
                  FormSection(
                    title: 'Equipment',
                    children: [
                      FullWidth(
                        child: AssetPickerField(
                          siteId: _siteId!,
                          value: _asset,
                          onChanged: (a) => setState(() => _asset = a),
                        ),
                      ),
                      if (_asset == null) ...[
                        TextFormField(
                          controller: _equipment,
                          decoration: const InputDecoration(
                            labelText: 'Equipment name',
                            helperText: 'If it is not in the register',
                          ),
                        ),
                        TextFormField(
                          controller: _assetNo,
                          decoration: const InputDecoration(
                            labelText: 'Asset ID',
                          ),
                        ),
                        TextFormField(
                          controller: _equipmentLocation,
                          decoration: const InputDecoration(
                            labelText: 'Equipment location',
                          ),
                        ),
                      ],
                    ],
                  ),
                  FormSection(
                    title: switch (_origin) {
                      JobOrigin.fault => 'The fault',
                      JobOrigin.response => 'The call-out',
                      _ => 'The work',
                    },
                    children: [
                      FullWidth(
                        child: TextFormField(
                          controller: _title,
                          decoration: InputDecoration(
                            labelText: 'Short title *',
                            hintText: _work
                                ? 'e.g. Install a 12-way DB in Block C'
                                : 'e.g. MCC-2 isolator handle broken',
                          ),
                          validator: Valid.length(3, 120, 'The title'),
                        ),
                      ),
                      FullWidth(
                        child: TextFormField(
                          controller: _description,
                          minLines: 3,
                          maxLines: 8,
                          decoration: InputDecoration(
                            labelText: 'Detailed description *',
                            hintText: _work
                                ? 'What to do, where, and anything to '
                                      'prepare'
                                : 'What happened, what is affected',
                          ),
                          validator: Valid.length(5, 4000, 'The description'),
                        ),
                      ),
                      DropdownField<String>(
                        label: 'Job category',
                        value: _categoryId,
                        items: [
                          for (final c in data.activeJobCategories)
                            (c.id, c.name),
                        ],
                        onChanged: (v) => setState(() => _categoryId = v),
                      ),
                      FullWidth(
                        child: ChoiceField<String>(
                          label: 'Operational impact *',
                          value: _impact,
                          onChanged: (v) => setState(() => _impact = v),
                          options: [
                            for (final i in Impact.values)
                              (i.db, i.label, null, i.color),
                          ],
                        ),
                      ),
                    ],
                  ),
                  FormSection(
                    title: 'Priority and timing',
                    children: [
                      FullWidth(
                        child: ChoiceField<String>(
                          label: 'Priority *',
                          value: _priority,
                          onChanged: (v) => setState(() => _priority = v),
                          helper: priority == null
                              ? null
                              : '${priority.description ?? ''}  Target: respond within '
                                    '${fmtMinutes(priority.responseMinutes)}, complete within '
                                    '${fmtMinutes(priority.completionMinutes)}.',
                          options: [
                            for (final p in Priority.values)
                              (p.code, '${p.code} ${p.name}', p.icon, p.color),
                          ],
                        ),
                      ),
                      if (_priority == 'P1')
                        FullWidth(
                          child: Container(
                            padding: const EdgeInsets.all(Space.sm),
                            decoration: BoxDecoration(
                              color: AppColors.critical.withValues(alpha: 0.08),
                              borderRadius: BorderRadius.circular(Radii.sm),
                              border: Border.all(
                                color: AppColors.critical.withValues(
                                  alpha: 0.4,
                                ),
                              ),
                            ),
                            child: const Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Icon(
                                  Icons.report_rounded,
                                  color: AppColors.critical,
                                ),
                                SizedBox(width: Space.xs),
                                Expanded(
                                  child: Text(
                                    'A P1 job card alerts the electrical engineers and escalation contacts '
                                    'at once. It does not replace the site\'s emergency response procedure: '
                                    'make the area safe and follow that procedure first.',
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      DateTimeField(
                        label: 'Requested completion (optional)',
                        value: _requestedCompletion,
                        onChanged: (v) =>
                            setState(() => _requestedCompletion = v),
                      ),
                    ],
                  ),
                  if (editing == null)
                    FormSection(
                      title: 'Photos and files',
                      children: [
                        FullWidth(
                          child: AttachmentPicker(
                            files: _files,
                            photoKind: 'photo_before',
                            onChanged: (f) => setState(() => _files = f),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
            const SizedBox(height: Space.md),
            Wrap(
              alignment: WrapAlignment.end,
              spacing: Space.xs,
              children: [
                OutlinedButton(
                  onPressed: _busy ? null : () => context.pop(),
                  child: const Text('Cancel'),
                ),
                FilledButton.icon(
                  onPressed: _busy ? null : _submit,
                  icon: _busy
                      ? const SizedBox.square(
                          dimension: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : Icon(
                          editing != null
                              ? Icons.check_rounded
                              : Icons.assignment_add,
                        ),
                  label: Text(
                    editing != null ? 'Save changes' : 'Register job card',
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Where a job comes from, and the job_cards.maintenance_type it records.
enum JobOrigin {
  fault(
    'Fault',
    'Report a fault',
    'Something broken or not working',
    Icons.report_problem_outlined,
    AppColors.critical,
    [('reactive', 'Fault', Icons.report_problem_outlined)],
  ),
  response(
    'Response / call-out',
    'Response / call-out',
    'Called out to attend: an emergency, a trip, standby call-out',
    Icons.notifications_active_outlined,
    AppColors.warning,
    [('emergency', 'Response', Icons.notifications_active_outlined)],
  ),
  works(
    'Electrical works',
    'Electrical works',
    'New work: installations, changes and upgrades',
    Icons.electrical_services_rounded,
    AppColors.info,
    [
      ('installation', 'Installation', Icons.electrical_services_rounded),
      ('improvement', 'Change or upgrade', Icons.upgrade_rounded),
    ],
  ),
  maintenance(
    'Maintenance',
    'Maintenance job',
    'Servicing, inspection and testing',
    Icons.build_circle_outlined,
    AppColors.success,
    [
      ('preventive', 'Maintenance', Icons.build_circle_outlined),
      ('inspection', 'Inspection or testing', Icons.fact_check_outlined),
    ],
  );

  const JobOrigin(
    this.label,
    this.title,
    this.hint,
    this.icon,
    this.color,
    this.types,
  );

  final String label;
  final String title;
  final String hint;
  final IconData icon;
  final Color color;

  /// (maintenance_type, label, icon); one means no further choice.
  final List<(String, String, IconData)> types;

  /// Planned work: starts at No impact and P4, "Requested by".
  bool get planned => this == works || this == maintenance;

  /// From the address (`?kind=`); 'work' was the old name for works.
  static JobOrigin? parse(String? kind) => switch (kind) {
    'fault' => fault,
    'response' => response,
    'work' || 'works' => works,
    'maintenance' => maintenance,
    _ => null,
  };

  /// The origin of a recorded maintenance_type.
  static JobOrigin? of(String? type) => switch (type) {
    'reactive' || 'corrective' => fault,
    'emergency' => response,
    'installation' || 'improvement' => works,
    'preventive' || 'inspection' => maintenance,
    _ => null,
  };
}

/// What a job card shows for its kind: "Fault", "Response",
/// "Electrical works · Installation", "Maintenance · Inspection or
/// testing"; null when not known.
String? workTypeLabel(String? type) {
  final o = JobOrigin.of(type);
  if (o == null) return null;
  if (o.types.length == 1) return o.label;
  for (final (k, label, _) in o.types) {
    if (k == type) return label == o.label ? o.label : '${o.label} · $label';
  }
  return o.label;
}
