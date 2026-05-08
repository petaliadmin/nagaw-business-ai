import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/models/quote_model.dart';
import '../providers/quotes_provider.dart';
import '../widgets/status_badge.dart';

class QuoteDetailScreen extends ConsumerWidget {
  final String quoteId;

  const QuoteDetailScreen({super.key, required this.quoteId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final quoteAsync = ref.watch(quoteDetailProvider(quoteId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Devis'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: quoteAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 48),
              const SizedBox(height: AppSpacing.md),
              Text('Devis introuvable',
                  style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
        data: (quote) => _QuoteDetailContent(quote: quote),
      ),
    );
  }
}

class _QuoteDetailContent extends ConsumerWidget {
  final QuoteModel quote;

  const _QuoteDetailContent({required this.quote});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPaddingH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(quote: quote),
          const SizedBox(height: AppSpacing.lg),
          _CustomerSection(quote: quote),
          const SizedBox(height: AppSpacing.lg),
          _LineItemsSection(quote: quote),
          const SizedBox(height: AppSpacing.lg),
          _TotalsSection(quote: quote),
          const SizedBox(height: AppSpacing.xl),
          _ActionButtons(quote: quote),
          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final QuoteModel quote;
  const _Header({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                quote.number,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                AppFormatters.formatDateFull(quote.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
              if (quote.validUntil != null) ...[
                const SizedBox(height: 2),
                Text(
                  'Valide jusqu\'au ${AppFormatters.formatDateFull(quote.validUntil!)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textMutedDark,
                      ),
                ),
              ],
            ],
          ),
          QuoteStatusBadge(status: quote.status),
        ],
      ),
    );
  }
}

class _CustomerSection extends StatelessWidget {
  final QuoteModel quote;
  const _CustomerSection({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Client',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textSecondaryDark,
                )),
        const SizedBox(height: AppSpacing.sm),
        Container(
          padding: const EdgeInsets.all(AppSpacing.md),
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.borderDark),
          ),
          child: Row(
            children: [
              CircleAvatar(
                backgroundColor: AppColors.primary.withOpacity(0.15),
                child: Text(
                  (quote.customerName.isNotEmpty
                          ? quote.customerName.substring(0, 1)
                          : '?')
                      .toUpperCase(),
                  style: const TextStyle(
                      color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(quote.customerName,
                      style: Theme.of(context).textTheme.titleMedium),
                  if (quote.customerPhone != null)
                    Text(
                      AppFormatters.formatPhone(quote.customerPhone!),
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LineItemsSection extends StatelessWidget {
  final QuoteModel quote;
  const _LineItemsSection({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Articles',
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
                  color: AppColors.textSecondaryDark,
                )),
        const SizedBox(height: AppSpacing.sm),
        Container(
          decoration: BoxDecoration(
            color: AppColors.cardDark,
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            border: Border.all(color: AppColors.borderDark),
          ),
          child: Column(
            children: [
              const _LineItemHeader(),
              const Divider(height: 1),
              ...quote.lineItems.asMap().entries.map(
                    (e) => Column(
                      children: [
                        _LineItemRow(item: e.value),
                        if (e.key < quote.lineItems.length - 1)
                          const Divider(height: 1),
                      ],
                    ),
                  ),
            ],
          ),
        ),
      ],
    );
  }
}

class _LineItemHeader extends StatelessWidget {
  const _LineItemHeader();
  @override
  Widget build(BuildContext context) {
    return const Padding(
      padding: EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
              flex: 3,
              child: Text('Article',
                  style: TextStyle(
                      color: AppColors.textMutedDark, fontSize: 12))),
          Expanded(
              child: Text('Qté',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                      color: AppColors.textMutedDark, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text('Prix unit.',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: AppColors.textMutedDark, fontSize: 12))),
          Expanded(
              flex: 2,
              child: Text('Total',
                  textAlign: TextAlign.right,
                  style: TextStyle(
                      color: AppColors.textMutedDark, fontSize: 12))),
        ],
      ),
    );
  }
}

