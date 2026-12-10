import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/errors/app_failure.dart';
import '../data/account_deletion_service.dart';

class DeleteAccountDialog extends ConsumerStatefulWidget {
  const DeleteAccountDialog({super.key, required this.passwordRequired});
  final bool passwordRequired;
  @override
  ConsumerState<DeleteAccountDialog> createState() =>
      _DeleteAccountDialogState();
}

class _DeleteAccountDialogState extends ConsumerState<DeleteAccountDialog> {
  final _confirmation = TextEditingController();
  final _password = TextEditingController();
  bool _busy = false;
  String? _error;
  String _progress = '';
  @override
  void dispose() {
    _confirmation.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _delete() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(accountDeletionProvider)
          .delete(
            confirmation: _confirmation.text.trim(),
            password: _password.text,
            onProgress: (value) {
              if (mounted) setState(() => _progress = value);
            },
          );
      if (mounted) Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) return;
      setState(
        () => _error = switch (error) {
          AppFailure() => error.message,
          FirebaseAuthException(
            code: 'wrong-password' || 'invalid-credential',
          ) =>
            'The password is incorrect. Try again.',
          FirebaseAuthException(code: 'requires-recent-login') =>
            'Your confirmation expired. Confirm your identity and retry.',
          FirebaseException(code: 'permission-denied' || 'unauthorized') => 'Server permissions blocked deletion. Your sign-in remains active. The account-deletion rules need to be published before you retry.',
          FirebaseException(code: 'unavailable' || 'network-request-failed') => 'The connection was interrupted. Reconnect and retry to finish deletion.',
          _ => 'Deletion could not finish. Your sign-in remains active so you can retry. Check your connection and try again.',
        },
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !_busy,
    child: AlertDialog(
      icon: Icon(
        Icons.delete_forever_rounded,
        color: Theme.of(context).colorScheme.error,
      ),
      title: const Text('Delete your account?'),
      content: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'This permanently removes your profile, workouts, plans, messages, photos and routes. This cannot be undone.',
            ),
            const SizedBox(height: 20),
            if (_busy) ...[
              const LinearProgressIndicator(),
              const SizedBox(height: 12),
              Text(_progress),
            ] else ...[
              if (widget.passwordRequired) ...[
                TextField(
                  controller: _password,
                  obscureText: true,
                  decoration: const InputDecoration(
                    labelText: 'Confirm your password',
                  ),
                ),
                const SizedBox(height: 16),
              ],
              TextField(
                controller: _confirmation,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  labelText: 'Type DELETE to confirm',
                ),
              ),
            ],
            if (_error != null)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: Text(
                  _error!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: _busy ? null : () => Navigator.pop(context, false),
          child: const Text('Cancel'),
        ),
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: Theme.of(context).colorScheme.error,
            foregroundColor: Theme.of(context).colorScheme.onError,
          ),
          onPressed: _busy || _confirmation.text.trim() != 'DELETE'
              ? null
              : _delete,
          child: Text(_busy ? 'Deleting…' : 'Delete account'),
        ),
      ],
    ),
  );
}
