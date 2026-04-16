// lib/features/superadmin/superadmin_dashboard_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/storage/secure_storage.dart';
import '../../core/models/admin_application_model.dart';
import 'superadmin_provider.dart';

class SuperAdminDashboardScreen extends ConsumerWidget {
  const SuperAdminDashboardScreen({super.key});

  Future<void> _logout(BuildContext context) async {
    await StorageService.clearAll();
    if (context.mounted) context.go('/login');
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return DefaultTabController(
      length: 3,
      child: Scaffold(
        appBar: AppBar(
          title: const Text('SuperAdmin Dashboard'),
          bottom: const TabBar(
            tabs: [
              Tab(text: 'Pending', icon: Icon(Icons.pending_actions)),
              Tab(text: 'All Applications', icon: Icon(Icons.history)),
              Tab(text: 'Campuses', icon: Icon(Icons.account_balance)),
            ],
          ),
          actions: [
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: () {
                ref.invalidate(pendingAdminAppsProvider);
                ref.invalidate(allCampusesProvider);
              },
            ),
            IconButton(
              icon: const Icon(Icons.logout),
              onPressed: () => _logout(context),
            ),
          ],
        ),
        body: TabBarView(
          children: [
            _PendingList(),
            _AllApplicationsList(),
            _CampusesTab(),
          ],
        ),
      ),
    );
  }
}

// --- PENDING TAB ---
class _PendingList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(pendingAdminAppsProvider);

    return appsAsync.when(
      data: (apps) => apps.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.check_circle_outline, size: 64, color: const Color(0xFF10B981)),
                  SizedBox(height: 16),
                  Text('No pending applications!',
                      style: TextStyle(fontSize: 18, color: const Color(0xFF64748B))),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: apps.length,
              itemBuilder: (context, index) {
                final app = apps[index];
                return _ApplicationCard(app: app);
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 48, color: const Color(0xFFEF4444)),
            const SizedBox(height: 12),
            Text('Error loading applications\n$err',
                textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

// --- APPLICATION CARD WIDGET ---
class _ApplicationCard extends ConsumerWidget {
  final AdminApplication app;
  const _ApplicationCard({required this.app});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                const Icon(Icons.account_balance, color: const Color(0xFFFF5722)),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app.campusName,
                    style: const TextStyle(
                        fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
                // Attempt badge — max 3 attempts
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: app.attemptNumber >= 3
                        ? const Color(0xFFEF4444).withOpacity(0.2)
                        : const Color(0xFFF59E0B).withOpacity(0.2),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    'Attempt ${app.attemptNumber}/3',
                    style: TextStyle(
                      fontSize: 12,
                      color: app.attemptNumber >= 3
                          ? const Color(0xFFEF4444)
                          : const Color(0xFFF59E0B),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text('Applicant: ${app.fullName}',
                style: const TextStyle(color: Colors.black87)),
            Text('Email: ${app.applicantEmail}',
                style: const TextStyle(color: const Color(0xFF64748B))),
            Text('Designation: ${app.designation}',
                style: const TextStyle(color: const Color(0xFF64748B))),
            Text('Domain: ${app.campusEmailDomain}',
                style: const TextStyle(color: const Color(0xFF64748B))),
            const SizedBox(height: 12),
            const Divider(),
            // Action buttons row
            Row(
              mainAxisAlignment: MainAxisAlignment.end,
              children: [
                // BUG FIX: Reject button was missing from the UI entirely
                OutlinedButton.icon(
                  icon: const Icon(Icons.close, color: const Color(0xFFEF4444)),
                  label:
                      const Text('Reject', style: TextStyle(color: const Color(0xFFEF4444))),
                  style: OutlinedButton.styleFrom(
                    side: const BorderSide(color: const Color(0xFFEF4444)),
                  ),
                  onPressed: () => _showRejectDialog(context, ref, app),
                ),
                const SizedBox(width: 12),
                ElevatedButton.icon(
                  icon: const Icon(Icons.check),
                  label: const Text('Approve'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF10B981),
                    foregroundColor: Colors.white,
                  ),
                  onPressed: () => _showApproveDialog(context, ref, app),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  // --- APPROVE DIALOG ---
  void _showApproveDialog(
      BuildContext context, WidgetRef ref, AdminApplication app) {
    final passController = TextEditingController(text: 'Welcome@123');

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Approve ${app.fullName}?',
              style:
                  const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 4),
            Text('Campus: ${app.campusName}',
                style: const TextStyle(color: const Color(0xFF64748B))),
            const SizedBox(height: 16),
            TextField(
              controller: passController,
              decoration: const InputDecoration(
                labelText: 'Temporary Password',
                border: OutlineInputBorder(),
                prefixIcon: Icon(Icons.lock_outline),
                helperText: 'Admin will be asked to change this on first login',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF10B981),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
                await ref
                    .read(superAdminProvider.notifier)
                    .approveApplication(app.id, passController.text);
                if (ctx.mounted) Navigator.pop(ctx);
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                        content: Text(
                            '✅ ${app.fullName} approved as Campus Admin!')),
                  );
                }
              },
              child: const Text('CONFIRM APPROVAL',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }

  // --- REJECT DIALOG (BUG FIX: was completely missing from UI) ---
  void _showRejectDialog(
      BuildContext context, WidgetRef ref, AdminApplication app) {
    final reasonController = TextEditingController();

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(ctx).viewInsets.bottom,
          left: 24,
          right: 24,
          top: 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Reject ${app.fullName}?',
              style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: const Color(0xFFEF4444)),
            ),
            const SizedBox(height: 4),
            Text(
              app.attemptNumber >= 3
                  ? '⚠️ This is their final attempt (3/3). Rejection is permanent.'
                  : 'They have ${3 - app.attemptNumber} attempt(s) remaining after this.',
              style: TextStyle(
                color: app.attemptNumber >= 3 ? const Color(0xFFEF4444) : const Color(0xFFF59E0B),
              ),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: reasonController,
              maxLines: 3,
              decoration: const InputDecoration(
                labelText: 'Reason for rejection',
                border: OutlineInputBorder(),
                hintText: 'e.g. Incomplete documentation, invalid domain...',
              ),
            ),
            const SizedBox(height: 20),
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFEF4444),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: () async {
                if (reasonController.text.trim().isEmpty) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    const SnackBar(
                        content: Text('Please provide a rejection reason')),
                  );
                  return;
                }
                await ref
                    .read(superAdminProvider.notifier)
                    .rejectApplication(app.id, reasonController.text.trim());
                if (ctx.mounted) Navigator.pop(ctx);
                if (ctx.mounted) {
                  ScaffoldMessenger.of(ctx).showSnackBar(
                    SnackBar(
                        content:
                            Text('❌ ${app.fullName}\'s application rejected.')),
                  );
                }
              },
              child: const Text('CONFIRM REJECTION',
                  style: TextStyle(fontWeight: FontWeight.bold)),
            ),
            const SizedBox(height: 16),
          ],
        ),
      ),
    );
  }
}

