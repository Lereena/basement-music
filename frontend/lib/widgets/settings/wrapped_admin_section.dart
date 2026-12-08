import 'package:basement_music/bloc/wrapped_admin_cubit/wrapped_admin_cubit.dart';
import 'package:basement_music/bloc/wrapped_cubit/wrapped_cubit.dart';
import 'package:basement_music/models/wrapped.dart';
import 'package:basement_music/repositories/wrapped_repository.dart';
import 'package:basement_music/theme/theme.dart';
import 'package:basement_music/widgets/wrapped/wrapped_overlay.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Admin controls for Wrapped: prepare the data, preview it, and send or
/// stop the "See Your Music Year" banner with an end date.
class WrappedAdminSection extends StatelessWidget {
  const WrappedAdminSection({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => WrappedAdminCubit(context.read<WrappedRepository>())..load(),
      child: const _WrappedAdminView(),
    );
  }
}

class _WrappedAdminView extends StatelessWidget {
  const _WrappedAdminView();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return BlocConsumer<WrappedAdminCubit, WrappedAdminState>(
      listenWhen: (prev, curr) => curr.message != null && prev.message != curr.message,
      listener: (context, state) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(state.message!)));
        // Publishing or stopping changes what this admin sees as a user too.
        context.read<WrappedCubit>().refresh();
      },
      builder: (context, state) {
        final cubit = context.read<WrappedAdminCubit>();
        final campaign = state.campaign;
        final generated = campaign?.isGenerated ?? false;
        final live = campaign?.live ?? false;
        final currentYear = DateTime.now().year;

        return Padding(
          padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.sm, AppSpacing.lg, AppSpacing.sm),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'Wrapped',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  DropdownButton<int>(
                    value: state.year,
                    underline: const SizedBox.shrink(),
                    borderRadius: AppRadius.mdAll,
                    items: [
                      for (final y in [currentYear, currentYear - 1]) DropdownMenuItem(value: y, child: Text('$y')),
                    ],
                    onChanged: state.isBusy ? null : (y) => y == null ? null : cubit.selectYear(y),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xs),
              _StatusLine(campaign: campaign, loading: state.action == WrappedAdminAction.loading),
              const SizedBox(height: AppSpacing.md),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                children: [
                  FilledButton.tonalIcon(
                    onPressed: state.isBusy ? null : cubit.generate,
                    icon: _busyIcon(state.action == WrappedAdminAction.generating, Icons.auto_awesome_rounded),
                    label: Text(generated ? 'Re-prepare data' : 'Prepare data'),
                  ),
                  OutlinedButton.icon(
                    onPressed: state.isBusy || !generated ? null : () => _preview(context),
                    icon: const Icon(Icons.play_circle_outline_rounded),
                    label: const Text('Preview my Wrapped'),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.lg),
              Text('Banner & rewatch available until', style: theme.textTheme.labelLarge),
              const SizedBox(height: AppSpacing.xs),
              Wrap(
                spacing: AppSpacing.sm,
                runSpacing: AppSpacing.sm,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    onPressed: state.isBusy ? null : () => _pickDate(context, state.availableUntil),
                    icon: const Icon(Icons.event_rounded),
                    label: Text(_formatDate(state.availableUntil)),
                  ),
                  FilledButton.icon(
                    onPressed: state.isBusy || !generated ? null : cubit.publish,
                    icon: _busyIcon(state.action == WrappedAdminAction.publishing, Icons.campaign_rounded),
                    label: Text(live ? 'Update end date' : 'Send banner to users'),
                  ),
                  if (live)
                    TextButton.icon(
                      onPressed: state.isBusy ? null : cubit.unpublish,
                      style: TextButton.styleFrom(foregroundColor: theme.colorScheme.error),
                      icon: _busyIcon(state.action == WrappedAdminAction.unpublishing, Icons.stop_circle_outlined),
                      label: const Text('Stop'),
                    ),
                ],
              ),
              if (!generated)
                Padding(
                  padding: const EdgeInsets.only(top: AppSpacing.xs),
                  child: Text('Prepare the data first to send the banner.', style: theme.textTheme.bodySmall),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _busyIcon(bool busy, IconData icon) =>
      busy ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : Icon(icon);

  Future<void> _pickDate(BuildContext context, DateTime current) async {
    final cubit = context.read<WrappedAdminCubit>();
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: current.isBefore(now) ? now : current,
      firstDate: now,
      lastDate: DateTime(now.year + 2, 12, 31),
      helpText: 'Wrapped available until',
    );
    if (picked != null) cubit.setAvailableUntil(DateTime(picked.year, picked.month, picked.day, 23, 59));
  }

  Future<void> _preview(BuildContext context) async {
    final wrapped = await context.read<WrappedAdminCubit>().preview();
    final report = wrapped?.report;
    if (report == null || !context.mounted) return;
    await showWrapped(context, report);
  }
}

class _StatusLine extends StatelessWidget {
  const _StatusLine({required this.campaign, required this.loading});

  final WrappedCampaign? campaign;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final semantic = context.semanticColors;
    final c = campaign;

    if (loading && c == null) return const LinearProgressIndicator();

    final (IconData icon, Color color, String text) = switch (c) {
      null || WrappedCampaign(generatedAt: null) => (
        Icons.hourglass_empty_rounded,
        theme.colorScheme.onSurfaceVariant,
        'Not prepared yet',
      ),
      WrappedCampaign(live: true) => (
        Icons.circle,
        semantic.success,
        'Live for ${c.reportsCount} listener${c.reportsCount == 1 ? '' : 's'} until ${_formatDate(c.availableUntil!.toLocal())}',
      ),
      _ => (
        Icons.check_circle_outline_rounded,
        theme.colorScheme.primary,
        'Prepared for ${c.reportsCount} listener${c.reportsCount == 1 ? '' : 's'} · ${_formatDateTime(c.generatedAt!.toLocal())} · not sent',
      ),
    };

    return Row(
      children: [
        Icon(icon, size: 14, color: color),
        const SizedBox(width: AppSpacing.sm),
        Expanded(child: Text(text, style: theme.textTheme.bodyMedium?.copyWith(color: color))),
      ],
    );
  }
}

const _months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];

String _formatDate(DateTime d) => '${_months[d.month - 1]} ${d.day}, ${d.year}';

String _formatDateTime(DateTime d) =>
    '${_formatDate(d)} ${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
