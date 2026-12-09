import 'package:equatable/equatable.dart';

class ReceiptItem extends Equatable {
  final String name;
  final String hsn;
  final int qty;
  final double rate;
  final double amount;

  const ReceiptItem({
    required this.name,
    required this.hsn,
    required this.qty,
    required this.rate,
    required this.amount,
  });

  factory ReceiptItem.fromJson(Map<String, dynamic> json) {
    return ReceiptItem(
      name: (json['item_name'] ?? json['name'])?.toString() ?? '',
      hsn: json['hsn']?.toString() ?? '996331',
      qty: (json['quantity'] as num?)?.toInt() ?? (json['qty'] as num?)?.toInt() ?? 1,
      rate: (json['unit_price'] as num?)?.toDouble() ?? (json['rate'] as num?)?.toDouble() ?? 0.0,
      amount: (json['line_total'] as num?)?.toDouble() ?? (json['amount'] as num?)?.toDouble() ?? 0.0,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'hsn': hsn,
      'qty': qty,
      'rate': rate,
      'amount': amount,
    };
  }

  @override
  List<Object?> get props => [name, hsn, qty, rate, amount];
}

class OrderReceiptModel extends Equatable {
  final String invoiceNumber;
  final String date;
  final String company;
  final String gstin;
  final String fssaiLicence;
  final String outlet;
  final String customerName;
  final String tokenNo;
  final List<ReceiptItem> items;
  final double subtotal;
  final double discount;
  final double packingCharge;
  final double taxableValue;
  final double cgst;
  final double sgst;
  final double netPayable;
  final String modeOfPayment;
  final String footer;

  const OrderReceiptModel({
    required this.invoiceNumber,
    required this.date,
    required this.company,
    required this.gstin,
    required this.fssaiLicence,
    required this.outlet,
    required this.customerName,
    required this.tokenNo,
    required this.items,
    this.subtotal = 0.0,
    required this.discount,
    required this.packingCharge,
    required this.taxableValue,
    required this.cgst,
    required this.sgst,
    required this.netPayable,
    required this.modeOfPayment,
    required this.footer,
  });

  factory OrderReceiptModel.fromJson(Map<String, dynamic> json) {
    final header = json['receipt_header'] as Map<String, dynamic>? ?? const {};
    final customer = json['customer'] as Map<String, dynamic>? ?? const {};
    final summary = json['financial_summary'] as Map<String, dynamic>? ?? const {};
    final taxBreakup = json['tax_breakup'] as Map<String, dynamic>? ?? const {};

    final cgstVal = (summary['cgst_2_5'] as num?)?.toDouble() ??
        (json['cgst_2_5_percent'] as num?)?.toDouble() ??
        (taxBreakup['cgst_2_point_5_percent'] as num?)?.toDouble() ??
        0.0;
    final sgstVal = (summary['sgst_2_5'] as num?)?.toDouble() ??
        (json['sgst_2_5_percent'] as num?)?.toDouble() ??
        (taxBreakup['sgst_2_point_5_percent'] as num?)?.toDouble() ??
        0.0;

    final parsedItems = (json['items'] as List<dynamic>?)
            ?.map((it) => ReceiptItem.fromJson(it as Map<String, dynamic>))
            .toList() ??
        const [];
    final computedSubtotal = parsedItems.fold(0.0, (sum, it) => sum + it.amount);

    return OrderReceiptModel(
      invoiceNumber: (header['invoice_number'] ?? json['invoice_number'])?.toString() ?? 'INV-HLD-000000',
      date: (header['date'] ?? json['date_time'] ?? json['date'])?.toString() ?? '',
      company: (header['brand'] ?? json['brand_name'] ?? json['company'])?.toString() ?? 'HALDIRAM FOODS INTERNATIONAL',
      gstin: (header['gstin'] ?? json['gstin'])?.toString() ?? '07AAACH1234F1Z5',
      fssaiLicence: (header['fssai_license'] ?? json['fssai_license'] ?? json['fssai_licence'])?.toString() ?? '10014011001234',
      outlet: (header['outlet'] ?? json['store_name'] ?? json['outlet'])?.toString() ?? 'Haldiram Restaurant',
      customerName: (customer['name'] ?? json['customer_name'])?.toString() ?? 'Valued Customer',
      tokenNo: (json['token_number'] ?? json['token_no'])?.toString() ?? 'T-01',
      items: parsedItems,
      subtotal: (summary['subtotal'] as num?)?.toDouble() ??
          (json['subtotal'] as num?)?.toDouble() ??
          computedSubtotal,
      discount: (summary['discount_applied'] as num?)?.toDouble() ??
          (json['discount'] as num?)?.toDouble() ??
          0.0,
      packingCharge: (summary['packaging_fee'] as num?)?.toDouble() ??
          (json['packaging_charge'] as num?)?.toDouble() ??
          (json['packing_charge'] as num?)?.toDouble() ??
          0.0,
      taxableValue: (summary['subtotal'] as num?)?.toDouble() ??
          (json['taxable_value'] as num?)?.toDouble() ??
          0.0,
      cgst: cgstVal,
      sgst: sgstVal,
      netPayable: (summary['grand_total'] as num?)?.toDouble() ??
          (json['grand_total'] as num?)?.toDouble() ??
          (json['net_payable'] as num?)?.toDouble() ??
          0.0,
      modeOfPayment: (summary['tender_paid'] ?? json['payment_mode'] ?? json['mode_of_payment'])?.toString() ?? 'ONLINE PREPAID',
      footer: (json['footer_message'] ?? json['footer_note'] ?? json['footer'])?.toString() ??
          "Thank you for dining with Haldiram. All items 100% Pure Vegetarian.",
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'invoice_number': invoiceNumber,
      'date': date,
      'company': company,
      'gstin': gstin,
      'fssai_licence': fssaiLicence,
      'outlet': outlet,
      'customer_name': customerName,
      'token_no': tokenNo,
      'items': items.map((e) => e.toJson()).toList(),
      'discount': discount,
      'packing_charge': packingCharge,
      'taxable_value': taxableValue,
      'tax_breakup': {
        'cgst_2_point_5_percent': cgst,
        'sgst_2_point_5_percent': sgst,
      },
      'net_payable': netPayable,
      'mode_of_payment': modeOfPayment,
      'footer': footer,
    };
  }

  @override
  List<Object?> get props => [
        invoiceNumber,
        date,
        company,
        gstin,
        fssaiLicence,
        outlet,
        customerName,
        tokenNo,
        items,
        discount,
        packingCharge,
        taxableValue,
        cgst,
        sgst,
        netPayable,
        modeOfPayment,
        footer,
      ];
}
