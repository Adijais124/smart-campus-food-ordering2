// lib/features/student/profile_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/api/api_client.dart';
import '../../core/storage/secure_storage.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String _name = '';
  String _email = '';
  String _phone = '';
  String _accountStatus = '';
  String _noShowCount = '0';
  String _pendingPenalty = '0.0';
  bool _loading = true;
  bool _editing = false;
  bool _saving = false;

  late TextEditingController _nameCtrl;
  late TextEditingController _phoneCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController();
    _phoneCtrl = TextEditingController();
    _loadProfile();
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      _name = prefs.getString('name') ?? '';
      _email = prefs.getString('email') ?? '';
      _phone = prefs.getString('phone') ?? '';
      _accountStatus = prefs.getString('accountStatus') ?? '';
      _noShowCount = prefs.getString('noShowCount') ?? '0';
      _pendingPenalty = prefs.getString('pendingPenalty') ?? '0.0';
      _nameCtrl.text = _name;
      _phoneCtrl.text = _phone;
      _loading = false;
    });
  }

  Future<void> _saveProfile() async {
    if (_nameCtrl.text.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Name cannot be empty')),
      );
      return;
    }
    setState(() => _saving = true);
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('name', _nameCtrl.text.trim());
      await prefs.setString('phone', _phoneCtrl.text.trim());
      setState(() {
        _name = _nameCtrl.text.trim();
        _phone = _phoneCtrl.text.trim();
        _editing = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Profile updated!'),
            backgroundColor: const Color(0xFF10B981),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  Future<void> _logout(BuildContext context) async {
    await StorageService.clearAll();
    if (context.mounted) context.go('/login');
  }

  Color _statusColor(String status) => switch (status) {
        'ACTIVE' => const Color(0xFF10B981),
        'WARNING' => const Color(0xFFF59E0B),
        _ => const Color(0xFF64748B),
      };

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    final penalty = double.tryParse(_pendingPenalty) ?? 0.0;
    final noShow = int.tryParse(_noShowCount) ?? 0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('My Profile'),
        actions: [
          if (!_editing)
            IconButton(
              icon: const Icon(Icons.edit_outlined),
              tooltip: 'Edit profile',
              onPressed: () => setState(() => _editing = true),
            )
          else
            TextButton(
              onPressed: () => setState(() {
                _editing = false;
                _nameCtrl.text = _name;
                _phoneCtrl.text = _phone;
              }),
              child: const Text('Cancel',
                  style: TextStyle(color: const Color(0xFFEF4444))),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Logout',
            onPressed: () => _logout(context),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Avatar
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 48,
                    backgroundColor: Color(0xFFFF5722).withOpacity(0.15),
                    child: Text(
                      _name.isNotEmpty ? _name[0].toUpperCase() : '?',
                      style: const TextStyle(
                          fontSize: 40,
                          fontWeight: FontWeight.bold,
                          color: const Color(0xFFFF5722)),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),

            if (!_editing) ...[
              // Display mode
              Center(
                child: Text(_name,
                    style: const TextStyle(
                        fontSize: 22, fontWeight: FontWeight.bold)),
              ),
              Center(
                child: Text(_email,
                    style: const TextStyle(color: const Color(0xFF64748B))),
              ),
              if (_phone.isNotEmpty)
                Center(
                  child: Text(_phone,
                      style: const TextStyle(color: const Color(0xFF64748B))),
                ),
              const SizedBox(height: 8),
              // Account status badge
              Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color:
                        _statusColor(_accountStatus).withOpacity(0.15),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Text(
                    _accountStatus,
                    style: TextStyle(
                      color: _statusColor(_accountStatus),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ),
            ] else ...[
              // Edit mode
              const SizedBox(height: 8),
              TextField(
                controller: _nameCtrl,
                decoration: const InputDecoration(
                  labelText: 'Full Name',
                  prefixIcon: Icon(Icons.person_outline),
                  border: OutlineInputBorder(),
                ),
                textCapitalization: TextCapitalization.words,
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneCtrl,
                decoration: const InputDecoration(
                  labelText: 'Phone Number',
                  prefixIcon: Icon(Icons.phone_outlined),
                  border: OutlineInputBorder(),
                  hintText: 'e.g. 9876543210',
                ),
                keyboardType: TextInputType.phone,
                maxLength: 10,
              ),
              const SizedBox(height: 4),
              // Email (read-only)
              TextField(
                readOnly: true,
                decoration: InputDecoration(
                  labelText: 'Email (cannot be changed)',
                  prefixIcon: const Icon(Icons.email_outlined),
                  border: const OutlineInputBorder(),
                  filled: true,
                  fillColor: Colors.grey[100],
                ),
                controller: TextEditingController(text: _email),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _saving ? null : _saveProfile,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5722),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                ),
                child: _saving
                    ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(
                            color: Colors.white, strokeWidth: 2))
                    : const Text('Save Changes',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
              ),
            ],

            const SizedBox(height: 28),

            // Stats card
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  children: [
                    const Text('Account Summary',
                        style: TextStyle(
                            fontWeight: FontWeight.bold, fontSize: 15)),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: _StatBox(
                            icon: Icons.block,
                            label: 'No-Shows',
                            value: '$noShow / 3',
                            color: noShow >= 2
                                ? const Color(0xFFEF4444)
                                : const Color(0xFFF59E0B),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _StatBox(
                            icon: Icons.currency_rupee,
                            label: 'Pending Penalty',
                            value:
                                '₹${penalty.toStringAsFixed(2)}',
                            color: penalty > 0
                                ? const Color(0xFFEF4444)
                                : const Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Quick links
            Card(
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16)),
              child: Column(
                children: [
                  ListTile(
                    leading: const Icon(Icons.receipt_long_outlined,
                        color: const Color(0xFFFF5722)),
                    title: const Text('My Orders'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/student/orders'),
                  ),
                  const Divider(height: 0),
                  ListTile(
                    leading: const Icon(Icons.notifications_outlined,
                        color: const Color(0xFFFF5722)),
                    title: const Text('Notifications'),
                    trailing: const Icon(Icons.chevron_right),
                    onTap: () => context.go('/student/notifications'),
                  ),
                  if (penalty > 0) ...[
                    const Divider(height: 0),
                    ListTile(
                      leading: const Icon(Icons.warning_amber_rounded,
                          color: const Color(0xFFEF4444)),
                      title: const Text('Pay Penalty',
                          style: TextStyle(color: const Color(0xFFEF4444))),
                      trailing: const Icon(Icons.chevron_right,
                          color: const Color(0xFFEF4444)),
                      onTap: () => context.go('/student/penalty'),
                    ),
                  ],
                ],
              ),
            ),

            const SizedBox(height: 28),

            OutlinedButton.icon(
              onPressed: () => _logout(context),
              icon: const Icon(Icons.logout, color: const Color(0xFFEF4444)),
              label: const Text('Logout',
                  style: TextStyle(color: const Color(0xFFEF4444))),
              style: OutlinedButton.styleFrom(
                side: const BorderSide(color: const Color(0xFFEF4444)),
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatBox extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const _StatBox({
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(value,
              style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: color)),
          Text(label,
              style: const TextStyle(color: const Color(0xFF64748B), fontSize: 11),
              textAlign: TextAlign.center),
        ],
      ),
    );
  }
}