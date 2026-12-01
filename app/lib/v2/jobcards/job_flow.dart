import 'package:flutter/material.dart';

import '../theme/tokens.dart';
import '../ui/format.dart';
import '../ui/status.dart';
import 'models.dart';

/// The steps every job card goes through, left to right with arrows, and
/// one plain sentence saying what happens next and who does it.
///
///   Received → Assessed → Assigned → Accepted → Work → Review → Closed
class JobFlow extends StatelessWidget {
  const JobFlow({super.key, required this.job});

  final JobCard job;

  static const steps = [
    ('Received', Icons.inbox_rounded, 'received_at'),
    ('Assessed', Icons.fact_check_outlined, 'assessed_at'),
    ('Assigned', Icons.assignment_ind_outlined, 'first_assigned_at'),
    ('Accepted', Icons.task_alt_rounded, 'accepted_at'),
    ('Work', Icons.construction_rounded, 'first_started_at'),
    ('Review', Icons.rate_review_outlined, 'submitted_at'),
    ('Closed', Icons.check_circle_rounded, 'closed_at'),
  ];

  /// How many steps are done (0 to 7) for the status.
  static int doneSteps(JobStatus s) => switch (s) {
    JobStatus.registered || JobStatus.awaitingClarification => 1,
    JobStatus.awaitingAssignment || JobStatus.reopened => 2,
    JobStatus.assigned => 3,
    JobStatus.accepted => 4,
    JobStatus.awaitingReview => 5,
    JobStatus.closed => 7,
    JobStatus.cancelled => 0,
    // In progress, or on hold while working.
    _ => 4,
  };

  /// What happens next, in plain words.
  static String nextStep(JobCard j) {
    final who = j.responsibleName ?? 'The responsible person';
    return switch (j.status) {
      JobStatus.registered => 'Next: an engineer assesses the job.',
      JobStatus.awaitingClarification =>
        'Waiting for ${j.registeredByName ?? 'whoever registered it'} to '
            'answer the engineer\'s question.',
      JobStatus.awaitingAssignment =>
        'Next: an engineer assigns someone to do it.',
      JobStatus.reopened => 'Reopened: assign someone to finish it.',
      JobStatus.assigned => 'Next: $who accepts the job.',
      JobStatus.accepted => 'Next: $who starts the work.',
      JobStatus.inProgress =>
        '$who is working on it. When it is done they submit it for review.',
      JobStatus.awaitingReview =>
        'Next: an engineer checks the work and closes the job card.',
      JobStatus.closed => 'Done. The job card is closed.',
      JobStatus.cancelled => 'This job card was cancelled.',
      _ => 'Paused: ${j.status.label.toLowerCase()}. $who resumes when ready.',
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final done = doneSteps(job.status);
    final cancelled = job.status == JobStatus.cancelled;
    final paused = job.status.isHold;

    Widget step(int i) {
      final (label, icon, key) = steps[i];
      final isDone = !cancelled && i < done;
      final isNow = !cancelled && i == done && done < steps.length;
      final at = job.t(key);
      final color = isDone
          ? AppColors.success
          : isNow
          ? (paused ? AppColors.warning : scheme.primary)
          : scheme.outline;
      return Tooltip(
        message: at == null ? label : '$label · ${fmtDateTime(at)}',
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: isNow
                ? color.withValues(alpha: 0.14)
                : isDone
                ? AppColors.success.withValues(alpha: 0.08)
                : Colors.transparent,
            borderRadius: BorderRadius.circular(Radii.pill),
            border: Border.all(
              color: color.withValues(alpha: isNow ? 0.9 : 0.35),
              width: isNow ? 1.6 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isDone ? Icons.check_circle_rounded : icon,
                size: 16,
                color: color,
              ),
              const SizedBox(width: 4),
              Text(
                isNow && paused ? 'Work (paused)' : label,
                style: theme.textTheme.labelMedium?.copyWith(
                  color: isDone || isNow ? color : scheme.onSurfaceVariant,
                  fontWeight: isNow ? FontWeight.w700 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 2,
          runSpacing: 6,
          children: [
            for (var i = 0; i < steps.length; i++) ...[
              step(i),
              if (i < steps.length - 1)
                Icon(
                  Icons.arrow_forward_rounded,
                  size: 16,
                  color: !cancelled && i < done - 1
                      ? AppColors.success
                      : scheme.outlineVariant,
                ),
            ],
          ],
        ),
        const SizedBox(height: Space.xs),
        Text(
          nextStep(job),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

/// A small stage bar for lists: seven segments, done ones green, the
/// current one in the brand colour (amber while paused).
class JobStageBar extends StatelessWidget {
  const JobStageBar({super.key, required this.job, this.width = 84});

  final JobCard job;
  final double width;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final done = JobFlow.doneSteps(job.status);
    final n = JobFlow.steps.length;
    final cancelled = job.status == JobStatus.cancelled;
    final current = done < n ? JobFlow.steps[done].$1 : 'Closed';
    return Tooltip(
      message: cancelled
          ? 'Cancelled'
          : done >= n
          ? 'Closed'
          : 'Step ${done + 1} of $n: $current',
      child: SizedBox(
        width: width,
        child: Row(
          children: [
            for (var i = 0; i < n; i++) ...[
              Expanded(
                child: Container(
                  height: 5,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(3),
                    color: cancelled
                        ? scheme.outlineVariant
                        : i < done
                        ? AppColors.success
                        : i == done
                        ? (job.status.isHold
                              ? AppColors.warning
                              : scheme.primary)
                        : scheme.outlineVariant.withValues(alpha: 0.6),
                  ),
                ),
              ),
              if (i < n - 1) const SizedBox(width: 2),
            ],
          ],
        ),
      ),
    );
  }
}
