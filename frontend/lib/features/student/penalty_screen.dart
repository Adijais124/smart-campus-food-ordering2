// lib/features/student/penalty_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_client.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);
const _red = Color(0xFFEF4444);
const _amber = Color(0xFFF59E0B);

final penaltyStatusProvider = FutureProvider<Map<String, dynamic>>((ref) async {
  final prefs = await SharedPreferences.getInstance();
  final userId = prefs.getString('userId') ?? '';
  if (userId.isEmpty) throw Exception('User ID not found');
  final response = await ApiClient.dio.get('/api/penalties/$userId/status');
  return Map<String, dynamic>.from(response.data);
});

class PenaltyScreen extends ConsumerStatefulWidget {
  const PenaltyScreen({super.key});

  @override
  ConsumerState<PenaltyScreen> createState() => _PenaltyScreenState();
}

class _PenaltyScreenState extends ConsumerState<PenaltyScreen> {
  bool _paying = false;

  Future<void> _payPenalty() async {
    setState(() => _paying = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      await ApiClient.dio.post('/api/penalties/$userId/pay', data: {
        'paymentMode': 'CASH',
      });
      await prefs.setString('accountStatus', 'ACTIVE');
      await prefs.setString('pendingPenalty', '0.0');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Text('Penalty paid! Your account is restored.'),
            ]),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        ref.invalidate(penaltyStatusProvider);
        context.go('/student/home');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Payment failed: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _paying = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final penaltyAsync = ref.watch(penaltyStatusProvider);

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(title: const Text('Penalty Details')),
      body: penaltyAsync.when(
        data: (data) {
          final pendingPenalty =
              double.tryParse(data['pendingPenalty']?.toString() ?? '0') ??
                  0.0;
          final noShowCount =
              int.tryParse(data['noShowCount']?.toString() ?? '0') ?? 0;
          final accountStatus = data['accountStatus']?.toString() ?? '';
          final hasPenalty = pendingPenalty > 0;
          final statusColor = hasPenalty ? _red : _green;

          return SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 40),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // Hero section
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.15),
                        blurRadius: 20,
                        offset: const Offset(0, 8),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      Container(
                        width: 88,
                        height: 88,
                        decoration: BoxDecoration(
                          color: statusColor.withOpacity(0.1),
                          shape: BoxShape.circle,
                          border: Border.all(
                              color: statusColor.withOpacity(0.3), width: 2),
                        ),
                        child: Icon(
                          hasPenalty
                              ? Icons.warning_amber_rounded
                              : Icons.shield_rounded,
                          size: 44,
                          color: statusColor,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Text(
                        hasPenalty
                            ? '₹${pendingPenalty.toStringAsFixed(2)} Pending'
                            : 'Account in Good Standing',
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: statusColor,
                          letterSpacing: -0.5,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        hasPenalty
                            ? 'Pay to unlock ordering'
                            : 'No penalties outstanding',
                        style:
                            const TextStyle(color: _subtitle, fontSize: 13),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 16),

                // Stats row
                Row(
                  children: [
                    Expanded(
                      child: _StatCard(
                        icon: Icons.block_rounded,
                        label: 'No-Shows',
                        value: '$noShowCount / 3',
                        color: noShowCount >= 2 ? _red : _amber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.account_circle_rounded,
                        label: 'Account',
                        value: accountStatus,
                        color: accountStatus == 'ACTIVE' ? _green : _amber,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _StatCard(
                        icon: Icons.currency_rupee_rounded,
                        label: 'Due',
                        value: '₹${pendingPenalty.toStringAsFixed(0)}',
                        color: hasPenalty ? _red : _green,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 16),

                // Info box
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: hasPenalty
                        ? Colors.orange.shade50
                        : Colors.green.shade50,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: hasPenalty
                          ? Colors.orange.shade200
                          : Colors.green.shade200,
                    ),
                  ),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(
                        hasPenalty
                            ? Icons.info_outline_rounded
                            : Icons.check_circle_outline_rounded,
                        color: hasPenalty
                            ? Colors.orange.shade700
                            : Colors.green.shade700,
                        size: 20,
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          hasPenalty
                              ? 'You must pay this penalty before placing new orders. Penalties are charged when you do not pick up a READY order within 30 minutes.'
                              : 'Your account is active. Keep picking up your orders on time to maintain your standing!',
                          style: TextStyle(
                            color: hasPenalty
                                ? Colors.orange.shade800
                                : Colors.green.shade800,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                // Pay button
                if (hasPenalty)
                  ElevatedButton.icon(
                    onPressed: _paying ? null : _payPenalty,
                    icon: _paying
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.payment_rounded, size: 20),
                    label: Text(
                      _paying
                          ? 'Processing...'
                          : 'Pay ₹${pendingPenalty.toStringAsFixed(2)} Now',
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _red,
                    ),
                  ),

                if (hasPenalty) const SizedBox(height: 10),
                TextButton(
                  onPressed: () => context.go('/student/home'),
                  child: const Text('Back to Home'),
                ),
              ],
            ),
          );
        },
        loading: () => const Center(
            child: CircularProgressIndicator(color: _orange)),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.wifi_off_rounded,
                    size: 48, color: _subtitle),
                const SizedBox(height: 12),
                const Text('Could not load penalty info',
                    style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 16,
                        color: _heading)),
                const SizedBox(height: 4),
                Text('$e',
                    textAlign: TextAlign.center,
                    style:
                        const TextStyle(color: _subtitle, fontSize: 12)),
                const SizedBox(height: 20),
                SizedBox(
                  width: 140,
                  height: 46,
                  child: ElevatedButton(
                    onPressed: () => ref.invalidate(penaltyStatusProvider),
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

class _StatCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatCard({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withOpacity(0.25)),
        boxShadow: [
          BoxShadow(
              color: color.withOpacity(0.08),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 14,
                  color: color)),
          Text(label,
              style: const TextStyle(color: _subtitle, fontSize: 10),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}
