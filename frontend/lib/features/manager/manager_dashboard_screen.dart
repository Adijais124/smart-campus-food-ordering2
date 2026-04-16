// lib/features/manager/manager_dashboard_screen.dart

import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/order_model.dart';
import '../../core/storage/secure_storage.dart';
import 'manager_provider.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);
const _amber = Color(0xFFF59E0B);
const _blue = Color(0xFF0EA5E9);
const _red = Color(0xFFEF4444);

class ManagerDashboardScreen extends ConsumerStatefulWidget {
  const ManagerDashboardScreen({super.key});

  @override
  ConsumerState<ManagerDashboardScreen> createState() =>
      _ManagerDashboardScreenState();
}

class _ManagerDashboardScreenState
    extends ConsumerState<ManagerDashboardScreen>
    with SingleTickerProviderStateMixin {
  Timer? _pollTimer;
  late TabController _tabController;
  List<int> _previousOrderIds = [];
  bool _toggleLoading = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);

    WidgetsBinding.instance.addPostFrameCallback((_) async {
      try {
        final outlet = await ref.read(myOutletProvider.future);
        if (outlet.status == 'PENDING_LAUNCH' && mounted) {
          context.go('/manager/setup');
          return;
        }
      } catch (_) {}
      _pollTimer = Timer.periodic(const Duration(seconds: 30), (_) {
        if (mounted) ref.invalidate(managerOrdersProvider);
      });
    });
  }

  @override
  void dispose() {
    _pollTimer?.cancel();
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _logout(BuildContext context) async {
    await StorageService.clearAll();
    if (context.mounted) context.go('/login');
  }

  Future<void> _handleToggle(int outletId) async {
    setState(() => _toggleLoading = true);
    try {
      final result =
          await ref.read(managerProvider.notifier).toggleOutlet(outletId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Outlet status updated'),
            backgroundColor: result['status'] == 'ACTIVE' ? _green : _subtitle,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Toggle failed: $e'), backgroundColor: _red),
        );
      }
    } finally {
      if (mounted) setState(() => _toggleLoading = false);
    }
  }

  void _showNewOrderAlert(int count) {
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: _orange.withOpacity(0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_active_rounded,
                  color: _orange, size: 40),
            ),
            const SizedBox(height: 16),
            Text(
              '$count New Order${count > 1 ? 's' : ''}!',
              style: const TextStyle(
                  fontSize: 20, fontWeight: FontWeight.w800, color: _heading),
            ),
            const SizedBox(height: 6),
            const Text('New orders have arrived.',
                style: TextStyle(color: _subtitle, fontSize: 14)),
          ],
        ),
        actions: [
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                _tabController.animateTo(0);
              },
              child: const Text('View Orders'),
            ),
          ),
        ],
      ),
    );
  }

  Color _statusColor(String status) => switch (status) {
        'PLACED' => _blue,
        'PREPARING' => _amber,
        'READY' => _green,
        'PICKED' => _subtitle,
        'EXPIRED' => _red,
        _ => _subtitle,
      };

  String _nextLabel(String current) => switch (current) {
        'PLACED' => 'Start Preparing',
        'PREPARING' => 'Mark as Ready',
        'READY' => 'Mark as Picked',
        _ => '',
      };

  String _nextStatus(String current) => switch (current) {
        'PLACED' => 'PREPARING',
        'PREPARING' => 'READY',
        'READY' => 'PICKED',
        _ => '',
      };

  String _formatTime(DateTime dt) {
    final hour = dt.hour == 0 ? 12 : (dt.hour > 12 ? dt.hour - 12 : dt.hour);
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final min = dt.minute.toString().padLeft(2, '0');
    return '$hour:$min $period';
  }

  @override
  Widget build(BuildContext context) {
    final ordersAsync = ref.watch(managerOrdersProvider);
    final outletAsync = ref.watch(myOutletProvider);

    ordersAsync.whenData((orders) {
      final currentIds = orders.map((o) => o.id).toList();
      if (_previousOrderIds.isNotEmpty) {
        final newCount = currentIds
            .where((id) => !_previousOrderIds.contains(id))
            .length;
        if (newCount > 0) {
          WidgetsBinding.instance
              .addPostFrameCallback((_) => _showNewOrderAlert(newCount));
        }
      }
      _previousOrderIds = currentIds;
    });

    final placed =
        ordersAsync.value?.where((o) => o.status == 'PLACED').toList() ?? [];
    final preparing =
        ordersAsync.value?.where((o) => o.status == 'PREPARING').toList() ?? [];
    final ready =
        ordersAsync.value?.where((o) => o.status == 'READY').toList() ?? [];

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 20,
        title: outletAsync.when(
          data: (o) => Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(o.name,
                  style: const TextStyle(
                      fontSize: 17, fontWeight: FontWeight.w700)),
              Text(
                o.status == 'ACTIVE' ? 'Outlet is Open' : o.status,
                style: TextStyle(
                  fontSize: 12,
                  color: o.status == 'ACTIVE' ? _green : _red,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          loading: () => const Text('Dashboard'),
          error: (_, __) => const Text('Dashboard'),
        ),
        actions: [
          outletAsync.when(
            data: (outlet) {
              final isActive = outlet.status == 'ACTIVE';
              final isClosed = outlet.status == 'CLOSED';
              final canToggle = isActive || isClosed;
              if (!canToggle) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.symmetric(horizontal: 4),
                child: _toggleLoading
                    ? const Padding(
                        padding: EdgeInsets.all(12),
                        child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(strokeWidth: 2)),
                      )
                    : Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            isActive ? 'Open' : 'Closed',
                            style: TextStyle(
                              fontSize: 12,
                              color: isActive ? _green : _subtitle,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          Switch(
                            value: isActive,
                            activeColor: _green,
                            inactiveThumbColor: _subtitle,
                            onChanged: (_) => _handleToggle(outlet.id),
                          ),
                        ],
                      ),
              );
            },
            loading: () => const SizedBox.shrink(),
            error: (_, __) => const SizedBox.shrink(),
          ),
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
            onPressed: () => ref.invalidate(managerOrdersProvider),
          ),
          IconButton(
            icon: const Icon(Icons.logout_rounded),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(52),
          child: Container(
            color: Colors.white,
            child: TabBar(
              controller: _tabController,
              labelColor: _orange,
              unselectedLabelColor: _subtitle,
              indicatorColor: _orange,
              indicatorWeight: 3,
              labelStyle:
                  const TextStyle(fontWeight: FontWeight.w700, fontSize: 13),
              tabs: [
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Pending'),
                      if (placed.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _Badge(count: placed.length, color: _blue),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Preparing'),
                      if (preparing.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _Badge(count: preparing.length, color: _amber),
                      ],
                    ],
                  ),
                ),
                Tab(
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Text('Ready'),
                      if (ready.isNotEmpty) ...[
                        const SizedBox(width: 6),
                        _Badge(count: ready.length, color: _green),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: ordersAsync.when(
        data: (_) => TabBarView(
          controller: _tabController,
          children: [
            _OrderList(
              orders: placed,
              emptyMessage: 'No pending orders',
              emptyIcon: Icons.inbox_outlined,
              onAction: (order) async => ref
                  .read(managerProvider.notifier)
                  .updateOrderStatus(order.id, _nextStatus(order.status)),
              nextLabel: _nextLabel,
              nextStatus: _nextStatus,
              statusColor: _statusColor,
              formatTime: _formatTime,
            ),
            _OrderList(
              orders: preparing,
              emptyMessage: 'Nothing being prepared',
              emptyIcon: Icons.soup_kitchen_outlined,
              onAction: (order) async => ref
                  .read(managerProvider.notifier)
                  .updateOrderStatus(order.id, _nextStatus(order.status)),
              nextLabel: _nextLabel,
              nextStatus: _nextStatus,
              statusColor: _statusColor,
              formatTime: _formatTime,
            ),
            _OrderList(
              orders: ready,
              emptyMessage: 'No ready orders',
              emptyIcon: Icons.check_circle_outline,
              onAction: (order) async => ref
                  .read(managerProvider.notifier)
                  .updateOrderStatus(order.id, _nextStatus(order.status)),
              onConfirmPickup: (order, otp) async {
                await ref
                    .read(managerProvider.notifier)
                    .confirmPickup(order.id, otp);
                ref.invalidate(managerOrdersProvider);
              },
              nextLabel: _nextLabel,
              nextStatus: _nextStatus,
              statusColor: _statusColor,
              formatTime: _formatTime,
            ),
          ],
        ),
        loading: () =>
            const Center(child: CircularProgressIndicator(color: _orange)),
        error: (e, _) => Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.error_outline, size: 48, color: _red),
                const SizedBox(height: 12),
                Text('$e',
                    textAlign: TextAlign.center,
                    style: const TextStyle(color: _subtitle)),
                const SizedBox(height: 20),
                ElevatedButton(
                  onPressed: () => ref.invalidate(managerOrdersProvider),
                  child: const Text('Retry'),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Badge extends StatelessWidget {
  final int count;
  final Color color;
  const _Badge({required this.count, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration:
          BoxDecoration(color: color, borderRadius: BorderRadius.circular(20)),
      child: Text('$count',
          style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700)),
    );
  }
}

class _OrderList extends StatelessWidget {
  final List<Order> orders;
  final String emptyMessage;
  final IconData emptyIcon;
  final Future<void> Function(Order) onAction;
  final Future<void> Function(Order, String otp)? onConfirmPickup;
  final String Function(String) nextLabel;
  final String Function(String) nextStatus;
  final Color Function(String) statusColor;
  final String Function(DateTime) formatTime;

  const _OrderList({
    required this.orders,
    required this.emptyMessage,
    required this.emptyIcon,
    required this.onAction,
    this.onConfirmPickup,
    required this.nextLabel,
    required this.nextStatus,
    required this.statusColor,
    required this.formatTime,
  });

  @override
  Widget build(BuildContext context) {
    if (orders.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                  color: Colors.grey.shade100, shape: BoxShape.circle),
              child:
                  Icon(emptyIcon, size: 48, color: Colors.grey.shade400),
            ),
            const SizedBox(height: 16),
            Text(emptyMessage,
                style: const TextStyle(
                    color: _subtitle,
                    fontSize: 15,
                    fontWeight: FontWeight.w500)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 24),
      itemCount: orders.length,
      itemBuilder: (context, index) => Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: _OrderCard(
          key: ValueKey(orders[index].id),
          order: orders[index],
          statusColor: statusColor(orders[index].status),
          nextLabel: nextLabel(orders[index].status),
          hasAction: nextStatus(orders[index].status).isNotEmpty,
          onAction: () => onAction(orders[index]),
          onConfirmPickup: onConfirmPickup != null
              ? (otp) => onConfirmPickup!(orders[index], otp)
              : null,
          formatTime: formatTime,
        ),
      ),
    );
  }
}

class _OrderCard extends StatefulWidget {
  final Order order;
  final Color statusColor;
  final String nextLabel;
  final bool hasAction;
  final Future<void> Function() onAction;
  final Future<void> Function(String otp)? onConfirmPickup;
  final String Function(DateTime) formatTime;

  const _OrderCard({
    super.key,
    required this.order,
    required this.statusColor,
    required this.nextLabel,
    required this.hasAction,
    required this.onAction,
    this.onConfirmPickup,
    required this.formatTime,
  });

  @override
  State<_OrderCard> createState() => _OrderCardState();
}

class _OrderCardState extends State<_OrderCard> {
  bool _loading = false;
  final _otpController = TextEditingController();
  bool _otpLoading = false;
  String? _otpError;

  @override
  void dispose() {
    _otpController.dispose();
    super.dispose();
  }

  Future<void> _submitOtp(BuildContext context) async {
    final otp = _otpController.text.trim();
    if (otp.length != 4) {
      setState(() => _otpError = 'OTP must be 4 digits');
      return;
    }
    setState(() { _otpLoading = true; _otpError = null; });
    try {
      if (widget.onConfirmPickup != null) {
        await widget.onConfirmPickup!(otp);
      }
      if (context.mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Order picked up successfully!'),
            backgroundColor: _green,
          ),
        );
      }
    } catch (e) {
      final msg = e.toString();
      if (mounted) setState(() {
        _otpError = msg.contains('Incorrect OTP')
            ? 'Incorrect OTP — ask student to check again'
            : 'Failed: $msg';
      });
    } finally {
      if (mounted) setState(() => _otpLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final order = widget.order;
    final isReady = order.status == 'READY';

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border:
            Border.all(color: widget.statusColor.withOpacity(0.3), width: 1.5),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 8,
              offset: const Offset(0, 2)),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: widget.statusColor.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    'Order #${order.id}',
                    style: TextStyle(
                        color: widget.statusColor,
                        fontWeight: FontWeight.w800,
                        fontSize: 15),
                  ),
                ),
                const Spacer(),
                Text(
                  widget.formatTime(order.createdAtDate),
                  style:
                      const TextStyle(color: _subtitle, fontSize: 12),
                ),
              ],
            ),

            const SizedBox(height: 14),
            const Divider(height: 1),
            const SizedBox(height: 14),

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
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                      color: Colors.grey.shade100,
                      borderRadius: BorderRadius.circular(6)),
                  child: Text(order.paymentMode,
                      style: const TextStyle(
                          color: _subtitle,
                          fontSize: 11,
                          fontWeight: FontWeight.w600)),
                ),
              ],
            ),

            const SizedBox(height: 6),

            Row(
              children: [
                const Icon(Icons.access_time_rounded,
                    size: 14, color: _subtitle),
                const SizedBox(width: 4),
                Text(
                  'Ready by ${widget.formatTime(order.readyAtDate)}',
                  style: const TextStyle(color: _subtitle, fontSize: 13),
                ),
              ],
            ),

            // OTP Block for READY orders
            if (isReady) ...[
              const SizedBox(height: 14),
              const Text('Enter student OTP to confirm pickup:',
                  style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13, color: _heading)),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _otpController,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      textAlign: TextAlign.center,
                      style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 10),
                      decoration: InputDecoration(
                        counterText: '',
                        hintText: '- - - -',
                        hintStyle: const TextStyle(letterSpacing: 10),
                        errorText: _otpError,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                        focusedBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(10),
                          borderSide: const BorderSide(color: _orange, width: 2),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton(
                    onPressed: _otpLoading ? null : () => _submitOtp(context),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _green,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10)),
                      minimumSize: const Size(100, 56),
                    ),
                    child: _otpLoading
                        ? const SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                                color: Colors.white, strokeWidth: 2))
                        : const Text('Confirm',
                            style: TextStyle(fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ] 
            // Normal button for PLACED / PREPARING orders
            else if (widget.hasAction) ...[
              const SizedBox(height: 16),
              ElevatedButton(
                onPressed: _loading
                    ? null
                    : () async {
                        setState(() => _loading = true);
                        try {
                          await widget.onAction();
                        } finally {
                          if (mounted) setState(() => _loading = false);
                        }
                      },
                style: ElevatedButton.styleFrom(
                  backgroundColor: widget.statusColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12)),
                  elevation: 0,
                  minimumSize: const Size(double.infinity, 52),
                ),
                child: _loading
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2.5))
                    : Text(widget.nextLabel,
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w700)),
              ),
            ],
          ],
        ),
      ),
    );
  }
}