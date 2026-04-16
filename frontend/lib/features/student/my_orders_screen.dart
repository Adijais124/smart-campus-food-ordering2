// lib/features/student/my_orders_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/order_model.dart';
import 'student_provider.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);

class MyOrdersScreen extends ConsumerWidget {
  const MyOrdersScreen({super.key});

  Color _statusColor(String status) => switch (status) {
        'PLACED' => const Color(0xFF0EA5E9),
        'PREPARING' => const Color(0xFFF59E0B),
        'READY' => _green,
        'PICKED' => _subtitle,
        'EXPIRED' => const Color(0xFFEF4444),
        _ => _subtitle,
      };

  IconData _statusIcon(String status) => switch (status) {
        'PLACED' => Icons.receipt_long_rounded,
        'PREPARING' => Icons.soup_kitchen_rounded,
        'READY' => Icons.check_circle_rounded,
        'PICKED' => Icons.done_all_rounded,
        'EXPIRED' => Icons.cancel_rounded,
        _ => Icons.help_outline_rounded,
      };

  String _statusLabel(String status) => switch (status) {
        'PLACED' => 'Order Placed',
        'PREPARING' => 'Preparing',
        'READY' => 'Ready for Pickup!',
        'PICKED' => 'Picked Up',
        'EXPIRED' => 'Expired',
        _ => status,
      };

