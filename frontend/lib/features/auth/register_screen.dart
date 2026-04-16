import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../core/api/api_client.dart';

// Extracted Tailwind Palette
const _bgSurface = Color(0xFFEBF9FF); 
const _inputFill = Color(0xFFC6E1ED); 
const _primaryContainer = Color(0xFFFACE86); 
const _onPrimaryContainer = Color(0xFF614407); 
const _primaryHighlight = Color(0xFF76561A); 
const _heading = Color(0xFF1F3138); 
const _subtitle = Color(0xFF4C5E65); 

class RegisterScreen extends ConsumerStatefulWidget {
  const RegisterScreen({super.key});

  @override
  ConsumerState<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends ConsumerState<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  String _detectedCampus = '';
  bool _agreedToTerms = false; 

  @override
  void initState() {
    super.initState();
    _emailController.addListener(_onEmailChanged);
  }

  void _onEmailChanged() {
    final email = _emailController.text.trim();
    final atIndex = email.indexOf('@');
    if (atIndex != -1 && atIndex < email.length - 1) {
      final domain = email.substring(atIndex);
      setState(() => _detectedCampus = domain);
    } else {
      setState(() => _detectedCampus = '');
    }
  }

  @override
  void dispose() {
    _emailController.removeListener(_onEmailChanged);
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    
    if (!_agreedToTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please agree to the Terms of Service'), backgroundColor: Colors.red),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ApiClient.dio.post('/api/auth/register', data: {
        'fullName': _nameController.text.trim(),
        'email': _emailController.text.trim(),
        'password': _passwordController.text,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 8),
                Text('Account created! Please log in.'),
              ],
            ),
            backgroundColor: Colors.green.shade600,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        context.go('/login');
      }
    } on DioException catch (e) {
      final message = e.response?.data['message'] ??
          e.response?.data['error'] ??
          'Registration failed. Please try again.';
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(message),
            backgroundColor: Colors.red.shade700,
            behavior: SnackBarBehavior.floating,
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
      backgroundColor: _bgSurface,
      appBar: AppBar(
        backgroundColor: _bgSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: _heading, size: 20),
          onPressed: () => context.go('/login'),
        ),
        title: const Text('Campus Concierge', style: TextStyle(color: _heading, fontSize: 16, fontWeight: FontWeight.bold)),
        centerTitle: false,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 420),
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 10),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Text(
                      'Create your account',
                      style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800, color: _heading, letterSpacing: -1),
                    ),
                    const SizedBox(height: 8),
                    const Text(
                      'Start your journey to better campus living.',
                      style: TextStyle(color: _subtitle, fontSize: 15),
                    ),
                    const SizedBox(height: 36),

                    _buildInputLabel('Full Name'),
                    _buildTextField(
                      controller: _nameController,
                      hint: 'Alex Sterling',
                      icon: Icons.person_outline,
                      textCapitalization: TextCapitalization.words,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Name is required';
                        return null;
                      },
                    ),
                    const SizedBox(height: 20),

                    _buildInputLabel('Email Address'),
                    _buildTextField(
                      controller: _emailController,
                      hint: 'alex.sterling@university.edu',
                      icon: Icons.email_outlined,
                      keyboardType: TextInputType.emailAddress,
                      validator: (v) {
                        if (v == null || v.trim().isEmpty) return 'Email is required';
                        if (!v.contains('@')) return 'Enter a valid email address';
                        return null;
                      },
                    ),
                    if (_detectedCampus.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 8, left: 4),
                        child: Text('Campus detected: $_detectedCampus',
                            style: const TextStyle(color: _primaryHighlight, fontSize: 12, fontWeight: FontWeight.bold)),
                      ),
                    const SizedBox(height: 20),

                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        _buildInputLabel('Password'),
                        const Padding(
                          padding: EdgeInsets.only(bottom: 8),
                          child: Text('At least 8 characters', style: TextStyle(fontSize: 11, color: _subtitle)),
                        ),
                      ],
                    ),
                    _buildTextField(
                      controller: _passwordController,
                      hint: '••••••••',
                      icon: Icons.lock_outline,
                      obscureText: _obscurePassword,
                      suffixIcon: IconButton(
                        icon: Icon(
                          _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                          color: _subtitle,
                          size: 20,
                        ),
                        onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                      ),
                      validator: (v) {
                        if (v == null || v.isEmpty) return 'Password is required';
                        if (v.length < 6) return 'At least 6 characters';
                        return null;
                      },
                    ),
                    const SizedBox(height: 24),

                    // Terms of Service Checkbox
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        SizedBox(
                          width: 24,
                          height: 24,
                          child: Checkbox(
                            value: _agreedToTerms,
                            activeColor: _primaryHighlight,
                            checkColor: Colors.white,
                            side: BorderSide(color: _subtitle.withOpacity(0.5)),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
                            onChanged: (val) => setState(() => _agreedToTerms = val ?? false),
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Text.rich(
                            TextSpan(
                              text: 'I agree to the ',
                              style: TextStyle(color: _subtitle, fontSize: 13, height: 1.4),
                              children: [
                                TextSpan(text: 'Terms of Service', style: TextStyle(color: _primaryHighlight, fontWeight: FontWeight.bold)),
                                TextSpan(text: ' and '),
                                TextSpan(text: 'Privacy Policy', style: TextStyle(color: _primaryHighlight, fontWeight: FontWeight.bold)),
                                TextSpan(text: ',\nincluding campus delivery protocols.'),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),

                    // Register Button
                    SizedBox(
                      height: 54,
                      child: ElevatedButton(
                        onPressed: _isLoading ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: _primaryContainer,
                          foregroundColor: _onPrimaryContainer,
                          elevation: 0,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        child: _isLoading
                            ? SizedBox(
                                width: 22, height: 22,
                                child: CircularProgressIndicator(color: _onPrimaryContainer, strokeWidth: 2.5),
                              )
                            : const Text('Register', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                      ),
                    ),
                    const SizedBox(height: 24),

                    // Login Link
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Text('Already have an account? ', style: TextStyle(color: _subtitle, fontSize: 14)),
                        GestureDetector(
                          onTap: () => context.go('/login'),
                          child: const Text(
                            'Log in here',
                            style: TextStyle(color: _primaryHighlight, fontWeight: FontWeight.bold, fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 40),

                    // Bottom Trust Badges
                    const Divider(color: Color(0xFFD4ECF6)),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: _buildTrustBadge(
                            icon: Icons.stars_rounded,
                            title: 'PREMIUM ONLY',
                            desc: 'Curated dining and concierge logistics for active students.',
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: _buildTrustBadge(
                            icon: Icons.shield_rounded,
                            title: 'CAMPUS SECURE',
                            desc: 'Identity verified accounts ensure safe drop-off locations.',
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildInputLabel(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8, left: 4),
      child: Text(
        text,
        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.bold, color: _heading),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    TextCapitalization textCapitalization = TextCapitalization.none,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      textCapitalization: textCapitalization,
      style: const TextStyle(fontWeight: FontWeight.w500, color: _heading),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: _subtitle, fontSize: 15),
        prefixIcon: Icon(icon, color: _subtitle, size: 20),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: _inputFill, // The exact muted blue you wanted
        contentPadding: const EdgeInsets.symmetric(vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none, // Removes the outline completely
        ),
        errorStyle: const TextStyle(height: 0.8), 
      ),
      validator: validator,
    );
  }

  Widget _buildTrustBadge({required IconData icon, required String title, required String desc}) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(icon, color: _primaryHighlight, size: 18),
        const SizedBox(height: 8),
        Text(title, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: _heading, letterSpacing: 0.5)),
        const SizedBox(height: 4),
        Text(desc, style: const TextStyle(fontSize: 10, color: _subtitle, height: 1.4)),
      ],
    );
  }
}