import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../../core/constants/app_colors.dart';
import '../../domain/models/order_receipt.dart';
import '../blocs/order/order_cubit.dart';
import '../blocs/order/order_state.dart';

class OrderReceiptSheet extends StatefulWidget {
  final dynamic orderId;

  const OrderReceiptSheet({super.key, required this.orderId});

  static Future<void> show(BuildContext context, dynamic orderId) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => OrderReceiptSheet(orderId: orderId),
    );
  }

  @override
  State<OrderReceiptSheet> createState() => _OrderReceiptSheetState();
}

class _OrderReceiptSheetState extends State<OrderReceiptSheet> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<OrderCubit>().loadReceipt(widget.orderId);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.sizeOf(context).height * 0.88,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const SizedBox(height: 10),
          Container(
            width: 40,
            height: 4,
            decoration: BoxDecoration(
              color: Colors.grey.shade300,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
            child: Row(
              children: [
                const Icon(Icons.receipt_long_rounded, color: AppColors.primary),
                const SizedBox(width: 8),
                const Expanded(
                  child: Text(
                    'TAX INVOICE / CASH MEMO',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w900,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1, color: AppColors.border),
          Flexible(
            child: BlocBuilder<OrderCubit, OrderState>(
              builder: (context, state) {
                if (state.isReceiptLoading) {
                  return const Padding(
                    padding: EdgeInsets.all(40),
                    child: Center(
                      child: CircularProgressIndicator(color: AppColors.primary),
                    ),
                  );
                }

                final receipt = state.currentReceipt;
                if (receipt == null) {
                  return Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.receipt_outlined, size: 42, color: AppColors.textMuted),
                        const SizedBox(height: 10),
                        const Text(
                          'Unable to load receipt right now.',
                          style: TextStyle(color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 12),
                        ElevatedButton(
                          onPressed: () => context.read<OrderCubit>().loadReceipt(widget.orderId),
                          child: const Text('Retry'),
                        ),
                      ],
                    ),
                  );
                }

                return _buildReceiptBody(receipt);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReceiptBody(OrderReceiptModel receipt) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: Column(
              children: [
                Text(
                  receipt.company,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  receipt.outlet,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'GSTIN: ${receipt.gstin}  •  FSSAI: ${receipt.fssaiLicence}',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 11, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppColors.creamBg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: AppColors.border),
            ),
            child: Column(
              children: [
                _kvRow('Invoice #', receipt.invoiceNumber),
                _kvRow('Date & Time', receipt.date),
                _kvRow('Token', receipt.tokenNo),
                _kvRow('Customer', receipt.customerName),
                _kvRow('Payment Mode', receipt.modeOfPayment),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Itemized Tax Breakdown',
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              border: Border.all(color: AppColors.border),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Column(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                  decoration: const BoxDecoration(
                    color: AppColors.creamBg,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(10)),
                  ),
                  child: const Row(
                    children: [
                      Expanded(
                        flex: 4,
                        child: Text('Item (HSN)', style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        flex: 1,
                        child: Text('Qty', textAlign: TextAlign.center, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('Rate', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                      Expanded(
                        flex: 2,
                        child: Text('Amt', textAlign: TextAlign.right, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w800)),
                      ),
                    ],
                  ),
                ),
                ...receipt.items.map(
                  (it) => Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 4,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(it.name, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600)),
                              Text('HSN: ${it.hsn}', style: TextStyle(fontSize: 10, color: Colors.grey.shade600)),
                            ],
                          ),
                        ),
                        Expanded(
                          flex: 1,
                          child: Text('${it.qty}', textAlign: TextAlign.center, style: const TextStyle(fontSize: 12)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('₹${it.rate.toStringAsFixed(2)}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 11)),
                        ),
                        Expanded(
                          flex: 2,
                          child: Text('₹${it.amount.toStringAsFixed(2)}', textAlign: TextAlign.right, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (receipt.subtotal > 0) _kvRow('Subtotal', '₹${receipt.subtotal.toStringAsFixed(2)}'),
          if (receipt.discount > 0) _kvRow('Discount', '-₹${receipt.discount.toStringAsFixed(2)}', valueColor: AppColors.vegGreen),
          _kvRow('Taxable Value', '₹${receipt.taxableValue.toStringAsFixed(2)}'),
          _kvRow('CGST (2.5%)', '₹${receipt.cgst.toStringAsFixed(2)}'),
          _kvRow('SGST (2.5%)', '₹${receipt.sgst.toStringAsFixed(2)}'),
          if (receipt.packingCharge > 0) _kvRow('Packaging Charge', '₹${receipt.packingCharge.toStringAsFixed(2)}'),
          const Divider(height: 20, color: AppColors.border),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Grand Total',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w900, color: AppColors.textPrimary),
              ),
              Text(
                '₹${receipt.netPayable.toStringAsFixed(2)}',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: AppColors.primary),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: const Color(0xFF86EFAC)),
            ),
            child: Text(
              receipt.footer,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Color(0xFF166534)),
            ),
          ),
          const SizedBox(height: 10),
        ],
      ),
    );
  }

  Widget _kvRow(String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(fontSize: 12, color: Colors.grey.shade700)),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w700,
                color: valueColor ?? AppColors.textPrimary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
