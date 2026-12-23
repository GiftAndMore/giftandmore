import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/services/formatters.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class PaymentScreen extends StatefulWidget {
  final String orderId;
  final double amount;

  const PaymentScreen({
    super.key,
    required this.orderId,
    required this.amount,
  });

  @override
  State<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends State<PaymentScreen> {
  String _paymentMethod = 'card';
  bool _loading = false;

  Future<void> _handlePayment() async {
    setState(() => _loading = true);
    try {
      final isDemo = context.read<AuthProvider>().isDemoSession;
      final client = SupabaseService.client;
      if (!isDemo && client != null && client.auth.currentUser != null) {
        final intentRes = await client.functions.invoke(
          'create_payment_intent',
          body: {
            'order_id': widget.orderId,
            'amount': widget.amount,
            'provider': _paymentMethod,
          },
        );
        final intentData = intentRes.data;
        if (intentData is Map && intentData['paymentId'] != null) {
          await client.functions.invoke(
            'payment_webhook',
            body: {
              'paymentId': intentData['paymentId'],
              'status': 'succeeded',
            },
          );
          if (!mounted) return;
          context.read<CartProvider>().clearCart();
          setState(() => _loading = false);
          await showFeedbackDialog(
            context,
            title: 'Success',
            message: 'Payment confirmed!',
            type: FeedbackType.success,
            actions: [
              FeedbackAction(
                text: 'Track Order',
                onPressed: () => context.go('/orders/${widget.orderId}'),
              ),
            ],
          );
          return;
        }
        throw Exception('Payment gateway is not configured yet.');
      }

      await Future.delayed(const Duration(seconds: 2));
      await MockStore.instance.updateOrderStatus(
        widget.orderId,
        'confirmed',
        note: 'Payment confirmed via $_paymentMethod',
      );

      if (!mounted) return;
      context.read<CartProvider>().clearCart();
      setState(() => _loading = false);

      await showFeedbackDialog(
        context,
        title: 'Success',
        message: 'Payment confirmed!',
        type: FeedbackType.success,
        actions: [
          FeedbackAction(
            text: 'Track Order',
            onPressed: () => context.go('/orders/${widget.orderId}'),
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      setState(() => _loading = false);
      await showFeedbackDialog(
        context,
        title: 'Error',
        message: e.toString(),
        type: FeedbackType.error,
      );
    }
  }

  Widget _methodTile({
    required String value,
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    final scheme = Theme.of(context).colorScheme;
    final selected = _paymentMethod == value;
    return Card(
      color: selected ? scheme.primaryContainer : scheme.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: selected ? scheme.primary : Colors.transparent,
          width: 1.2,
        ),
      ),
      child: RadioListTile<String>(
        value: value,
        title: Row(
          children: [
            Icon(icon, size: 22),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(fontWeight: FontWeight.w600)),
                  Text(
                    subtitle,
                    style: Theme.of(context)
                        .textTheme
                        .bodySmall
                        ?.copyWith(color: scheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final displayId = widget.orderId.length > 8
        ? widget.orderId.substring(0, 8)
        : widget.orderId;

    return Scaffold(
      body: Column(
        children: [
          CurvedHeader(
            radius: 30,
            padding: const EdgeInsets.fromLTRB(8, 10, 20, 18),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.white),
                  onPressed: () => context.pop(),
                ),
                Text(
                  'Payment',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      children: [
                        Text(
                          'Total Amount',
                          style: theme.textTheme.titleMedium
                              ?.copyWith(color: scheme.onSurfaceVariant),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          formatNaira(widget.amount),
                          style: theme.textTheme.displaySmall?.copyWith(
                            fontWeight: FontWeight.bold,
                            color: scheme.primary,
                          ),
                        ),
                        const Padding(
                          padding: EdgeInsets.symmetric(vertical: 12),
                          child: Divider(),
                        ),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('Order ID',
                                style:
                                    TextStyle(color: scheme.onSurfaceVariant)),
                            Text('#$displayId',
                                style: const TextStyle(
                                    fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),
                Text(
                  'Select Payment Method',
                  style: theme.textTheme.titleMedium
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                RadioGroup<String>(
                  groupValue: _paymentMethod,
                  onChanged: (v) {
                    if (v != null) setState(() => _paymentMethod = v);
                  },
                  child: Column(
                    children: [
                      _methodTile(
                        value: 'card',
                        icon: Icons.credit_card_outlined,
                        title: 'Pay with Card',
                        subtitle: 'Visa, Mastercard, Verve',
                      ),
                      const SizedBox(height: 10),
                      _methodTile(
                        value: 'transfer',
                        icon: Icons.account_balance_outlined,
                        title: 'Bank Transfer',
                        subtitle: 'Transfer to generated account',
                      ),
                      const SizedBox(height: 10),
                      _methodTile(
                        value: 'ussd',
                        icon: Icons.phone_android_outlined,
                        title: 'USSD',
                        subtitle: '*737#, *901#, etc.',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                FilledButton(
                  style: FilledButton.styleFrom(
                      minimumSize: const Size(double.infinity, 54)),
                  onPressed: _loading ? null : _handlePayment,
                  child: _loading
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text('Pay ${formatNaira(widget.amount)}'),
                ),
                const SizedBox(height: 18),
                Text(
                  'Secured by Flutterwave / Paystack',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall
                      ?.copyWith(color: scheme.outline),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
