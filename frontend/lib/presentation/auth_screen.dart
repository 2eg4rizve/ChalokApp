import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../core/app_controller.dart';
import '../theme/app_theme.dart';
import '../widgets/chalok_logo.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  bool _register = false;
  bool _obscure = true;
  bool _loading = false;

  @override
  void dispose() {
    _name.dispose(); _phone.dispose(); _email.dispose(); _password.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _loading = true);
    final controller = context.read<AppController>();
    final error = _register
        ? await controller.register({
            'name': _name.text.trim(),
            'phone': _phone.text.trim(),
            'email': _email.text.trim(),
            'password': _password.text,
          })
        : await controller.signIn(_email.text, _password.text);
    if (!mounted) return;
    setState(() => _loading = false);
    if (error != null) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error), behavior: SnackBarBehavior.floating));
    } else if (_register) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('রেজিস্ট্রেশন সফল—ইমেইল verify করে লগইন করুন।')));
      setState(() => _register = false);
    }
  }

  Future<void> _openPasswordRecovery() async {
    final email = TextEditingController(text: _email.text.trim());
    final token = TextEditingController();
    final newPassword = TextEditingController();
    var loading = false;
    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('পাসওয়ার্ড রিকভারি'),
          content: SizedBox(
            width: 430,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: email,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'ইমেইল',
                    prefixIcon: Icon(Icons.alternate_email_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: token,
                  onChanged: (_) => setDialogState(() {}),
                  decoration: const InputDecoration(
                    labelText: 'Reset token (email link থেকে)',
                    prefixIcon: Icon(Icons.key_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: newPassword,
                  onChanged: (_) => setDialogState(() {}),
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'নতুন পাসওয়ার্ড',
                    prefixIcon: Icon(Icons.lock_reset_rounded),
                  ),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: loading ? null : () => Navigator.pop(dialogContext),
              child: const Text('বন্ধ করুন'),
            ),
            OutlinedButton(
              onPressed: loading
                  ? null
                  : () async {
                      setDialogState(() => loading = true);
                      final error = await context
                          .read<AppController>()
                          .requestPasswordReset(email.text);
                      if (!mounted) return;
                      setDialogState(() => loading = false);
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            error ?? 'Password reset link পাঠানো হয়েছে।',
                          ),
                        ),
                      );
                    },
              child: const Text('Reset link পাঠান'),
            ),
            FilledButton(
              onPressed: loading ||
                      token.text.trim().isEmpty ||
                      newPassword.text.length < 8
                  ? null
                  : () async {
                      setDialogState(() => loading = true);
                      final error = await context
                          .read<AppController>()
                          .resetPassword(token.text, newPassword.text);
                      if (!mounted) return;
                      setDialogState(() => loading = false);
                      if (error == null && dialogContext.mounted) {
                        Navigator.pop(dialogContext);
                      }
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        SnackBar(
                          content: Text(
                            error ?? 'পাসওয়ার্ড সফলভাবে পরিবর্তন হয়েছে।',
                          ),
                        ),
                      );
                    },
              child: loading
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Text('পাসওয়ার্ড বদলান'),
            ),
          ],
        ),
      ),
    );
    email.dispose();
    token.dispose();
    newPassword.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        body: LayoutBuilder(
          builder: (context, constraints) {
            final wide = constraints.maxWidth >= 900;
            return Row(
              children: [
                if (wide) const Expanded(flex: 11, child: _AuthHero()),
                Expanded(
                  flex: wide ? 9 : 1,
                  child: Center(
                    child: SingleChildScrollView(
                      padding: EdgeInsets.symmetric(horizontal: wide ? 70 : 24, vertical: 36),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(maxWidth: 470),
                        child: Form(
                          key: _formKey,
                          child: AutofillGroup(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                if (!wide) const ChalokLogo(size: 52),
                                if (!wide) const SizedBox(height: 40),
                                Text(
                                  _register ? 'নতুন অ্যাকাউন্ট' : 'স্বাগতম',
                                  style: Theme.of(context).textTheme.headlineLarge?.copyWith(fontWeight: FontWeight.w900, letterSpacing: -1),
                                ),
                                const SizedBox(height: 8),
                                Text(
                                  _register ? 'আপনার fleet management journey শুরু করুন' : 'আপনার অপারেশন এক জায়গা থেকে পরিচালনা করুন',
                                  style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant),
                                ),
                                const SizedBox(height: 30),
                                if (_register) ...[
                                  TextFormField(
                                    controller: _name,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(labelText: 'পূর্ণ নাম', prefixIcon: Icon(Icons.person_outline_rounded)),
                                    validator: (value) => (value?.trim().length ?? 0) < 2 ? 'নাম লিখুন' : null,
                                  ),
                                  const SizedBox(height: 14),
                                  TextFormField(
                                    controller: _phone,
                                    keyboardType: TextInputType.phone,
                                    textInputAction: TextInputAction.next,
                                    decoration: const InputDecoration(labelText: 'মোবাইল নম্বর', prefixIcon: Icon(Icons.phone_outlined)),
                                    validator: (value) => (value?.trim().length ?? 0) < 10 ? 'সঠিক মোবাইল নম্বর লিখুন' : null,
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                TextFormField(
                                  controller: _email,
                                  autofillHints: const [AutofillHints.email],
                                  keyboardType: TextInputType.emailAddress,
                                  textInputAction: TextInputAction.next,
                                  decoration: const InputDecoration(labelText: 'ইমেইল', prefixIcon: Icon(Icons.alternate_email_rounded)),
                                  validator: (value) => !(value?.contains('@') ?? false) ? 'সঠিক ইমেইল লিখুন' : null,
                                ),
                                const SizedBox(height: 14),
                                TextFormField(
                                  controller: _password,
                                  obscureText: _obscure,
                                  autofillHints: const [AutofillHints.password],
                                  onFieldSubmitted: (_) => _submit(),
                                  decoration: InputDecoration(
                                    labelText: 'পাসওয়ার্ড',
                                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                                    suffixIcon: IconButton(
                                      onPressed: () => setState(() => _obscure = !_obscure),
                                      icon: Icon(_obscure ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                                    ),
                                  ),
                                  validator: (value) => (value?.length ?? 0) < 8 ? 'কমপক্ষে ৮ অক্ষর দিন' : null,
                                ),
                                Align(
                                  alignment: Alignment.centerRight,
                                  child: TextButton(
                                    onPressed: _openPasswordRecovery,
                                    child: const Text('পাসওয়ার্ড ভুলে গেছেন?'),
                                  ),
                                ),
                                const SizedBox(height: 8),
                                FilledButton(
                                  onPressed: _loading ? null : _submit,
                                  child: AnimatedSwitcher(
                                    duration: const Duration(milliseconds: 200),
                                    child: _loading
                                        ? const SizedBox(key: ValueKey('loader'), width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2))
                                        : Text(_register ? 'অ্যাকাউন্ট তৈরি করুন' : 'লগইন করুন', key: const ValueKey('label')),
                                  ),
                                ),
                                const SizedBox(height: 16),
                                TextButton(
                                  onPressed: () => setState(() => _register = !_register),
                                  child: Text(_register ? 'আগেই অ্যাকাউন্ট আছে? লগইন' : 'অ্যাকাউন্ট নেই? রেজিস্ট্রেশন'),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            );
          },
        ),
      );
}

class _AuthHero extends StatelessWidget {
  const _AuthHero();
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.all(18),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(32),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              gradient: LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [Color(0xFF09251F), Color(0xFF0D5C4B), Color(0xFF16866F)]),
            ),
            child: Stack(
              children: [
                Positioned(right: -100, top: -80, child: _orb(360, AppColors.amber.withValues(alpha: .12))),
                Positioned(left: -80, bottom: -120, child: _orb(420, Colors.white.withValues(alpha: .05))),
                Padding(
                  padding: const EdgeInsets.all(64),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const ChalokLogo(size: 60, light: true),
                      const Spacer(),
                      Text('প্রতিটি যাত্রা,\nসম্পূর্ণ নিয়ন্ত্রণে।', style: Theme.of(context).textTheme.displaySmall?.copyWith(color: Colors.white, fontWeight: FontWeight.w900, height: 1.2)),
                      const SizedBox(height: 20),
                      const Text('Fleet, driver এবং garage operation—online বা offline, সবসময় নির্ভরযোগ্য।', style: TextStyle(color: Colors.white70, fontSize: 17, height: 1.6)),
                      const SizedBox(height: 38),
                      const Row(children: [
                        _Feature(icon: Icons.wifi_off_rounded, label: 'Offline ready'),
                        SizedBox(width: 26),
                        _Feature(icon: Icons.sync_rounded, label: 'Auto sync'),
                        SizedBox(width: 26),
                        _Feature(icon: Icons.shield_outlined, label: 'Secure'),
                      ]),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  static Widget _orb(double size, Color color) => Container(width: size, height: size, decoration: BoxDecoration(shape: BoxShape.circle, color: color));
}

class _Feature extends StatelessWidget {
  const _Feature({required this.icon, required this.label});
  final IconData icon; final String label;
  @override
  Widget build(BuildContext context) => Row(children: [Icon(icon, color: AppColors.amber, size: 20), const SizedBox(width: 8), Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))]);
}

