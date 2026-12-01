import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../data/app_error.dart';
import '../services/core_providers.dart';
import '../services/session_controller.dart';
import '../theme/tokens.dart';
import '../ui/form_sheet.dart';
import 'projects_repository.dart';

/// The project a job card belongs to (job_cards.project_id, migration
/// 0034), read from the table: the job card view predates the column.
final jobProjectProvider = FutureProvider.autoDispose
    .family<({String id, String code, String name})?, String>((
      ref,
      jobId,
    ) async {
      final row = await ref
          .watch(supabaseProvider)
          .from('job_cards')
          .select('project:projects(id, code, name)')
          .eq('id', jobId)
          .maybeSingle();
      final p = row?['project'];
      if (p is! Map) return null;
      return (
        id: p['id'] as String,
        code: p['code'] as String,
        name: p['name'] as String,
      );
    });

/// Open projects at a site, for picking one.
final siteProjectsProvider = FutureProvider.autoDispose
    .family<List<Project>, String>((ref, site) async {
      final rows = await ref
          .watch(supabaseProvider)
          .from('project_overview')
          .select()
          .eq('site_id', site)
          .order('code', ascending: true);
      return [
        for (final r in rows)
          if (Project.fromJson(r).open) Project.fromJson(r),
      ];
    });

/// "Project: P-0003 · Substation upgrade" on a job card, with Add or
/// Change for people who plan work (projects.manage or jc.assign).
class JobProjectLine extends ConsumerWidget {
  const JobProjectLine({super.key, required this.jobId, required this.siteId});

  final String jobId;
  final String siteId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final session = ref.watch(sessionProvider);
    final canLink =
        session.can('projects.manage', siteId: siteId) ||
        session.can('jc.assign', siteId: siteId);
    final project = ref.watch(jobProjectProvider(jobId)).value;
    if (project == null && !canLink) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.only(top: Space.sm),
      child: Row(
        children: [
          Icon(CupertinoIcons.flag, size: 18, color: theme.colorScheme.primary),
          const SizedBox(width: Space.xs),
          Expanded(
            child: project == null
                ? Text(
                    'Not part of a project',
                    style: theme.textTheme.bodyMedium,
                  )
                : InkWell(
                    onTap: () => context.push('/projects/${project.id}'),
                    child: Text(
                      'Project ${project.code} · ${project.name}',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
          ),
          if (canLink)
            TextButton(
              onPressed: () => _pick(context, ref, project?.id),
              child: Text(project == null ? 'Add to a project' : 'Change'),
            ),
        ],
      ),
    );
  }

  Future<void> _pick(
    BuildContext context,
    WidgetRef ref,
    String? current,
  ) async {
    final pick = await showFormSheet<({String? id})>(
      context,
      _ProjectPicker(siteId: siteId, current: current),
    );
    if (pick == null || pick.id == current || !context.mounted) return;
    try {
      await ref
          .read(projectActionsProvider)
          .setJobProject(jobId, pick.id, previous: current);
      ref.invalidate(jobProjectProvider(jobId));
    } catch (e) {
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(AppError.from(e).message)));
      }
    }
  }
}

class _ProjectPicker extends ConsumerWidget {
  const _ProjectPicker({required this.siteId, this.current});

  final String siteId;
  final String? current;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final list = ref.watch(siteProjectsProvider(siteId));
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(
        Space.lg,
        Space.sm,
        Space.lg,
        Space.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Which project?', style: theme.textTheme.headlineSmall),
          const SizedBox(height: Space.xs),
          Text(
            'Open projects at this job card\'s site.',
            style: theme.textTheme.labelSmall,
          ),
          const SizedBox(height: Space.sm),
          ...list.when(
            loading: () => [const LinearProgressIndicator()],
            error: (e, _) => [Text(AppError.from(e).message)],
            data: (projects) => [
              if (projects.isEmpty)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: Space.md),
                  child: Text('No open projects at this site yet.'),
                ),
              for (final p in projects)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    p.id == current
                        ? CupertinoIcons.checkmark_circle_fill
                        : CupertinoIcons.flag,
                    color: theme.colorScheme.primary,
                  ),
                  title: Text('${p.code} · ${p.name}'),
                  onTap: () => Navigator.pop(context, (id: p.id)),
                ),
              if (current != null)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    CupertinoIcons.minus_circle,
                    color: theme.colorScheme.error,
                  ),
                  title: const Text('Take it off the project'),
                  onTap: () => Navigator.pop(context, (id: null)),
                ),
            ],
          ),
        ],
      ),
    );
  }
}
