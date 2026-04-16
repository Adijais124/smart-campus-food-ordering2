// lib/features/admin/outlet_app_history_screen.dart

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/models/outlet_application_model.dart';
import 'admin_provider.dart';

class OutletAppHistoryScreen extends ConsumerWidget {
  const OutletAppHistoryScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final appsAsync = ref.watch(allOutletAppsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Application History'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => context.go('/admin/dashboard'),
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: () => ref.invalidate(allOutletAppsProvider),
          ),
        ],
      ),
      body: appsAsync.when(
        data: (apps) {
          if (apps.isEmpty) {
            return const Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.history, size: 64, color: const Color(0xFF64748B)),
                  SizedBox(height: 12),
                  Text('No applications yet.',
                      style: TextStyle(color: const Color(0xFF64748B))),
                ],
              ),
            );
          }
          final sorted = [...apps]
            ..sort((a, b) => b.createdAt.compareTo(a.createdAt));

          return ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: sorted.length,
            itemBuilder: (context, index) =>
                _ApplicationHistoryCard(app: sorted[index]),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (e, _) => Center(child: Text('Error: $e')),
      ),
    );
  }
}

class _ApplicationHistoryCard extends StatelessWidget {
  final OutletApplication app;
  const _ApplicationHistoryCard({required this.app});

  Color get _statusColor => switch (app.status) {
        'APPROVED' => const Color(0xFF10B981),
        'REJECTED' => const Color(0xFFEF4444),
        _ => const Color(0xFFF59E0B),
      };

  IconData get _statusIcon => switch (app.status) {
        'APPROVED' => Icons.check_circle,
        'REJECTED' => Icons.cancel,
        _ => Icons.pending,
      };

  @override
  Widget build(BuildContext context) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: _statusColor.withOpacity(0.3), width: 1),
      ),
      child: ExpansionTile(
        tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        leading: CircleAvatar(
          backgroundColor: _statusColor.withOpacity(0.12),
          child: Icon(_statusIcon, color: _statusColor, size: 20),
        ),
        title: Text(app.outletName,
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15)),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(app.managerName,
                style: const TextStyle(fontSize: 12, color: Colors.black87)),
            Text(
              app.createdAt.length >= 10
                  ? 'Submitted ${app.createdAt.substring(0, 10)}'
                  : app.createdAt,
              style: const TextStyle(fontSize: 11, color: const Color(0xFF64748B)),
            ),
          ],
        ),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: _statusColor.withOpacity(0.12),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(app.status,
                  style: TextStyle(
                      color: _statusColor,
                      fontWeight: FontWeight.w600,
                      fontSize: 11)),
            ),
            const SizedBox(width: 4),
            const Icon(Icons.expand_more),
          ],
        ),
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Divider(),
                const SizedBox(height: 8),

                _DetailSection(title: 'Outlet Information', rows: [
                  _InfoRow('Outlet Name', app.outletName),
                  if (app.outletDescription != null &&
                      app.outletDescription!.isNotEmpty)
                    _InfoRow('Description', app.outletDescription!),
                  _InfoRow('Avg Prep Time', '${app.avgPrepTime} minutes'),
                  _InfoRow('Attempt', '${app.attemptNumber} / 3'),
                ]),

                const SizedBox(height: 12),

                _DetailSection(title: 'Manager Information', rows: [
                  _InfoRow('Name', app.managerName),
                  _InfoRow('Email', app.managerEmail),
                ]),

                const SizedBox(height: 12),

                _DetailSection(title: 'Documents', rows: [
                  _InfoRow('License Doc', app.licenseDocUrl, isLink: true),
                  if (app.outletPhotoUrl != null)
                    _InfoRow('Outlet Photo', app.outletPhotoUrl!,
                        isLink: true),
                ]),

                if (app.status == 'REJECTED' && app.rejectionReason != null) ...[
                  const SizedBox(height: 12),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF4444).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: const Color(0xFFEF4444).withOpacity(0.4)),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.info_outline,
                            color: const Color(0xFFEF4444), size: 16),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text('Rejection Reason',
                                  style: TextStyle(
                                      color: const Color(0xFFEF4444),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12)),
                              const SizedBox(height: 2),
                              Text(app.rejectionReason!,
                                  style: const TextStyle(
                                      color: const Color(0xFFEF4444), fontSize: 13)),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],

                if (app.outletPhotoUrl != null) ...[
                  const SizedBox(height: 12),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(10),
                    child: Image.network(
                      app.outletPhotoUrl!,
                      height: 140,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => Container(
                        height: 80,
                        color: Colors.grey[200],
                        child: const Center(
                          child: Text('Photo not available',
                              style: TextStyle(color: const Color(0xFF64748B))),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _DetailSection extends StatelessWidget {
  final String title;
  final List<Widget> rows;
  const _DetailSection({required this.title, required this.rows});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(title,
            style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 13,
                color: Colors.black54)),
        const SizedBox(height: 6),
        ...rows,
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isLink;
  const _InfoRow(this.label, this.value, {this.isLink = false});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 110,
            child: Text('$label:',
                style: const TextStyle(color: const Color(0xFF64748B), fontSize: 13)),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w500,
                color: isLink ? const Color(0xFF0EA5E9) : Colors.black87,
                decoration:
                    isLink ? TextDecoration.underline : TextDecoration.none,
              ),
            ),
          ),
        ],
      ),
    );
  }
}