// lib/features/auth/outlet_application_screen.dart

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';

const _orange = Color(0xFFFF5722);
const _heading = Color(0xFF1E293B);
const _subtitle = Color(0xFF64748B);
const _green = Color(0xFF10B981);

class OutletApplicationScreen extends StatefulWidget {
  const OutletApplicationScreen({super.key});

  @override
  State<OutletApplicationScreen> createState() =>
      _OutletApplicationScreenState();
}

class _OutletApplicationScreenState extends State<OutletApplicationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _managerNameCtrl = TextEditingController();
  final _managerEmailCtrl = TextEditingController();
  final _outletNameCtrl = TextEditingController();
  final _descriptionCtrl = TextEditingController();
  final _prepTimeCtrl = TextEditingController();
  final _licenseUrlCtrl = TextEditingController();

  bool _isLoading = false;
  bool _loadingCampuses = true;
  List<Map<String, dynamic>> _campuses = [];
  int? _selectedCampusId;

  @override
  void initState() {
    super.initState();
    _loadCampuses();
  }

  @override
  void dispose() {
    _managerNameCtrl.dispose();
    _managerEmailCtrl.dispose();
    _outletNameCtrl.dispose();
    _descriptionCtrl.dispose();
    _prepTimeCtrl.dispose();
    _licenseUrlCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadCampuses() async {
    try {
      final plainDio = Dio(BaseOptions(
        baseUrl: ApiClient.dio.options.baseUrl,
        connectTimeout: ApiClient.dio.options.connectTimeout,
        receiveTimeout: ApiClient.dio.options.receiveTimeout,
      ));
      final response = await plainDio.get('/api/campuses');
      if (mounted) {
        setState(() {
          _campuses = List<Map<String, dynamic>>.from(response.data);
          _loadingCampuses = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() => _loadingCampuses = false);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Could not load campuses: $e'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_selectedCampusId == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Please select a campus'),
          backgroundColor: Colors.orange.shade700,
          behavior: SnackBarBehavior.floating,
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      );
      return;
    }
    setState(() => _isLoading = true);
    try {
      await ApiClient.dio.post('/api/outlet-applications', data: {
        'managerName': _managerNameCtrl.text.trim(),
        'managerEmail': _managerEmailCtrl.text.trim(),
        'outletName': _outletNameCtrl.text.trim(),
        'outletDescription': _descriptionCtrl.text.trim(),
        'avgPrepTime': int.parse(_prepTimeCtrl.text.trim()),
        'licenseDocUrl': _licenseUrlCtrl.text.trim().isEmpty
            ? 'https://via.placeholder.com/150'
            : _licenseUrlCtrl.text.trim(),
        'campusId': _selectedCampusId,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(children: [
              Icon(Icons.check_circle, color: Colors.white),
              SizedBox(width: 8),
              Expanded(
                child: Text(
                    'Application submitted! Awaiting campus admin approval.'),
              ),
            ]),
            backgroundColor: _green,
            behavior: SnackBarBehavior.floating,
            shape:
                RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.go('/login');
      }
    } on DioException catch (e) {
      final msg = e.response?.data['message'] ?? 'Submission failed.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(msg),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Network error. Is the backend running?'),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10)),
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppBar(
        leading: IconButton(
          icon: Container(
            padding: const EdgeInsets.all(8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(10),
              boxShadow: [
                BoxShadow(
                    color: Colors.black.withOpacity(0.06), blurRadius: 8)
              ],
            ),
            child: const Icon(Icons.arrow_back_ios_rounded,
                size: 16, color: _heading),
          ),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Outlet Application'),
      ),
      body: _loadingCampuses
          ? const Center(child: CircularProgressIndicator(color: _orange))
          : SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Hero
                    Center(
                      child: Column(
                        children: [
                          Container(
                            width: 72,
                            height: 72,
                            decoration: BoxDecoration(
                              gradient: const LinearGradient(
                                colors: [_orange, Color(0xFFFF8A65)],
                                begin: Alignment.topLeft,
                                end: Alignment.bottomRight,
                              ),
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: _orange.withOpacity(0.35),
                                  blurRadius: 16,
                                  offset: const Offset(0, 6),
                                ),
                              ],
                            ),
                            child: const Icon(Icons.storefront_rounded,
                                color: Colors.white, size: 36),
                          ),
                          const SizedBox(height: 14),
                          const Text(
                            'Open a Food Outlet',
                            style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: _heading,
                              letterSpacing: -0.5,
                            ),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            'Your application will be reviewed by the campus admin',
                            textAlign: TextAlign.center,
                            style:
                                TextStyle(color: _subtitle, fontSize: 13),
                          ),
                          const SizedBox(height: 24),
                        ],
                      ),
                    ),

                    // Section: Your Details
                    _FormCard(
                      sectionIcon: Icons.person_outline,
                      sectionLabel: 'Your Details',
                      children: [
                        TextFormField(
                          controller: _managerNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Full Name',
                            prefixIcon: Icon(Icons.person_outline),
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) =>
                              v!.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _managerEmailCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Your Email',
                            prefixIcon: Icon(Icons.email_outlined),
                            helperText:
                                'This becomes your login email if approved',
                          ),
                          keyboardType: TextInputType.emailAddress,
                          autocorrect: false,
                          validator: (v) {
                            if (v!.trim().isEmpty) return 'Required';
                            if (!v.contains('@'))
                              return 'Enter a valid email';
                            return null;
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section: Outlet Details
                    _FormCard(
                      sectionIcon: Icons.storefront_outlined,
                      sectionLabel: 'Outlet Details',
                      children: [
                        TextFormField(
                          controller: _outletNameCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Outlet Name',
                            prefixIcon: Icon(Icons.store_outlined),
                          ),
                          textCapitalization: TextCapitalization.words,
                          validator: (v) =>
                              v!.trim().isEmpty ? 'Required' : null,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _descriptionCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Description (optional)',
                            prefixIcon: Icon(Icons.description_outlined),
                            hintText:
                                'e.g. North Indian food, snacks, beverages',
                          ),
                          maxLines: 2,
                        ),
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _prepTimeCtrl,
                          decoration: const InputDecoration(
                            labelText: 'Average Prep Time (minutes)',
                            prefixIcon: Icon(Icons.timer_outlined),
                            hintText: 'e.g. 15',
                          ),
                          keyboardType: TextInputType.number,
                          validator: (v) {
                            if (v!.trim().isEmpty) return 'Required';
                            if (int.tryParse(v.trim()) == null)
                              return 'Enter a valid number';
                            return null;
                          },
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section: Campus
                    _FormCard(
                      sectionIcon: Icons.account_balance_outlined,
                      sectionLabel: 'Campus',
                      children: [
                        DropdownButtonFormField<int>(
                          value: _selectedCampusId,
                          decoration: const InputDecoration(
                            labelText: 'Select Campus',
                            prefixIcon:
                                Icon(Icons.location_city_rounded),
                          ),
                          items: _campuses
                              .map((c) => DropdownMenuItem<int>(
                                    value: c['id'] as int,
                                    child: Text(
                                        c['name']?.toString() ?? 'Unknown'),
                                  ))
                              .toList(),
                          onChanged: (val) =>
                              setState(() => _selectedCampusId = val),
                          validator: (v) =>
                              v == null ? 'Please select a campus' : null,
                        ),
                      ],
                    ),

                    const SizedBox(height: 14),

                    // Section: Documents
                    _FormCard(
                      sectionIcon: Icons.description_outlined,
                      sectionLabel: 'License Document',
                      children: [
                        Container(
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade50,
                            borderRadius: BorderRadius.circular(10),
                            border:
                                Border.all(color: Colors.blue.shade100),
                          ),
                          child: Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Icon(Icons.info_outline_rounded,
                                  color: Colors.blue.shade600, size: 16),
                              const SizedBox(width: 8),
                              Expanded(
                                child: Text(
                                  'Upload unavailable yet. Paste a link or leave blank.',
                                  style: TextStyle(
                                      color: Colors.blue.shade700,
                                      fontSize: 12),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _licenseUrlCtrl,
                          decoration: const InputDecoration(
                            labelText: 'License Document URL (optional)',
                            prefixIcon: Icon(Icons.link_rounded),
                            hintText: 'https://drive.google.com/...',
                          ),
                          keyboardType: TextInputType.url,
                          autocorrect: false,
                        ),
                      ],
                    ),

                    const SizedBox(height: 28),

                    _isLoading
                        ? Container(
                            height: 54,
                            decoration: BoxDecoration(
                              color: _orange,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Center(
                              child: SizedBox(
                                width: 22,
                                height: 22,
                                child: CircularProgressIndicator(
                                    color: Colors.white, strokeWidth: 2.5),
                              ),
                            ),
                          )
                        : ElevatedButton.icon(
                            onPressed: _submit,
                            icon:
                                const Icon(Icons.send_rounded, size: 18),
                            label: const Text('Submit Application'),
                          ),
                    const SizedBox(height: 10),
                    TextButton(
                      onPressed: () => context.go('/login'),
                      child: const Text('Back to Login'),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

class _FormCard extends StatelessWidget {
  final IconData sectionIcon;
  final String sectionLabel;
  final List<Widget> children;

  const _FormCard({
    required this.sectionIcon,
    required this.sectionLabel,
    required this.children,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: const Color(0xFFFF5722).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child:
                    Icon(sectionIcon, color: const Color(0xFFFF5722), size: 16),
              ),
              const SizedBox(width: 8),
              Text(
                sectionLabel,
                style: const TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: Color(0xFF1E293B),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...children,
        ],
      ),
    );
  }
}
