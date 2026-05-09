import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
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
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          color: AppColors.textPrimary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Text(
          'Détail facture',
          style: GoogleFonts.inter(
            color: AppColors.textPrimary,
            fontSize: 18,
            fontWeight: FontWeight.w600,
          ),
        ),
        centerTitle: true,
      ),
      body: invoiceAsync.when(
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.primary),
        ),
        error: (e, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 72,
                height: 72,
                decoration: const BoxDecoration(
                  color: AppColors.errorBg,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.error_outline_rounded,
                    color: AppColors.error, size: 36),
              ),
              const SizedBox(height: AppSpacing.md),
              Text('Facture introuvable',
                  style: GoogleFonts.inter(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary)),
            ],
          ),
        ),
        data: (invoice) => _InvoiceDetailContent(invoice: invoice),
      ),
    );
  }
}

class _InvoiceDetailContent extends ConsumerStatefulWidget {
  final InvoiceModel invoice;

  const _InvoiceDetailContent({required this.invoice});

  @override
  ConsumerState<_InvoiceDetailContent> createState() =>
      _InvoiceDetailContentState();
}

class _InvoiceDetailContentState
    extends ConsumerState<_InvoiceDetailContent> {
  bool _isLoading = false;

  bool get _canAct =>
      widget.invoice.status != InvoiceStatus.paid &&
      widget.invoice.status != InvoiceStatus.cancelled;

  Future<void> _relancer() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    try {
      await ref
          .read(invoicesRepositoryProvider)
          .sendWhatsApp(widget.invoice.id);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Rappel envoyé via WhatsApp'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(
          content: Text('Erreur: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _partager() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    try {
      final bytes = await ref
          .read(invoicesRepositoryProvider)
          .downloadPdf(widget.invoice.id);
      final dir = await getTemporaryDirectory();
      final file = File('${dir.path}/${widget.invoice.number}.pdf');
      await file.writeAsBytes(bytes);
      await Share.shareXFiles(
        [XFile(file.path, mimeType: 'application/pdf')],
        subject: widget.invoice.number,
      );
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) {
        messenger.showSnackBar(
          const SnackBar(content: Text('Téléchargement PDF bientôt disponible')),
        );
      } else {
        messenger.showSnackBar(
          SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
        );
      }
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _markPaid() async {
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isLoading = true);
    try {
      await ref
          .read(invoicesProvider.notifier)
          .markPaid(widget.invoice.id);
      messenger.showSnackBar(
        const SnackBar(
          content: Text('Facture marquée comme payée'),
          backgroundColor: AppColors.success,
        ),
      );
    } catch (e) {
      messenger.showSnackBar(
        SnackBar(content: Text('Erreur: $e'), backgroundColor: AppColors.error),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final invoice = widget.invoice;
    return Stack(
      children: [
        SingleChildScrollView(
          padding: const EdgeInsets.only(
            left: AppSpacing.screenPaddingH,
            right: AppSpacing.screenPaddingH,
            bottom: 100,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: AppSpacing.sm),
              _HeaderCard(invoice: invoice),
              const SizedBox(height: AppSpacing.md),
              _AmountCard(invoice: invoice),
              const SizedBox(height: AppSpacing.md),
              _ClientSection(invoice: invoice),
              const SizedBox(height: AppSpacing.md),
              _LineItemsSection(invoice: invoice),
              const SizedBox(height: AppSpacing.md),
              _TotalsSection(invoice: invoice),
              const SizedBox(height: AppSpacing.md),
              _PaymentTimeline(invoice: invoice),
              if (_canAct) ...[
                const SizedBox(height: AppSpacing.md),
                _MarkPaidButton(onTap: _markPaid, isLoading: _isLoading),
              ],
            ],
          ),
        ),
        Positioned(
          left: 0,
          right: 0,
          bottom: 0,
          child: _BottomActionBar(
            onRelancer: _canAct ? _relancer : null,
            onModifier: _canAct
                ? () => ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Modification bientôt disponible')),
                    )
                : null,
            onPartager: _partager,
            isLoading: _isLoading,
          ),
        ),
      ],
    );
  }
}

class _HeaderCard extends StatelessWidget {
  final InvoiceModel invoice;
  const _HeaderCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.number,
                  style: GoogleFonts.inter(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  AppFormatters.formatDateFull(invoice.createdAt),
                  style: GoogleFonts.inter(
                    fontSize: 13,
                    color: AppColors.textMuted,
                  ),
                ),
                if (invoice.dueDate != null) ...[
                  const SizedBox(height: 2),
                  Text(
                    AppFormatters.formatDueDate(invoice.dueDate!),
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: invoice.status == InvoiceStatus.overdue
                          ? AppColors.error
                          : AppColors.textSecondary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
              ],
            ),
          ),
          InvoiceStatusBadge(status: invoice.status),
        ],
      ),
    );
  }
}

