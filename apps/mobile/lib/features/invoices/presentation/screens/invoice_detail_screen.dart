import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../core/utils/formatters.dart';
import '../../domain/models/invoice_model.dart';
import '../providers/invoices_provider.dart';
import '../widgets/status_badge.dart';

class InvoiceDetailScreen extends ConsumerWidget {
  final String invoiceId;

  const InvoiceDetailScreen({super.key, required this.invoiceId});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final invoiceAsync = ref.watch(invoiceDetailProvider(invoiceId));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Facture'),
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {},
          ),
        ],
      ),
      body: invoiceAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, color: AppColors.error, size: 48),
              const SizedBox(height: AppSpacing.md),
              Text('Facture introuvable', style: Theme.of(context).textTheme.titleMedium),
            ],
          ),
        ),
        data: (invoice) => _InvoiceDetailContent(invoice: invoice),
      ),
    );
  }
}

class _InvoiceDetailContent extends ConsumerWidget {
  final InvoiceModel invoice;

  const _InvoiceDetailContent({required this.invoice});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppSpacing.screenPaddingH),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Header(invoice: invoice),
          const SizedBox(height: AppSpacing.lg),
          _CustomerSection(invoice: invoice),
          const SizedBox(height: AppSpacing.lg),
          _LineItemsSection(invoice: invoice),
          const SizedBox(height: AppSpacing.lg),
          _TotalsSection(invoice: invoice),
          const SizedBox(height: AppSpacing.xl),
          _ActionButtons(invoice: invoice),
          const SizedBox(height: AppSpacing.xxxl),
        ],
      ),
    );
  }
}

class _Header extends StatelessWidget {
  final InvoiceModel invoice;
  const _Header({required this.invoice});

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
                invoice.number,
                style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                AppFormatters.formatDateFull(invoice.createdAt),
                style: Theme.of(context).textTheme.bodySmall,
              ),
            ],
          ),
          InvoiceStatusBadge(status: invoice.status),
        ],
      ),
    );
  }
}

class _CustomerSection extends StatelessWidget {
  final InvoiceModel invoice;
  const _CustomerSection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Client', style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
                  invoice.customerName.substring(0, 1).toUpperCase(),
                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                ),
              ),
              const SizedBox(width: AppSpacing.md),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(invoice.customerName,
                      style: Theme.of(context).textTheme.titleMedium),
                  if (invoice.customerPhone != null)
                    Text(
                      AppFormatters.formatPhone(invoice.customerPhone!),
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
  final InvoiceModel invoice;
  const _LineItemsSection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Articles', style: Theme.of(context).textTheme.titleMedium?.copyWith(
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
              _LineItemHeader(),
              const Divider(height: 1),
              ...invoice.lineItems.asMap().entries.map((e) => Column(
                children: [
                  _LineItemRow(item: e.value),
                  if (e.key < invoice.lineItems.length - 1)
                    const Divider(height: 1),
                ],
              )),
            ],
          ),
        ),
      ],
    );
  }
}

class _LineItemHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.sm,
      ),
      child: Row(
        children: [
          const Expanded(flex: 3, child: Text('Article',
              style: TextStyle(color: AppColors.textMutedDark, fontSize: 12))),
          const Expanded(child: Text('Qté',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.textMutedDark, fontSize: 12))),
          const Expanded(flex: 2, child: Text('Prix unit.',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.textMutedDark, fontSize: 12))),
          const Expanded(flex: 2, child: Text('Total',
              textAlign: TextAlign.right,
              style: TextStyle(color: AppColors.textMutedDark, fontSize: 12))),
        ],
      ),
    );
  }
}

class _LineItemRow extends StatelessWidget {
  final InvoiceLineItem item;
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
          Expanded(flex: 3, child: Text(item.name,
              style: Theme.of(context).textTheme.bodyMedium,
              overflow: TextOverflow.ellipsis)),
          Expanded(child: Text(item.quantity.toString(),
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(flex: 2, child: Text(
              AppFormatters.formatAmount(item.unitPrice),
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(flex: 2, child: Text(
              AppFormatters.formatAmount(item.total),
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
  final InvoiceModel invoice;
  const _TotalsSection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.cardDark,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.borderDark),
      ),
      child: Column(
        children: [
          if (invoice.tax > 0) ...[
            _TotalRow(label: 'Sous-total', value: AppFormatters.formatXOF(invoice.subtotal)),
            const SizedBox(height: AppSpacing.sm),
            _TotalRow(label: 'TVA', value: AppFormatters.formatXOF(invoice.tax)),
            const Divider(height: AppSpacing.lg),
          ],
          _TotalRow(
            label: 'Total',
            value: AppFormatters.formatXOF(invoice.total),
            isTotal: true,
          ),
        ],
      ),
    );
  }
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isTotal;

  const _TotalRow({required this.label, required this.value, this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: isTotal
              ? Theme.of(context).textTheme.titleMedium
              : Theme.of(context).textTheme.bodyMedium?.copyWith(
                  color: AppColors.textSecondaryDark),
        ),
        Text(
          value,
          style: isTotal
              ? Theme.of(context).textTheme.titleLarge?.copyWith(
                  color: AppColors.primary, fontWeight: FontWeight.w700)
              : Theme.of(context).textTheme.bodyMedium,
        ),
      ],
    );
  }
}

class _ActionButtons extends ConsumerWidget {
  final InvoiceModel invoice;
  const _ActionButtons({required this.invoice});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Column(
      children: [
        if (invoice.status != InvoiceStatus.paid && invoice.status != InvoiceStatus.cancelled)
          ElevatedButton.icon(
            icon: const Icon(Icons.check_circle_outline, size: 18),
            label: const Text('Marquer comme payée'),
            onPressed: () async {
              await ref.read(invoicesProvider.notifier).markPaid(invoice.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Facture marquée comme payée'),
                    backgroundColor: AppColors.success,
                  ),
                );
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.success),
          ),
        const SizedBox(height: AppSpacing.md),
        OutlinedButton.icon(
          icon: const Icon(Icons.send_outlined, size: 18),
          label: const Text('Envoyer par WhatsApp'),
          onPressed: () async {
            try {
              await ref.read(invoicesRepositoryProvider).sendWhatsApp(invoice.id);
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Facture envoyée par WhatsApp')),
                );
              }
            } catch (e) {
              if (context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
                );
              }
            }
          },
        ),
      ],
    );
  }
}
