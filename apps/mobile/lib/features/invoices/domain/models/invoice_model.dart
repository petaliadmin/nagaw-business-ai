enum InvoiceStatus { draft, sent, paid, overdue, cancelled }

extension InvoiceStatusX on InvoiceStatus {
  String get label {
    switch (this) {
      case InvoiceStatus.draft:
        return 'Brouillon';
      case InvoiceStatus.sent:
        return 'Envoyée';
      case InvoiceStatus.paid:
        return 'Payée';
      case InvoiceStatus.overdue:
        return 'En retard';
      case InvoiceStatus.cancelled:
        return 'Annulée';
    }
  }
}

InvoiceStatus statusFromString(String s) {
  switch (s.toLowerCase()) {
    case 'sent':
      return InvoiceStatus.sent;
    case 'paid':
      return InvoiceStatus.paid;
    case 'overdue':
      return InvoiceStatus.overdue;
    case 'cancelled':
      return InvoiceStatus.cancelled;
    default:
      return InvoiceStatus.draft;
  }
}

class InvoiceLineItem {
  final String name;
  final int quantity;
  final double unitPrice;
  final double total;

  const InvoiceLineItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  factory InvoiceLineItem.fromJson(Map<String, dynamic> json) {
    return InvoiceLineItem(
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
    );
  }
}

class InvoiceModel {
  final String id;
  final String number;
  final String customerId;
  final String customerName;
  final String? customerPhone;
  final List<InvoiceLineItem> lineItems;
  final double subtotal;
  final double tax;
  final double total;
  final String currency;
  final InvoiceStatus status;
  final String language;
  final DateTime createdAt;
  final DateTime? dueDate;
  final DateTime? paidAt;

  const InvoiceModel({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    this.customerPhone,
    required this.lineItems,
    required this.subtotal,
    required this.tax,
    required this.total,
    required this.currency,
    required this.status,
    required this.language,
    required this.createdAt,
    this.dueDate,
    this.paidAt,
  });

  factory InvoiceModel.fromJson(Map<String, dynamic> json) {
    final items = (json['lineItems'] as List<dynamic>? ?? [])
        .map((e) => InvoiceLineItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return InvoiceModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      number: json['number'] as String? ?? '',
      customerId: json['customerId'] as String? ?? '',
      customerName: json['customerName'] as String? ?? '',
      customerPhone: json['customerPhone'] as String?,
      lineItems: items,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      tax: (json['tax'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'XOF',
      status: statusFromString(json['status'] as String? ?? 'draft'),
      language: json['language'] as String? ?? 'fr',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ?? DateTime.now(),
      dueDate: json['dueDate'] != null
          ? DateTime.tryParse(json['dueDate'] as String)
          : null,
      paidAt: json['paidAt'] != null
          ? DateTime.tryParse(json['paidAt'] as String)
          : null,
    );
  }
}