class _AmountCard extends StatelessWidget {
  final InvoiceModel invoice;
  const _AmountCard({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: AppColors.balanceGradient,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Montant total',
            style: GoogleFonts.inter(
              fontSize: 13,
              color: Colors.white.withValues(alpha: 0.7),
            ),
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            AppFormatters.formatXOF(invoice.total),
            style: GoogleFonts.inter(
              fontSize: 32,
              fontWeight: FontWeight.w700,
              color: Colors.white,
              letterSpacing: -0.5,
            ),
          ),
          if (invoice.tax > 0) ...[
            const SizedBox(height: 4),
            Text(
              'dont TVA ${AppFormatters.formatXOF(invoice.tax)}',
              style: GoogleFonts.inter(
                fontSize: 12,
                color: Colors.white.withValues(alpha: 0.6),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ClientSection extends StatelessWidget {
  final InvoiceModel invoice;
  const _ClientSection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Client',
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: AppColors.primaryLight,
              borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
            ),
            alignment: Alignment.center,
            child: Text(
              invoice.customerName.substring(0, 1).toUpperCase(),
              style: GoogleFonts.inter(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  invoice.customerName,
                  style: GoogleFonts.inter(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                if (invoice.customerPhone != null)
                  Text(
                    AppFormatters.formatPhone(invoice.customerPhone!),
                    style: GoogleFonts.inter(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                    ),
                  ),
              ],
            ),
          ),
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: AppColors.background,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.phone_outlined,
                size: 18, color: AppColors.primary),
          ),
        ],
      ),
    );
  }
}

class _LineItemsSection extends StatelessWidget {
  final InvoiceModel invoice;
  const _LineItemsSection({required this.invoice});

  @override
  Widget build(BuildContext context) {
    return _SectionCard(
      title: 'Articles',
      child: Column(
        children: [
          const _LineItemHeader(),
          ...invoice.lineItems.asMap().entries.map((e) => Column(
                children: [
                  const Divider(height: 1, color: AppColors.border),
                  _LineItemRow(item: e.value),
                ],
              )),
        ],
      ),
    );
  }
}

class _LineItemHeader extends StatelessWidget {
  const _LineItemHeader();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.sm),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Text('Article',
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            child: Text('Qté',
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500)),
          ),
          Expanded(
            flex: 2,
            child: Text('Total',
                textAlign: TextAlign.right,
                style: GoogleFonts.inter(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500)),
          ),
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
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.name,
                    style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary),
                    overflow: TextOverflow.ellipsis),
                Text(AppFormatters.formatXOF(item.unitPrice),
                    style: GoogleFonts.inter(
                        fontSize: 12, color: AppColors.textMuted)),
              ],
            ),
          ),
          Expanded(
            child: Text(item.quantity.toString(),
                textAlign: TextAlign.center,
                style: GoogleFonts.inter(
                    fontSize: 14, color: AppColors.textSecondary)),
          ),
          Expanded(
            flex: 2,
            child: Text(AppFormatters.formatXOF(item.total),
                textAlign: TextAlign.right,
                style: GoogleFonts.inter(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary)),
          ),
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
    return _SectionCard(
      title: 'Récapitulatif',
      child: Column(
        children: [
          if (invoice.tax > 0) ...[
            _TotalRow(
              label: 'Sous-total',
              value: AppFormatters.formatXOF(invoice.subtotal),
            ),
            const SizedBox(height: AppSpacing.sm),
            _TotalRow(
              label: 'TVA',
              value: AppFormatters.formatXOF(invoice.tax),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(vertical: AppSpacing.sm),
              child: Divider(height: 1, color: AppColors.border),
            ),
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

  const _TotalRow(
      {required this.label, required this.value, this.isTotal = false});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style: GoogleFonts.inter(
            fontSize: isTotal ? 15 : 14,
            fontWeight: isTotal ? FontWeight.w600 : FontWeight.w400,
            color: isTotal ? AppColors.textPrimary : AppColors.textSecondary,
          ),
        ),
        Text(
          value,
          style: GoogleFonts.inter(
            fontSize: isTotal ? 16 : 14,
            fontWeight: isTotal ? FontWeight.w700 : FontWeight.w500,
            color: isTotal ? AppColors.primary : AppColors.textPrimary,
          ),
        ),
      ],
    );
  }
}

class _PaymentTimeline extends StatelessWidget {
  final InvoiceModel invoice;
  const _PaymentTimeline({required this.invoice});

  @override
  Widget build(BuildContext context) {
    final steps = _buildSteps(invoice.status);
    return _SectionCard(
      title: 'Suivi du paiement',
      child: Column(
        children: steps.asMap().entries.map((e) {
          final isLast = e.key == steps.length - 1;
          return _TimelineStep(
            step: e.value,
            isLast: isLast,
          );
        }).toList(),
      ),
    );
  }

