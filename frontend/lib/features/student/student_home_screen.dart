// lib/features/student/student_home_screen.dart
import '../../core/api/api_client.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/models/outlet_model.dart';
import '../../core/storage/secure_storage.dart';
import 'student_provider.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);
const _red = Color(0xFFEF4444);
const _amber = Color(0xFFF59E0B);

class StudentHomeScreen extends ConsumerStatefulWidget {
  const StudentHomeScreen({super.key});

  @override
  ConsumerState<StudentHomeScreen> createState() => _StudentHomeScreenState();
}

class _StudentHomeScreenState extends ConsumerState<StudentHomeScreen> {
  String _studentName = '';
  String _pendingPenalty = '0.0';
  String _accountStatus = '';

  @override
  void initState() {
    super.initState();
    _loadUserData();
    _refreshPenaltyFromServer(); 
  }

  Future<void> _loadUserData() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _studentName = prefs.getString('name') ?? '';
      _pendingPenalty = prefs.getString('pendingPenalty') ?? '0.0';
      _accountStatus = prefs.getString('accountStatus') ?? '';
    });
  }


  Future<void> _refreshPenaltyFromServer() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('userId') ?? '';
      if (userId.isEmpty) return;
      final response =
          await ApiClient.dio.get('/api/penalties/$userId/status');
      final data = response.data;
      final penalty = data['pendingPenalty']?.toString() ?? '0.0';
      final status = data['accountStatus']?.toString() ?? '';
      final noShow = data['noShowCount']?.toString() ?? '0';
      await prefs.setString('pendingPenalty', penalty);
      await prefs.setString('accountStatus', status);
      await prefs.setString('noShowCount', noShow);
      if (mounted) {
        setState(() {
          _pendingPenalty = penalty;
          _accountStatus = status;
        });
      }
    } catch (_) {
      // silently fail — cached value remains
    }
  }

  Future<void> _logout(BuildContext context) async {
    await StorageService.clearAll();
    if (context.mounted) context.go('/login');
  }

  Color _outletStatusColor(String status) => switch (status) {
        'ACTIVE' => _green,
        'CLOSED' => _subtitle,
        'SUSPENDED' => _red,
        'PENDING_LAUNCH' => _amber,
        _ => _subtitle,
      };

  String _outletStatusLabel(String status) => switch (status) {
        'ACTIVE' => 'Open',
        'CLOSED' => 'Closed',
        'SUSPENDED' => 'Suspended',
        'PENDING_LAUNCH' => 'Coming Soon',
        _ => status,
      };

  String _initials(String name) {
    final parts = name.trim().split(' ');
    if (parts.length >= 2) return '${parts[0][0]}${parts[1][0]}'.toUpperCase();
    if (parts.isNotEmpty && parts[0].isNotEmpty) return parts[0][0].toUpperCase();
    return '?';
  }

  @override
  Widget build(BuildContext context) {
    final outletsAsync = ref.watch(studentOutletsProvider);
    final penalty = double.tryParse(_pendingPenalty) ?? 0.0;
    final hasWarning = _accountStatus == 'WARNING' || penalty > 0;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: _orange,
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Icon(Icons.restaurant, color: Colors.white, size: 18),
            ),
            const SizedBox(width: 10),
            const Text('Smart Campus'),
          ],
        ),
        actions: [
          _NotifBell(onTap: () => context.push('/student/notifications')),
          GestureDetector(
            onTap: () => context.push('/student/profile'),
            child: Container(
              margin: const EdgeInsets.only(right: 16, top: 8, bottom: 8),
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.12),
                shape: BoxShape.circle,
              ),
              child: Center(
                child: Text(
                  _initials(_studentName),
                  style: const TextStyle(
                    color: _orange,
                    fontWeight: FontWeight.w700,
                    fontSize: 13,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: RefreshIndicator(
        color: _orange,
        onRefresh: () async {
          ref.invalidate(studentOutletsProvider);
          await _refreshPenaltyFromServer(); 
        },
        child: CustomScrollView(
          slivers: [
            // Greeting
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Hello, ${_studentName.split(' ').first} 👋',
                      style: const TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.w800,
                        color: _heading,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      'What are you craving today?',
                      style: TextStyle(color: _subtitle, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),

            // Penalty warning banner
            if (hasWarning)
              SliverToBoxAdapter(
                child: Container(
                  margin: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: const Color(0xFFFEF2F2),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: _red.withOpacity(0.3)),
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: _red.withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.warning_amber_rounded,
                            color: _red, size: 18),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Outstanding Penalty',
                              style: TextStyle(
                                  color: _red,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 13),
                            ),
                            Text(
                              '₹$_pendingPenalty pending — pay to continue ordering',
                              style: TextStyle(
                                  color: _red.withOpacity(0.8), fontSize: 12),
                            ),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => context.push('/student/penalty'),
                        style: TextButton.styleFrom(
                          backgroundColor: _red,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(
                              horizontal: 12, vertical: 6),
                          minimumSize: Size.zero,
                          shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(8)),
                          textStyle: const TextStyle(
                              fontSize: 12, fontWeight: FontWeight.w700),
                        ),
                        child: const Text('Pay Now'),
                      ),
                    ],
                  ),
                ),
              ),

            // Section label
            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                child: Row(
                  children: [
                    const Text(
                      'Outlets on Your Campus',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: _heading,
                      ),
                    ),
                    const Spacer(),
                    outletsAsync.when(
                      data: (o) => Text(
                        '${o.where((x) => x.status == 'ACTIVE').length} open',
                        style: const TextStyle(
                            color: _green,
                            fontSize: 12,
                            fontWeight: FontWeight.w600),
                      ),
                      loading: () => const SizedBox.shrink(),
                      error: (_, __) => const SizedBox.shrink(),
                    ),
                  ],
                ),
              ),
            ),

            // Outlet list
            outletsAsync.when(
              data: (outlets) {
                if (outlets.isEmpty) {
                  return SliverFillRemaining(
                    child: Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(24),
                            decoration: BoxDecoration(
                              color: Colors.grey.shade100,
                              shape: BoxShape.circle,
                            ),
                            child: Icon(Icons.storefront_outlined,
                                size: 48, color: Colors.grey.shade400),
                          ),
                          const SizedBox(height: 16),
                          const Text('No outlets available yet.',
                              style: TextStyle(
                                  color: _subtitle,
                                  fontSize: 16,
                                  fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          const Text('Check back soon!',
                              style:
                                  TextStyle(color: _subtitle, fontSize: 13)),
                        ],
                      ),
                    ),
                  );
                }
                return SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 100),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        final outlet = outlets[index];
                        final isActive = outlet.status == 'ACTIVE';
                        final isClosed = outlet.status == 'CLOSED';
                        final canTap = isActive && !hasWarning;
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 16),
                          child: _OutletCard(
                            outlet: outlet,
                            statusColor: _outletStatusColor(outlet.status),
                            statusLabel: _outletStatusLabel(outlet.status),
                            isDisabled: !canTap,
                            isClosed: isClosed,
                            onTap: canTap
                                ? () => context
                                    .push('/student/outlet/${outlet.id}')
                                : null,
                          ),
                        );
                      },
                      childCount: outlets.length,
                    ),
                  ),
                );
              },
              loading: () => const SliverFillRemaining(
                child: Center(
                    child:
                        CircularProgressIndicator(color: _orange)),
              ),
              error: (err, _) => SliverFillRemaining(
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.wifi_off_rounded,
                            size: 48, color: _subtitle),
                        const SizedBox(height: 12),
                        const Text('Could not load outlets',
                            style: TextStyle(
                                color: _heading,
                                fontWeight: FontWeight.w700,
                                fontSize: 16)),
                        const SizedBox(height: 4),
                        Text('$err',
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                                color: _subtitle, fontSize: 12)),
                        const SizedBox(height: 20),
                        SizedBox(
                          width: 140,
                          child: ElevatedButton(
                            onPressed: () =>
                                ref.invalidate(studentOutletsProvider),
                            child: const Text('Retry'),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),

      // Cart sticky bar
      floatingActionButton: Consumer(
        builder: (context, ref, _) {
          final cart = ref.watch(cartProvider);
          if (cart.isEmpty) return const SizedBox.shrink();
          final total = ref.read(cartProvider.notifier).total;
          final count = cart.fold(0, (s, c) => s + c.quantity);
          return Container(
            margin: const EdgeInsets.symmetric(horizontal: 0),
            child: FloatingActionButton.extended(
              onPressed: () => context.push('/student/cart'),
              backgroundColor: _orange,
              elevation: 4,
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              icon: const Icon(Icons.shopping_cart_rounded,
                  color: Colors.white, size: 20),
              label: Text(
                '$count item${count > 1 ? 's' : ''} · ₹${total.toStringAsFixed(0)}  →',
                style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 14),
              ),
            ),
          );
        },
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerFloat,
    );
  }
}

