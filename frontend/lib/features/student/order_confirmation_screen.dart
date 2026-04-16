// lib/features/student/order_confirmation_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/order_model.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);

class OrderConfirmationScreen extends StatefulWidget {
  final Order order;
  const OrderConfirmationScreen({super.key, required this.order});

  @override
  State<OrderConfirmationScreen> createState() =>
      _OrderConfirmationScreenState();
}

class _OrderConfirmationScreenState extends State<OrderConfirmationScreen>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  Duration _remaining = Duration.zero;
  bool _isWaitingForReady = true;
  late AnimationController _bounceController;
  late Animation<double> _bounceAnimation;

  @override
  void initState() {
    super.initState();
    _bounceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );
    _bounceAnimation = CurvedAnimation(
      parent: _bounceController,
      curve: Curves.elasticOut,
    );
    _bounceController.forward();
    _startCountdown();
  }

  void _startCountdown() {
    _updateRemaining();
    _timer =
        Timer.periodic(const Duration(seconds: 1), (_) => _updateRemaining());
  }

  void _updateRemaining() {
    final now = DateTime.now();
    final readyAt = widget.order.readyAtDate;  // ✅ Use local getter
    final expiresAt = widget.order.expiresAtDate;  // ✅ Use local getter
  
    if (now.isBefore(readyAt)) {
      setState(() {
        _isWaitingForReady = true;
        _remaining = readyAt.difference(now);
      });
    } else {
      final remaining = expiresAt.difference(now);
      if (remaining.isNegative) {
        _timer?.cancel();
        setState(() {
          _isWaitingForReady = false;
          _remaining = Duration.zero;
        });
      } else {
        setState(() {
          _isWaitingForReady = false;
          _remaining = remaining;
        });
      }
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _bounceController.dispose();
    super.dispose();
  }

  Color _countdownColor() {
    if (_isWaitingForReady) return _orange;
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

  String _formatTime(DateTime dt) {
    final hour =
        dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final color = _countdownColor();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        automaticallyImplyLeading: false,
        title: const Text('Order Confirmed'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
        child: Column(
          children: [
            // Animated success checkmark
            ScaleTransition(
              scale: _bounceAnimation,
              child: Container(
                width: 100,
                height: 100,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _green.withOpacity(0.9),
                      _green,
                    ],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: _green.withOpacity(0.4),
                      blurRadius: 24,
                      offset: const Offset(0, 8),
                    ),
                  ],
                ),
                child: const Icon(Icons.check_rounded,
                    color: Colors.white, size: 56),
              ),
            ),
            const SizedBox(height: 20),
            const Text(
              'Order Placed! 🎉',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: _heading,
                letterSpacing: -0.5,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              'Order #${order.id}',
              style: const TextStyle(color: _subtitle, fontSize: 14),
            ),
            const SizedBox(height: 28),

            // Ready time + countdown card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.07),
                    blurRadius: 16,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                children: [
                  // Ready by time
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: _orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: const Icon(Icons.access_time_rounded,
                              color: _orange, size: 24),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Ready for Pickup at',
                                  style: TextStyle(
                                      color: _subtitle, fontSize: 12)),
                              Text(
                                _formatTime(order.readyAtDate),
                                style: const TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: _orange,
                                  letterSpacing: -1,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),

                  // Divider
                  Divider(height: 1, color: Colors.grey.shade100),

                  // Countdown
                  Padding(
                    padding: const EdgeInsets.all(20),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: color.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Icon(
                            _isWaitingForReady
                                ? Icons.soup_kitchen_rounded
                                : Icons.hourglass_bottom_rounded,
                            color: color,
                            size: 24,
                          ),
                        ),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                _isWaitingForReady
                                    ? 'Food ready in'
                                    : 'Pick up within',
                                style: const TextStyle(
                                    color: _subtitle, fontSize: 12),
                              ),
                              Text(
                                _remaining == Duration.zero &&
                                        !_isWaitingForReady
                                    ? 'Expired!'
                                    : _formatDuration(_remaining),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.w800,
                                  color: color,
                                  letterSpacing: -1,
                                ),
                              ),
                              Text(
                                _isWaitingForReady
                                    ? 'Head to the outlet around ${_formatTime(order.readyAtDate)}'
                                    : 'Late pickup = penalty!',
                                style: TextStyle(
                                    color: color.withOpacity(0.8),
                                    fontSize: 11),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 16),

            // OTP card
            if (order.pickupOtp != null)
              Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [
                      _orange.withOpacity(0.08),
                      _orange.withOpacity(0.04),
                    ],
                  ),
                  borderRadius: BorderRadius.circular(20),
                  border:
                      Border.all(color: _orange.withOpacity(0.3), width: 1.5),
                ),
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: _orange.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(Icons.key_rounded,
                              color: _orange, size: 18),
                        ),
                        const SizedBox(width: 10),
                        const Text(
                          'Your Pickup OTP',
                          style: TextStyle(
                            color: _orange,
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      order.pickupOtp!.split('').join('  '),
                      style: const TextStyle(
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 8,
                        color: _orange,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 8),
                      decoration: BoxDecoration(
                        color: _orange.withOpacity(0.08),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Show this OTP to the outlet manager when collecting your order',
                        textAlign: TextAlign.center,
                        style: TextStyle(color: _orange, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

            const SizedBox(height: 16),

            // Payment summary card
            Container(
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 3),
                  ),
                ],
              ),
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _SummaryRow(
                    label: 'Total Amount',
                    value: '₹${order.totalAmount.toStringAsFixed(2)}',
                    valueColor: _orange,
                    isBold: true,
                  ),
                  Divider(height: 20, color: Colors.grey.shade100),
                  _SummaryRow(
                    label: 'Payment Mode',
                    value: order.paymentMode,
                  ),
                  const SizedBox(height: 8),
                  _SummaryRow(
                    label: 'Payment Status',
                    value: order.paymentStatus,
                    valueColor: order.paymentStatus == 'PAID'
                        ? _green
                        : const Color(0xFFF59E0B),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            // Actions
            ElevatedButton.icon(
              onPressed: () => context.go('/student/orders'),
              icon: const Icon(Icons.receipt_long_rounded, size: 18),
              label: const Text('Track My Order'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => context.go('/student/home'),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final Color? valueColor;
  final bool isBold;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.valueColor,
    this.isBold = false,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label,
            style: const TextStyle(color: _subtitle, fontSize: 13)),
        Text(
          value,
          style: TextStyle(
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
            fontSize: isBold ? 16 : 13,
            color: valueColor ?? _heading,
          ),
        ),
      ],
    );
  }
}
