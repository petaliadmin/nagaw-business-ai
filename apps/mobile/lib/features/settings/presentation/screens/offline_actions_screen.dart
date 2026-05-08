import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';

import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/offline/offline_action_queue.dart';

/// Lists pending and dead-lettered offline actions, with controls to retry
/// or discard them. Visible only from Settings → "Actions en attente".
class OfflineActionsScreen extends ConsumerStatefulWidget {
  const OfflineActionsScreen({super.key});

  @override
  ConsumerState<OfflineActionsScreen> createState() =>
      _OfflineActionsScreenState();
}

class _OfflineActionsScreenState extends ConsumerState<OfflineActionsScreen> {
  late final OfflineActionQueue _queue;
  late final Stream<void> _changes;

  @override
  void initState() {
    super.initState();
    _queue = ref.read(offlineQueueProvider);
    _changes = _queue.changes;
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('Actions en attente'),
          bottom: const TabBar(tabs: [
            Tab(text: 'En cours'),
            Tab(text: 'Échouées'),
          ]),
        ),
        body: StreamBuilder<void>(
          stream: _changes,
          builder: (context, _) {
            final pending = _queue.pending();
            final dlq = _queue.deadLettered();
            return TabBarView(
              children: [
                _PendingList(actions: pending, queue: _queue),
                _DlqList(actions: dlq, queue: _queue),
              ],
            );
          },
        ),
      ),
    );
  }
}

class _PendingList extends StatelessWidget {
  final List<OfflineAction> actions;
  final OfflineActionQueue queue;
  const _PendingList({required this.actions, required this.queue});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const _Empty(message: 'Aucune action en attente.');
    }
    return RefreshIndicator(
      onRefresh: () => queue.replay(),
      child: ListView.separated(
        padding: const EdgeInsets.all(AppSpacing.md),
        itemCount: actions.length,
        separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
        itemBuilder: (context, i) => _ActionTile(action: actions[i]),
      ),
    );
  }
}

class _DlqList extends StatelessWidget {
  final List<OfflineAction> actions;
  final OfflineActionQueue queue;
  const _DlqList({required this.actions, required this.queue});

  @override
  Widget build(BuildContext context) {
    if (actions.isEmpty) {
      return const _Empty(message: 'Aucune action échouée.');
    }
    return ListView.separated(
      padding: const EdgeInsets.all(AppSpacing.md),
      itemCount: actions.length,
      separatorBuilder: (_, __) => const SizedBox(height: AppSpacing.sm),
      itemBuilder: (context, i) {
        final a = actions[i];
        return _ActionTile(
          action: a,
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                tooltip: 'Réessayer',
                icon: const Icon(Icons.refresh, color: AppColors.primary),
                onPressed: () => queue.retryFromDlq(a.id),
              ),
              IconButton(
                tooltip: 'Supprimer',
                icon: const Icon(Icons.delete_outline,
                    color: AppColors.error),
                onPressed: () => queue.deleteFromDlq(a.id),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _ActionTile extends StatelessWidget {
  final OfflineAction action;
  final Widget? trailing;
  const _ActionTile({required this.action, this.trailing});

  @override
  Widget build(BuildContext context) {
    final fmt = DateFormat('dd/MM HH:mm', 'fr_FR');
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${action.method}  ${action.path}',
                    style: const TextStyle(fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Créée le ${fmt.format(action.createdAt)}'
                  ' · ${action.attempts} tentative(s)'
                  '${action.lastError != null ? " · ${action.lastError}" : ""}',
                  style: const TextStyle(
                      color: AppColors.textMutedDark, fontSize: 12),
                ),
              ],
            ),
          ),
          if (trailing != null) trailing!,
        ],
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final String message;
  const _Empty({required this.message});
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xl),
        child: Text(
          message,
          style: const TextStyle(color: AppColors.textMutedDark),
        ),
      ),
    );
  }
}
