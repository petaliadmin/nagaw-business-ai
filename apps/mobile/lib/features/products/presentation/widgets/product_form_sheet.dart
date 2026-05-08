import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_spacing.dart';
import '../../../../l10n/generated/app_localizations.dart';
import '../../domain/models/product_model.dart';
import '../providers/products_provider.dart';

class ProductFormSheet extends ConsumerStatefulWidget {
  final ProductModel? existing;
  const ProductFormSheet({super.key, this.existing});

  @override
  ConsumerState<ProductFormSheet> createState() => _ProductFormSheetState();
}

class _ProductFormSheetState extends ConsumerState<ProductFormSheet> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _description;
  late final TextEditingController _price;
  late final TextEditingController _unit;
  late final TextEditingController _stock;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    final p = widget.existing;
    _name = TextEditingController(text: p?.name ?? '');
    _description = TextEditingController(text: p?.description ?? '');
    _price = TextEditingController(
      text: p != null ? p.unitPrice.toStringAsFixed(0) : '',
    );
    _unit = TextEditingController(text: p?.unit ?? '');
    _stock = TextEditingController(text: p?.stock?.toString() ?? '');
  }

  @override
  void dispose() {
    _name.dispose();
    _description.dispose();
    _price.dispose();
    _unit.dispose();
    _stock.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _saving = true);

    final notifier = ref.read(productsProvider.notifier);
    final name = _name.text.trim();
    final description = _description.text.trim();
    final price = double.parse(_price.text.trim().replaceAll(' ', ''));
    final unit = _unit.text.trim().isEmpty ? null : _unit.text.trim();
    final stock = int.tryParse(_stock.text.trim());

    if (widget.existing == null) {
      await notifier.create(ProductModel(
        id: '',
        name: name,
        description: description.isEmpty ? null : description,
        unitPrice: price,
        currency: 'XOF',
        unit: unit,
        stock: stock,
        isActive: true,
        createdAt: DateTime.now(),
      ));
    } else {
      await notifier.update(widget.existing!.id, {
        'name': name,
        if (description.isNotEmpty) 'description': description,
        'unitPrice': price,
        if (unit != null) 'unit': unit,
        if (stock != null) 'stock': stock,
      });
    }

    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isEdit = widget.existing != null;

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.lg,
          AppSpacing.xl,
        ),
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // ── Sheet handle ───────────────────────────────────────────────
              Center(
                child: Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: AppColors.borderDark,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                isEdit ? l10n.productsFormEdit : l10n.productsAddNew,
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: AppSpacing.lg),

              // ── Nom ────────────────────────────────────────────────────────
              TextFormField(
                controller: _name,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  labelText: l10n.productsName,
                  prefixIcon: const Icon(Icons.inventory_2_outlined, size: 18),
                ),
                validator: (v) =>
                    (v == null || v.trim().isEmpty) ? l10n.productsNameRequired : null,
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Description ────────────────────────────────────────────────
              TextFormField(
                controller: _description,
                decoration: InputDecoration(
                  labelText: l10n.productsDescription,
                  prefixIcon: const Icon(Icons.notes_outlined, size: 18),
                  alignLabelWithHint: true,
                ),
                maxLines: 2,
                textCapitalization: TextCapitalization.sentences,
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Prix ───────────────────────────────────────────────────────
              TextFormField(
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(decimal: false),
                decoration: InputDecoration(
                  labelText: l10n.productsPrice,
                  prefixIcon: const Icon(Icons.payments_outlined, size: 18),
                ),
                validator: (v) {
                  if (v == null || v.trim().isEmpty) return l10n.productsNameRequired;
                  final n = double.tryParse(v.trim().replaceAll(' ', ''));
                  if (n == null || n < 0) return l10n.productsPriceInvalid;
                  return null;
                },
              ),
              const SizedBox(height: AppSpacing.md),

              // ── Unité + Stock ──────────────────────────────────────────────
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: TextFormField(
                      controller: _unit,
                      decoration: InputDecoration(
                        labelText: l10n.productsUnit,
                        hintText: 'kg, pièce…',
                        prefixIcon:
                            const Icon(Icons.straighten_outlined, size: 18),
                      ),
                    ),
                  ),
                  const SizedBox(width: AppSpacing.md),
                  Expanded(
                    child: TextFormField(
                      controller: _stock,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        labelText: l10n.productsStock,
                        prefixIcon: const Icon(Icons.warehouse_outlined, size: 18),
                      ),
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return null;
                        if (int.tryParse(v.trim()) == null) {
                          return l10n.productsPriceInvalid;
                        }
                        return null;
                      },
                    ),
                  ),
                ],
              ),
              const SizedBox(height: AppSpacing.xl),

              // ── Submit ─────────────────────────────────────────────────────
              FilledButton(
                onPressed: _saving ? null : _save,
                style: FilledButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  padding:
                      const EdgeInsets.symmetric(vertical: AppSpacing.md),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          color: Colors.white,
                          strokeWidth: 2,
                        ),
                      )
                    : Text(isEdit ? l10n.actionSave : l10n.productsAddNew),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