  List<_StepData> _buildSteps(InvoiceStatus status) {
    return [
      _StepData(
        label: 'Acompte',
        subtitle: '30%',
        state: status == InvoiceStatus.draft
            ? _StepState.pending
            : _StepState.done,
      ),
      _StepData(
        label: 'Tranche 2',
        subtitle: '40%',
        state: status == InvoiceStatus.paid
            ? _StepState.done
            : status == InvoiceStatus.sent || status == InvoiceStatus.overdue
                ? _StepState.active
                : _StepState.pending,
      ),
      _StepData(
        label: 'Solde',
        subtitle: '30%',
        state: status == InvoiceStatus.paid
            ? _StepState.done
            : _StepState.pending,
      ),
    ];
  }
}

enum _StepState { done, active, pending }

class _StepData {
  final String label;
  final String subtitle;
  final _StepState state;
  const _StepData(
      {required this.label, required this.subtitle, required this.state});
}

class _TimelineStep extends StatelessWidget {
  final _StepData step;
  final bool isLast;
  const _TimelineStep({required this.step, required this.isLast});

  Color get _dotColor {
    switch (step.state) {
      case _StepState.done:
        return AppColors.success;
      case _StepState.active:
        return AppColors.primary;
      case _StepState.pending:
        return AppColors.border;
    }
  }

  Color get _lineColor =>
      step.state == _StepState.done ? AppColors.success : AppColors.border;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 20,
                  height: 20,
                  decoration: BoxDecoration(
                    color: _dotColor,
                    shape: BoxShape.circle,
                  ),
                  child: step.state == _StepState.done
                      ? const Icon(Icons.check_rounded,
                          size: 12, color: Colors.white)
                      : step.state == _StepState.active
                          ? Container(
                              margin: const EdgeInsets.all(4),
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            )
                          : null,
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      color: _lineColor,
                      margin: const EdgeInsets.symmetric(vertical: 2),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : AppSpacing.md),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    step.label,
                    style: GoogleFonts.inter(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: step.state == _StepState.pending
                          ? AppColors.textMuted
                          : AppColors.textPrimary,
                    ),
                  ),
                  Text(
                    step.subtitle,
                    style: GoogleFonts.inter(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ),
          Text(
            step.state == _StepState.done
                ? 'Reçu'
                : step.state == _StepState.active
                    ? 'En attente'
                    : 'À venir',
            style: GoogleFonts.inter(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: step.state == _StepState.done
                  ? AppColors.success
                  : step.state == _StepState.active
                      ? AppColors.primary
                      : AppColors.textMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class _MarkPaidButton extends StatelessWidget {
  final VoidCallback onTap;
  final bool isLoading;
  const _MarkPaidButton({required this.onTap, required this.isLoading});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      height: 52,
      child: ElevatedButton.icon(
        icon: isLoading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(
                    strokeWidth: 2, color: Colors.white),
              )
            : const Icon(Icons.check_circle_outline_rounded, size: 20),
        label: Text(
          'Marquer comme payée',
          style: GoogleFonts.inter(fontWeight: FontWeight.w600),
        ),
        onPressed: isLoading ? null : onTap,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.success,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
          ),
        ),
      ),
    );
  }
}

class _BottomActionBar extends StatelessWidget {
  final VoidCallback? onRelancer;
  final VoidCallback? onModifier;
  final VoidCallback? onPartager;
  final bool isLoading;

  const _BottomActionBar({
    this.onRelancer,
    this.onModifier,
    this.onPartager,
    required this.isLoading,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        AppSpacing.screenPaddingH,
        AppSpacing.md,
        AppSpacing.screenPaddingH,
        AppSpacing.md + MediaQuery.of(context).padding.bottom,
      ),
      decoration: BoxDecoration(
        color: AppColors.surface,
        boxShadow: AppColors.cardShadow,
      ),
      child: Row(
        children: [
          Expanded(
            child: _ActionButton(
              icon: Icons.notifications_outlined,
              label: 'Relancer',
              onTap: onRelancer,
              isPrimary: true,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _ActionButton(
              icon: Icons.edit_outlined,
              label: 'Modifier',
              onTap: onModifier,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: _ActionButton(
              icon: Icons.share_outlined,
              label: 'Partager',
              onTap: onPartager,
            ),
          ),
        ],
      ),
    );
  }
}

class _ActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback? onTap;
  final bool isPrimary;

  const _ActionButton({
    required this.icon,
    required this.label,
    this.onTap,
    this.isPrimary = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDisabled = onTap == null;
    final bgColor = isPrimary
        ? (isDisabled ? AppColors.border : AppColors.primary)
        : AppColors.background;
    final fgColor = isPrimary
        ? Colors.white
        : (isDisabled ? AppColors.textMuted : AppColors.textPrimary);

    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 20, color: fgColor),
              const SizedBox(height: 4),
              Text(
                label,
                style: GoogleFonts.inter(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: fgColor,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  final String title;
  final Widget child;
  const _SectionCard({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
        boxShadow: AppColors.cardShadow,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: GoogleFonts.inter(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textSecondary,
              letterSpacing: 0.3,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          child,
        ],
      ),
    );
  }
}
