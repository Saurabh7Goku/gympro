import 'auth_frame.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/errors/app_failure.dart';
import 'auth_providers.dart';

class VerifyEmailScreen extends ConsumerStatefulWidget {
  const VerifyEmailScreen({super.key});
  @override
  ConsumerState<VerifyEmailScreen> createState() => _VerifyEmailScreenState();
}

class _VerifyEmailScreenState extends ConsumerState<VerifyEmailScreen> {
  bool _busy = false;
  String? _message;
  Future<void> _action(Future<void> Function() callback, String success) async {
    setState(() {
      _busy = true;
      _message = null;
    });
    try {
      await callback();
      if (mounted) setState(() => _message = success);
    } on AppFailure catch (error) {
      if (mounted) setState(() => _message = error.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => AuthFrame(
    eyebrow: 'ONE LAST THING',
    title: 'Check your inbox.',
    subtitle: 'A small step to keep your account secure.',
    child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Text(
          'Open the verification link in your email, then return here. Training plans stay locked until your address is verified.',
          textAlign: TextAlign.start,
        ),
        if (_message != null)
          Padding(
            padding: const EdgeInsets.all(12),
            child: Text(_message!, textAlign: TextAlign.start),
          ),
        const SizedBox(height: 16),
        FilledButton(
          onPressed: _busy
              ? null
              : () => _action(
                  () => ref.read(authRepositoryProvider).reloadUser(),
                  'Checking verification status…',
                ),
          child: const Text('I verified my email'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () => _action(
                  () => ref.read(authRepositoryProvider).resendVerification(),
                  'Verification email sent.',
                ),
          child: const Text('Resend verification email'),
        ),
        TextButton(
          onPressed: _busy
              ? null
              : () async {
                  await ref.read(authRepositoryProvider).signOut();
                  if (context.mounted) context.go('/sign-in');
                },
          child: const Text('Sign out'),
        ),
      ],
    ),
  );
}
