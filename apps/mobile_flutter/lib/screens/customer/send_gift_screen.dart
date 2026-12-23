import 'dart:math';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';

import 'package:gifts_and_more/data/nigerian_locations.dart';
import 'package:gifts_and_more/models/models.dart';
import 'package:gifts_and_more/providers/auth_provider.dart';
import 'package:gifts_and_more/providers/cart_provider.dart';
import 'package:gifts_and_more/services/mock_store.dart';
import 'package:gifts_and_more/services/supabase_service.dart';
import 'package:gifts_and_more/widgets/curved_header.dart';
import 'package:gifts_and_more/widgets/feedback_dialog.dart';

class SendGiftScreen extends StatefulWidget {
  final String? productId;

  const SendGiftScreen({super.key, this.productId});

  @override
  State<SendGiftScreen> createState() => _SendGiftScreenState();
}

class _SendGiftScreenState extends State<SendGiftScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _houseCtrl = TextEditingController();
  final _cityCtrl = TextEditingController();
  final _noteCtrl = TextEditingController();

  String? _selectedState;
  String? _selectedLga;
  bool _submitting = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _houseCtrl.dispose();
    _cityCtrl.dispose();
    _noteCtrl.dispose();
    super.dispose();
  }

  Future<void> _pickOption({
    required String title,
    required List<String> options,
    required ValueChanged<String> onSelected,
  }) async {
    await showDialog<void>(
      context: context,
      builder: (ctx) => Dialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 460, maxWidth: 380),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  title,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleLarge
                      ?.copyWith(fontWeight: FontWeight.bold),
                ),
              ),
              const Divider(),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: options.length,
                  itemBuilder: (_, i) => ListTile(
                    title: Text(options[i]),
                    onTap: () {
                      Navigator.of(ctx).pop();
                      onSelected(options[i]);
                    },
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    if (_selectedState == null || _selectedState!.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Notice',
        message: 'State is required',
        type: FeedbackType.warning,
      );
      return;
    }
    if (_selectedLga == null || _selectedLga!.isEmpty) {
      await showFeedbackDialog(
        context,
        title: 'Notice',
        message: 'Local Government Area is required',
        type: FeedbackType.warning,
      );
      return;
    }

    setState(() => _submitting = true);
    try {
      final cart = context.read<CartProvider>();
      final auth = context.read<AuthProvider>();
      final user = auth.currentUser;
      final finalAmount = cart.cartTotal > 0 ? cart.cartTotal : 5000.0;
      final String orderId;
      if (!auth.isDemoSession && SupabaseService.isReady) {
        final remoteOrder = await SupabaseService.createOrder(
          items: cart.items,
          totalAmount: finalAmount,
          recipientName: _nameCtrl.text.trim(),
          recipientEmail: _emailCtrl.text.trim(),
          recipientPhone: _phoneCtrl.text.trim(),
          addressLine1: _houseCtrl.text.trim(),
          city: _cityCtrl.text.trim(),
          lga: _selectedLga!,
          state: _selectedState!,
          notes: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
        );
        if (remoteOrder == null) {
          throw Exception('Failed to create order.');
        }
        orderId = remoteOrder.id;
      } else {
        final randomCode =
            List.generate(9, (_) => Random().nextInt(36).toRadixString(36))
                .join()
                .toUpperCase();
        orderId = 'ORD-$randomCode';

        await MockStore.instance.createOrder(
          OrderModel(
            id: orderId,
            userId: user?.id ?? 'u-demo',
            userName: user?.fullName ?? 'Guest User',
            items: cart.items
                .map((item) => OrderItem(
                      productId: item.productId,
                      productName: item.name,
                      quantity: item.quantity,
                      price: item.price,
                      image: item.image ?? '',
                    ))
                .toList(),
            totalAmount: finalAmount,
            status: 'placed',
            createdAt: DateTime.now().toIso8601String(),
            shippingAddress:
                '${_houseCtrl.text.trim()}, ${_cityCtrl.text.trim()}, $_selectedLga, $_selectedState',
            recipientName: _nameCtrl.text.trim(),
            recipientPhone: _phoneCtrl.text.trim(),
            notes: _noteCtrl.text.trim().isEmpty ? null : _noteCtrl.text.trim(),
            timeline: [
              OrderTimelineEvent(
                status: 'placed',
                date: DateTime.now().toIso8601String(),
                note: 'Order submitted, awaiting payment',
              ),
            ],
          ),
        );
      }

      await Future.delayed(const Duration(milliseconds: 500));
      if (!mounted) return;
      context.push(
        '/checkout/payment?orderId=${Uri.encodeComponent(orderId)}&amount=${finalAmount.toStringAsFixed(0)}',
      );
    } catch (_) {
      if (mounted) {
        await showFeedbackDialog(
          context,
          title: 'Error',
          message: 'Failed to process checkout. Please try again.',
          type: FeedbackType.error,
        );
      }
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final states = nigerianLocations.keys.toList();
    final lgas = _selectedState != null
        ? (nigerianLocations[_selectedState!] ?? const <String>[])
        : const <String>[];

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
                  'Checkout',
                  style: theme.textTheme.headlineSmall?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          Expanded(
            child: Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.all(16),
                children: [
                  Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Recipient Info',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _nameCtrl,
                            decoration:
                                const InputDecoration(labelText: 'Full Name'),
                            validator: (v) => (v == null || v.trim().isEmpty)
                                ? 'Recipient Name is required'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _emailCtrl,
                            keyboardType: TextInputType.emailAddress,
                            decoration:
                                const InputDecoration(labelText: 'Email'),
                            validator: (v) {
                              final text = v?.trim() ?? '';
                              if (!RegExp(r'^[^@]+@[^@]+\.[^@]+$')
                                  .hasMatch(text)) {
                                return 'Invalid email';
                              }
                              return null;
                            },
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _phoneCtrl,
                            keyboardType: TextInputType.phone,
                            decoration: const InputDecoration(
                                labelText: 'Phone Number'),
                            validator: (v) => (v == null || v.trim().length < 10)
                                ? 'Phone number is required'
                                : null,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Card(
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(20)),
                    child: Padding(
                      padding: const EdgeInsets.all(20),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'Delivery Address',
                            style: theme.textTheme.titleMedium
                                ?.copyWith(fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 16),
                          TextFormField(
                            controller: _houseCtrl,
                            decoration: const InputDecoration(
                              labelText: 'House / Building Number & Street',
                            ),
                            validator: (v) => (v == null || v.trim().length < 6)
                                ? 'House/Building number is required'
                                : null,
                          ),
                          const SizedBox(height: 14),
                          InkWell(
                            onTap: () => _pickOption(
                              title: 'Select State',
                              options: states,
                              onSelected: (st) => setState(() {
                                _selectedState = st;
                                _selectedLga = null;
                              }),
                            ),
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'State',
                                suffixIcon: Icon(Icons.keyboard_arrow_down),
                              ),
                              child: Text(_selectedState ?? ''),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: InkWell(
                                  onTap: () {
                                    if (_selectedState == null) {
                                      showFeedbackDialog(
                                        context,
                                        title: 'Notice',
                                        message: 'Please select a State first',
                                        type: FeedbackType.info,
                                      );
                                      return;
                                    }
                                    _pickOption(
                                      title: 'Select LGA',
                                      options: lgas,
                                      onSelected: (lga) =>
                                          setState(() => _selectedLga = lga),
                                    );
                                  },
                                  child: InputDecorator(
                                    decoration: const InputDecoration(
                                      labelText: 'LGA',
                                      suffixIcon:
                                          Icon(Icons.keyboard_arrow_down),
                                    ),
                                    child: Text(
                                      _selectedLga ?? '',
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: TextFormField(
                                  controller: _cityCtrl,
                                  decoration:
                                      const InputDecoration(labelText: 'City'),
                                  validator: (v) =>
                                      (v == null || v.trim().isEmpty)
                                          ? 'City is required'
                                          : null,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          TextFormField(
                            controller: _noteCtrl,
                            maxLines: 2,
                            decoration: const InputDecoration(
                              labelText: 'Gift Note (Optional)',
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: _submitting ? null : _submit,
                    child: _submitting
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text('Continue to Payment'),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
