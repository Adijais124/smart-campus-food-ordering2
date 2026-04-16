// lib/features/student/cart_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'student_provider.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);

class CartScreen extends ConsumerWidget {
  const CartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cart = ref.watch(cartProvider);
    final cartNotifier = ref.read(cartProvider.notifier);
    final selectedSlot = ref.watch(selectedSlotProvider);
    final paymentMode = ref.watch(paymentModeProvider);
    final orderState = ref.watch(orderNotifierProvider);
    final currentOutletId = ref.watch(currentOutletIdProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('Your Cart'),
        actions: [
          if (cart.isNotEmpty)
            TextButton(
              onPressed: () => cartNotifier.clear(),
              child: const Text('Clear all',
                  style: TextStyle(color: const Color(0xFFEF4444), fontSize: 13)),
            ),
        ],
      ),
      body: cart.isEmpty
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.shopping_cart_outlined,
                        size: 56, color: Colors.grey.shade400),
                  ),
                  const SizedBox(height: 20),
                  const Text('Your cart is empty',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _heading)),
                  const SizedBox(height: 6),
                  const Text('Add items from the menu to get started',
                      style: TextStyle(color: _subtitle, fontSize: 13)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 160,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => context.pop(),
                      child: const Text('Browse Menu'),
                    ),
                  ),
                ],
              ),
            )
          : ListView(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
              children: [
                // Cart items card
                Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(20),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.06),
                          blurRadius: 12,
                          offset: const Offset(0, 4))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                        child: Row(
                          children: [
                            const Icon(Icons.shopping_bag_outlined,
                                color: _orange, size: 18),
                            const SizedBox(width: 8),
                            const Text('Order Items',
                                style: TextStyle(
                                    fontWeight: FontWeight.w700,
                                    fontSize: 15,
                                    color: _heading)),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: _orange.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: Text(
                                '${cart.fold(0, (s, c) => s + c.quantity)} items',
                                style: const TextStyle(
                                    color: _orange,
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700),
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 1),
                      ...cart.asMap().entries.map((entry) {
                        final i = entry.key;
                        final cartItem = entry.value;
                        return Column(
                          children: [
                            Padding(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 14),
                              child: Row(
                                children: [
                                  // Item image placeholder
                                  Container(
                                    width: 48,
                                    height: 48,
                                    decoration: BoxDecoration(
                                      color: _orange.withOpacity(0.08),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(Icons.fastfood_rounded,
                                        color: _orange, size: 22),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(cartItem.item.name,
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w600,
                                                fontSize: 14,
                                                color: _heading)),
                                        const SizedBox(height: 2),
                                        Text(
                                            '₹${cartItem.item.price.toStringAsFixed(0)} each',
                                            style: const TextStyle(
                                                color: _subtitle,
                                                fontSize: 12)),
                                      ],
                                    ),
                                  ),
                                  // Quantity stepper
                                  Container(
                                    decoration: BoxDecoration(
                                      border:
                                          Border.all(color: Colors.grey.shade200),
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        InkWell(
                                          onTap: () => cartNotifier
                                              .decreaseItem(cartItem.item.id),
                                          borderRadius: const BorderRadius.only(
                                            topLeft: Radius.circular(9),
                                            bottomLeft: Radius.circular(9),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            child: const Icon(
                                                Icons.remove_rounded,
                                                size: 16,
                                                color: _orange),
                                          ),
                                        ),
                                        Container(
                                          width: 32,
                                          alignment: Alignment.center,
                                          child: Text(
                                            '${cartItem.quantity}',
                                            style: const TextStyle(
                                                fontWeight: FontWeight.w700,
                                                fontSize: 14,
                                                color: _heading),
                                          ),
                                        ),
                                        InkWell(
                                          onTap: () =>
                                              cartNotifier.addItem(cartItem.item),
                                          borderRadius: const BorderRadius.only(
                                            topRight: Radius.circular(9),
                                            bottomRight: Radius.circular(9),
                                          ),
                                          child: Container(
                                            padding: const EdgeInsets.all(6),
                                            child: const Icon(
                                                Icons.add_rounded,
                                                size: 16,
                                                color: _orange),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  SizedBox(
                                    width: 56,
                                    child: Text(
                                      '₹${(cartItem.item.price * cartItem.quantity).toStringAsFixed(0)}',
                                      textAlign: TextAlign.right,
                                      style: const TextStyle(
                                          fontWeight: FontWeight.w700,
                                          fontSize: 14,
                                          color: _heading),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (i < cart.length - 1)
                              Divider(
                                  height: 1,
                                  indent: 16,
                                  endIndent: 16,
                                  color: Colors.grey.shade100),
                          ],
                        );
                      }),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Selected slot
                if (selectedSlot != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 8,
                            offset: const Offset(0, 2))
                      ],
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(10),
                          decoration: BoxDecoration(
                            color: _green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: const Icon(Icons.access_time_rounded,
                              color: _green, size: 20),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Pickup Slot',
                                  style: TextStyle(
                                      color: _subtitle,
                                      fontSize: 11,
                                      fontWeight: FontWeight.w600)),
                              Text(
                                  '${selectedSlot.startTime} – ${selectedSlot.endTime}',
                                  style: const TextStyle(
                                      fontWeight: FontWeight.w700,
                                      color: _heading,
                                      fontSize: 14)),
                            ],
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: _green.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: const Text('Selected',
                              style: TextStyle(
                                  color: _green,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700)),
                        ),
                      ],
                    ),
                  ),

                const SizedBox(height: 16),

                // Payment mode
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Payment Method',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15,
                              color: _heading)),
                      const SizedBox(height: 12),
                      Row(
                        children: [
                          Expanded(
                            child: _PaymentOption(
                              label: 'Online Pay',
                              sublabel: 'UPI / Cards',
                              icon: Icons.phone_android_rounded,
                              selected: paymentMode == 'ONLINE',
                              onTap: () => ref
                                  .read(paymentModeProvider.notifier)
                                  .set('ONLINE'),
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _PaymentOption(
                              label: 'Cash',
                              sublabel: 'Pay at pickup',
                              icon: Icons.payments_outlined,
                              selected: paymentMode == 'COD',
                              onTap: () => ref
                                  .read(paymentModeProvider.notifier)
                                  .set('COD'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Price summary
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(
                          color: Colors.black.withOpacity(0.05),
                          blurRadius: 8,
                          offset: const Offset(0, 2))
                    ],
                  ),
                  child: Column(
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Subtotal',
                              style:
                                  TextStyle(color: _subtitle, fontSize: 14)),
                          Text(
                              '₹${cartNotifier.total.toStringAsFixed(2)}',
                              style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _heading)),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: const [
                          Text('Handling Fee',
                              style: TextStyle(color: _subtitle, fontSize: 14)),
                          Text('₹0.00',
                              style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 14,
                                  color: _green)),
                        ],
                      ),
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        child: Divider(color: Colors.grey.shade100),
                      ),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          const Text('Total',
                              style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 18,
                                  color: _heading)),
                          Text(
                            '₹${cartNotifier.total.toStringAsFixed(2)}',
                            style: const TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                color: _orange),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),

                if (orderState is AsyncError)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.red.shade50,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: Colors.red.shade200),
                      ),
                      child: Row(
                        children: [
                          Icon(Icons.error_outline,
                              color: Colors.red.shade700, size: 18),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(
                              'Order failed: ${(orderState as AsyncError).error}',
                              style: TextStyle(
                                  color: Colors.red.shade700, fontSize: 13),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
      bottomNavigationBar: cart.isEmpty
          ? null
          : SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                child: ElevatedButton(
                  onPressed:
                      (orderState is AsyncLoading || selectedSlot == null)
                          ? null
                          : () async {
                              final order = await ref
                                  .read(orderNotifierProvider.notifier)
                                  .placeOrder(
                                    cartItems: cart,
                                    slotId: selectedSlot.id,
                                    paymentMode: paymentMode,
                                    outletId: currentOutletId,
                                  );
                              if (order != null && context.mounted) {
                                cartNotifier.clear();
                                context.go('/student/order-confirm',
                                    extra: order);
                              } else if (orderState is AsyncError &&
                                  context.mounted) {
                                final errMsg = orderState.error.toString();
                                final isClosedErr =
                                    errMsg.toLowerCase().contains('closed') ||
                                        errMsg
                                            .toLowerCase()
                                            .contains('currently closed');
                                ScaffoldMessenger.of(context).showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      isClosedErr
                                          ? '🔒 This outlet is currently closed.'
                                          : 'Order failed. Please try again.',
                                    ),
                                    backgroundColor: Colors.red.shade700,
                                    behavior: SnackBarBehavior.floating,
                                    shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10)),
                                    duration: const Duration(seconds: 4),
                                  ),
                                );
                              }
                            },
                  style: ElevatedButton.styleFrom(
                    disabledBackgroundColor: Colors.grey.shade300,
                    disabledForegroundColor: Colors.grey.shade600,
                  ),
                  child: orderState is AsyncLoading
                      ? const SizedBox(
                          height: 22,
                          width: 22,
                          child: CircularProgressIndicator(
                              color: Colors.white, strokeWidth: 2.5),
                        )
                      : Text(
                          selectedSlot == null
                              ? 'Select a pickup slot first'
                              : 'Place Order  →',
                          style: const TextStyle(
                              fontSize: 16, fontWeight: FontWeight.w700),
                        ),
                ),
              ),
            ),
    );
  }
}

class _PaymentOption extends StatelessWidget {
  final String label;
  final String sublabel;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _PaymentOption({
    required this.label,
    required this.sublabel,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        decoration: BoxDecoration(
          color: selected ? _orange : Colors.grey.shade50,
          border: Border.all(
              color: selected ? _orange : Colors.grey.shade200, width: 1.5),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Icon(icon,
                color: selected ? Colors.white : _subtitle, size: 22),
            const SizedBox(height: 6),
            Text(label,
                style: TextStyle(
                    color: selected ? Colors.white : _heading,
                    fontWeight: FontWeight.w700,
                    fontSize: 13)),
            Text(sublabel,
                style: TextStyle(
                    color: selected
                        ? Colors.white.withOpacity(0.8)
                        : _subtitle,
                    fontSize: 11)),
          ],
        ),
      ),
    );
  }
}