  String _formatTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min $period';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ordersAsync = ref.watch(myOrdersProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        title: const Text('My Orders'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () => ref.invalidate(myOrdersProvider),
          ),
        ],
      ),
      body: ordersAsync.when(
        data: (orders) {
          if (orders.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    padding: const EdgeInsets.all(28),
                    decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.receipt_long_outlined,
                        size: 56, color: Colors.grey.shade400),
                  ),
                  const SizedBox(height: 20),
                  const Text('No orders yet!',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w700,
                          color: _heading)),
                  const SizedBox(height: 6),
                  const Text('Your order history will appear here',
                      style: TextStyle(color: _subtitle, fontSize: 13)),
                  const SizedBox(height: 24),
                  SizedBox(
                    width: 160,
                    height: 46,
                    child: ElevatedButton(
                      onPressed: () => context.go('/student/home'),
                      child: const Text('Order Now'),
                    ),
                  ),
                ],
              ),
            );
          }

          final sorted = [...orders]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return RefreshIndicator(
            color: _orange,
            onRefresh: () async => ref.invalidate(myOrdersProvider),
            child: ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
              itemCount: sorted.length,
              itemBuilder: (context, index) {
                final order = sorted[index];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 14),
                  child: _OrderCard(
                    order: order,
                    statusColor: _statusColor(order.status),
                    statusIcon: _statusIcon(order.status),
                    statusLabel: _statusLabel(order.status),
                    formatTime: _formatTime,
                  ),
                );
              },
            ),
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(color: _orange)),
        error: (err, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 48, color: _subtitle),
                const SizedBox(height: 12),
                const Text('Could not load orders',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: _heading)),
                const SizedBox(height: 4),
                Text('$err',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _subtitle, fontSize: 12)),
                const SizedBox(height: 20),
                SizedBox(
                  width: 140,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(myOrdersProvider),
                    child: const Text('Retry'),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final Order order;
  final Color statusColor;
  final IconData statusIcon;
  final String statusLabel;
  final String Function(DateTime) formatTime;

  const _OrderCard({
    required this.order,
    required this.statusColor,
    required this.statusIcon,
    required this.statusLabel,
    required this.formatTime,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  Timer? _timer;
  Duration _remaining = Duration.zero;

  @override
  void initState() {
    super.initState();
    if (widget.order.status == 'READY') _startTimer();
  }

  void _startTimer() {
    _updateRemaining();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
  }

  void _updateRemaining() {
    // ✅ Use the local DateTime getter
    final remaining = widget.order.expiresAtDate.difference(DateTime.now());
    if (remaining.isNegative) {
      _timer?.cancel();
      setState(() => _remaining = Duration.zero);
    } else {
      setState(() => _remaining = remaining);
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Color _countdownColor() {
    final minutes = _remaining.inMinutes;
    if (minutes > 10) return _green;
    if (minutes >= 5) return const Color(0xFFF59E0B);
    return const Color(0xFFEF4444);
  }

  String _formatDuration(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isReady = order.status == 'READY';
    final countdownColor = _countdownColor();

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: isReady
            ? Border.all(color: countdownColor.withOpacity(0.6), width: 2)
            : null,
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
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: widget.statusColor.withOpacity(0.06),
              borderRadius: const BorderRadius.only(
                topLeft: Radius.circular(20),
                topRight: Radius.circular(20),
              ),
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: widget.statusColor.withOpacity(0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(widget.statusIcon,
                      color: widget.statusColor, size: 18),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.statusLabel,
                        style: TextStyle(
                            color: widget.statusColor,
                            fontWeight: FontWeight.w700,
                            fontSize: 14),
                      ),
                      Text(
                        'Order #${order.id}',
                        style: const TextStyle(
                            color: _subtitle, fontSize: 12),
                      ),
                    ],
                  ),
                ),
                Text(
                  widget.formatTime(order.createdAt is DateTime
                      ? order.createdAt as DateTime
                      : DateTime.tryParse(order.createdAt.toString()) ??
                          DateTime.now()),
                  style:
                      const TextStyle(color: _subtitle, fontSize: 12),
                ),
              ],
            ),
          ),

          // Body
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Text(
                      '₹${order.totalAmount.toStringAsFixed(0)}',
                      style: const TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: _heading),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: Colors.grey.shade100,
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(order.paymentMode,
                          style: const TextStyle(
                              color: _subtitle,
                              fontSize: 11,
                              fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: order.paymentStatus == 'PAID'
                            ? _green.withOpacity(0.1)
                            : Color(0xFFF59E0B).withOpacity(0.1),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        order.paymentStatus,
                        style: TextStyle(
                            color: order.paymentStatus == 'PAID'
                                ? _green
                                : const Color(0xFFF59E0B),
                            fontWeight: FontWeight.w600,
                            fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    const Icon(Icons.access_time_rounded,
                        size: 13, color: _subtitle),
                    const SizedBox(width: 4),
                    Text(
                      'Ready by ${widget.formatTime(order.readyAtDate)}',
                      style:
                          const TextStyle(color: _subtitle, fontSize: 12),
                    ),
                  ],
                ),

                // READY state — countdown + OTP
                if (isReady) ...[
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: countdownColor.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                          color: countdownColor.withOpacity(0.3)),
                    ),
                    child: Row(
                      children: [
                        Icon(Icons.timer_rounded,
                            color: countdownColor, size: 20),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                '🍽️ Food is ready — go pick it up!',
                                style: TextStyle(
                                    color: countdownColor,
                                    fontWeight: FontWeight.w700,
                                    fontSize: 13),
                              ),
                              Text(
                                _remaining == Duration.zero
                                    ? 'Time expired!'
                                    : 'Expires in ${_formatDuration(_remaining)}',
                                style: TextStyle(
                                    color: countdownColor,
                                    fontSize: 12),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  if (order.pickupOtp != null) ...[
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          vertical: 16, horizontal: 20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            _orange.withOpacity(0.08),
                            _orange.withOpacity(0.04)
                          ],
                        ),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                            color: _orange.withOpacity(0.3), width: 1.5),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color: _orange.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(Icons.key_rounded,
                                color: _orange, size: 18),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Text('Your Pickup OTP',
                                    style: TextStyle(
                                        color: _orange,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600)),
                                Text(
                                  order.pickupOtp!
                                      .split('')
                                      .join('  '),
                                  style: const TextStyle(
                                    fontSize: 28,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: 4,
                                    color: _orange,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const Text('Show to\noutlet',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                  color: _subtitle,
                                  fontSize: 11)),
                        ],
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