class _LineItemRow extends StatelessWidget {
  final QuoteLineItem item;
  const _LineItemRow({required this.item});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          Expanded(
              flex: 3,
              child: Text(item.name,
                  style: Theme.of(context).textTheme.bodyMedium,
                  overflow: TextOverflow.ellipsis)),
          Expanded(
              child: Text(item.quantity.toString(),
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(
              flex: 2,
              child: Text(AppFormatters.formatAmount(item.unitPrice),
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(
              flex: 2,
              child: Text(AppFormatters.formatAmount(item.total),
                  textAlign: TextAlign.right,
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ))),
        ],
      ),
    );
  }
}

class _TotalsSection extends StatelessWidget {
  final QuoteModel quote;
  const _TotalsSection({required this.quote});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text('Total',
              style: Theme.of(context).textTheme.titleMedium),
          Text(
            AppFormatters.formatXOF(quote.total),
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primary,
                  fontWeight: FontWeight.w700,
                ),
          ),
        ],
      ),
    );
  }
}

class _ActionButtons extends ConsumerWidget {
  final QuoteModel quote;
  const _ActionButtons({required this.quote});

  bool get _canSend => quote.status == QuoteStatus.draft;
  bool get _canDecide =>
      quote.status == QuoteStatus.sent || quote.status == QuoteStatus.draft;
  bool get _canConvert =>
      quote.status != QuoteStatus.rejected &&
      quote.status != QuoteStatus.expired;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        if (_canSend)
          OutlinedButton.icon(
            icon: const Icon(Icons.send_outlined, size: 18),
            label: const Text('Envoyer par WhatsApp'),
            onPressed: () => _send(context, ref),
          ),
        if (_canDecide) ...[
          const SizedBox(height: AppSpacing.md),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  icon: const Icon(Icons.check_circle_outline, size: 18),
                  label: const Text('Accepter'),
                  onPressed: () => _accept(context, ref),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.success,
                  ),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.cancel_outlined, size: 18),
                  label: const Text('Refuser'),
                  onPressed: () => _reject(context, ref),
                ),
              ),
            ],
          ),
        ],
        if (_canConvert) ...[
          const SizedBox(height: AppSpacing.md),
          ElevatedButton.icon(
            icon: const Icon(Icons.swap_horiz, size: 18),
            label: const Text('Convertir en facture'),
            onPressed: () => _convert(context, ref),
          ),
        ],
      ],
    );
  }

  Future<void> _send(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(quotesRepositoryProvider).send(quote.id);
      ref.invalidate(quoteDetailProvider(quote.id));
      ref.read(quotesProvider.notifier).load();
      messenger.showSnackBar(
        const SnackBar(content: Text('Devis envoyé par WhatsApp')),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _accept(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(quotesProvider.notifier).accept(quote.id);
      ref.invalidate(quoteDetailProvider(quote.id));
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Devis accepté'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _reject(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      await ref.read(quotesProvider.notifier).reject(quote.id);
      ref.invalidate(quoteDetailProvider(quote.id));
      messenger.showSnackBar(const SnackBar(content: Text('Devis refusé')));
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    }
  }

  Future<void> _convert(BuildContext context, WidgetRef ref) async {
    final messenger = ScaffoldMessenger.of(context);
    try {
      final invoice =
          await ref.read(quotesRepositoryProvider).convertToInvoice(quote.id);
      final invoiceId =
          (invoice['id'] as String?) ?? (invoice['_id'] as String?);
      messenger.showSnackBar(
        SnackBar(
          content: Text('Facture ${invoice['number'] ?? ''} créée'),
          backgroundColor: AppColors.success,
        ),
      );
      if (context.mounted && invoiceId != null) {
        context.go('/invoices/$invoiceId');
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    }
  }
}
