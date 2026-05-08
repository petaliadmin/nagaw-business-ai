enum QuoteStatus { draft, sent, accepted, rejected, expired }

extension QuoteStatusX on QuoteStatus {
  String get label {
    switch (this) {
      case QuoteStatus.draft:
        return 'Brouillon';
      case QuoteStatus.sent:
        return 'Envoyé';
      case QuoteStatus.accepted:
        return 'Accepté';
      case QuoteStatus.rejected:
        return 'Refusé';
      case QuoteStatus.expired:
        return 'Expiré';
    }
  }
}

QuoteStatus quoteStatusFromString(String s) {
  switch (s.toLowerCase()) {
    case 'sent':
      return QuoteStatus.sent;
    case 'accepted':
      return QuoteStatus.accepted;
    case 'rejected':
      return QuoteStatus.rejected;
    case 'expired':
      return QuoteStatus.expired;
    default:
      return QuoteStatus.draft;
  }
}

class QuoteLineItem {
  final String name;
  final int quantity;
  final double unitPrice;
  final double total;

  const QuoteLineItem({
    required this.name,
    required this.quantity,
    required this.unitPrice,
    required this.total,
  });

  factory QuoteLineItem.fromJson(Map<String, dynamic> json) {
    return QuoteLineItem(
      name: json['name'] as String? ?? '',
      quantity: (json['quantity'] as num?)?.toInt() ?? 1,
      unitPrice: (json['unitPrice'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
    );
  }
}

class QuoteModel {
  final String id;
  final String number;
  final String customerId;
  final String customerName;
  final String? customerPhone;
  final List<QuoteLineItem> lineItems;
  final double subtotal;
  final double total;
  final String currency;
  final QuoteStatus status;
  final String language;
  final DateTime createdAt;
  final DateTime? validUntil;

  const QuoteModel({
    required this.id,
    required this.number,
    required this.customerId,
    required this.customerName,
    this.customerPhone,
    required this.lineItems,
    required this.subtotal,
    required this.total,
    required this.currency,
    required this.status,
    required this.language,
    required this.createdAt,
    this.validUntil,
  });

  factory QuoteModel.fromJson(Map<String, dynamic> json) {
    final items = (json['lineItems'] as List<dynamic>? ?? [])
        .map((e) => QuoteLineItem.fromJson(e as Map<String, dynamic>))
        .toList();
    return QuoteModel(
      id: json['id'] as String? ?? json['_id'] as String? ?? '',
      number: json['number'] as String? ?? '',
      customerId: (json['customerId'] is Map
              ? (json['customerId'] as Map)['_id']?.toString()
              : json['customerId']?.toString()) ??
          '',
      customerName: json['customerName'] as String? ?? '',
      customerPhone: json['customerPhone'] as String?,
      lineItems: items,
      subtotal: (json['subtotal'] as num?)?.toDouble() ?? 0,
      total: (json['total'] as num?)?.toDouble() ?? 0,
      currency: json['currency'] as String? ?? 'XOF',
      status: quoteStatusFromString(json['status'] as String? ?? 'draft'),
      language: json['language'] as String? ?? 'fr',
      createdAt: DateTime.tryParse(json['createdAt'] as String? ?? '') ??
          DateTime.now(),
      validUntil: json['validUntil'] != null
          ? DateTime.tryParse(json['validUntil'] as String)
          : null,
    );
  }
}