// --- ALL APPLICATIONS TAB ---
class _AllApplicationsList extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(allAdminAppsProvider);

    return appsAsync.when(
      data: (apps) => apps.isEmpty
          ? const Center(child: Text('No applications yet.'))
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: apps.length,
              itemBuilder: (context, index) {
                final app = apps[index];
                final statusColor = switch (app.status) {
                  'APPROVED' => const Color(0xFF10B981),
                  'REJECTED' => const Color(0xFFEF4444),
                  _ => const Color(0xFFF59E0B),
                };
                return Card(
                  margin: const EdgeInsets.only(bottom: 8),
                  child: ListTile(
                    title: Text(app.campusName),
                    subtitle: Text(app.fullName),
                    trailing: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: statusColor.withOpacity(0.15),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        app.status,
                        style: TextStyle(
                            color: statusColor, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }
}

// --- CAMPUSES TAB ---
class _CampusesTab extends ConsumerWidget {
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final campusesAsync = ref.watch(allCampusesProvider);

    return campusesAsync.when(
      data: (campuses) => campuses.isEmpty
          ? const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.account_balance_outlined,
                      size: 64, color: const Color(0xFF64748B)),
                  SizedBox(height: 12),
                  Text('No campuses registered yet.',
                      style: TextStyle(color: const Color(0xFF64748B))),
                ],
              ),
            )
          : ListView.builder(
              padding: const EdgeInsets.all(12),
              itemCount: campuses.length,
              itemBuilder: (context, index) {
                final campus = campuses[index];
                final isActive = campus.status == 'ACTIVE';
                final statusColor = isActive ? const Color(0xFF10B981) : const Color(0xFFEF4444);
                return Card(
                  margin: const EdgeInsets.only(bottom: 10),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor:
                          statusColor.withOpacity(0.15),
                      child: Icon(Icons.account_balance,
                          color: statusColor),
                    ),
                    title: Text(campus.name,
                        style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(
                        '${campus.location} · @${campus.emailDomain}',
                        style: const TextStyle(fontSize: 12)),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: statusColor.withOpacity(0.12),
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Text(campus.status,
                              style: TextStyle(
                                  color: statusColor,
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600)),
                        ),
                        const SizedBox(width: 4),
                        const Icon(Icons.chevron_right),
                      ],
                    ),
                    onTap: () =>
                        context.push('/superadmin/campus/${campus.id}'),
                  ),
                );
              },
            ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, _) => Center(child: Text('Error: $err')),
    );
  }
}