class _OutletCard extends StatelessWidget {
  final Outlet outlet;
  final Color statusColor;
  final String statusLabel;
  final bool isDisabled;
  final bool isClosed;
  final VoidCallback? onTap;

  const _OutletCard({
    required this.outlet,
    required this.statusColor,
    required this.statusLabel,
    required this.isDisabled,
    required this.isClosed,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: isDisabled ? 0.6 : 1.0,
      child: Card(
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Outlet image
              Stack(
                children: [
                  Container(
                    height: 160,
                    width: double.infinity,
                    color: Colors.grey.shade100,
                    child: outlet.photoUrl != null
                        ? Image.network(
                            outlet.photoUrl!,
                            width: double.infinity,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(Icons.storefront_rounded,
                                  size: 56,
                                  color: Colors.grey.shade300),
                            ),
                          )
                        : Center(
                            child: Icon(Icons.storefront_rounded,
                                size: 56, color: Colors.grey.shade300),
                          ),
                  ),
                  // Status badge overlaid on image
                  Positioned(
                    top: 12,
                    right: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.1),
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          )
                        ],
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: BoxDecoration(
                              color: statusColor,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Text(
                            statusLabel,
                            style: TextStyle(
                              color: statusColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  // Closed overlay
                  if (isClosed)
                    Positioned.fill(
                      child: Container(
                        color: Colors.black.withOpacity(0.35),
                        child: const Center(
                          child: Text(
                            'CLOSED',
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 20,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 3,
                            ),
                          ),
                        ),
                      ),
                    ),
                ],
              ),

              // Info row
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            outlet.name,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: _heading,
                            ),
                          ),
                          const SizedBox(height: 5),
                          Row(
                            children: [
                              const Icon(Icons.timer_outlined,
                                  size: 13, color: _subtitle),
                              const SizedBox(width: 4),
                              Text(
                                '~${outlet.avgPrepTime} min prep',
                                style: const TextStyle(
                                    color: _subtitle, fontSize: 12),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    if (!isDisabled)
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Color(0xFFFF5722).withOpacity(0.1),
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.arrow_forward_ios_rounded,
                            size: 14, color: _orange),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
// Notification bell with unread badge (reads from notifs endpoint)
class _NotifBell extends StatelessWidget {
  final VoidCallback onTap;
  const _NotifBell({required this.onTap});

  @override
  Widget build(BuildContext context) {
    // Simple badge using ValueNotifier — actual count comes from API on NotificationsScreen
    return Stack(
      children: [
        IconButton(
          icon: const Icon(Icons.notifications_outlined),
          onPressed: onTap,
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Container(
            width: 8,
            height: 8,
            decoration: const BoxDecoration(
              color: Color(0xFFEF4444),
              shape: BoxShape.circle,
            ),
          ),
        ),
      ],
    );
  }
}
