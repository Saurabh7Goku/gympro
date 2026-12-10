import '../../../core/widgets/premium_layout.dart';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/config/ai_error_message.dart';
import '../../auth/presentation/auth_providers.dart';
import '../../profile/presentation/profile_providers.dart';
import 'coach_providers.dart';

class CoachScreen extends ConsumerStatefulWidget {
  const CoachScreen({super.key});
  @override
  ConsumerState<CoachScreen> createState() => _CoachScreenState();
}

class _CoachScreenState extends ConsumerState<CoachScreen> {
  final _input = TextEditingController();
  final _scroll = ScrollController();
  bool _busy = false;
  String _streamingText = '';
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final uid = ref.read(authStateProvider).value?.uid;
    final profile = ref.read(currentProfileProvider).value;
    final text = _input.text.trim();
    if (uid == null || profile == null || _busy || text.isEmpty) return;
    _input.clear();
    setState(() {
      _busy = true;
      _streamingText = '';
      _error = null;
    });
    try {
      await for (final part
          in ref
              .read(coachServiceProvider)
              .reply(uid: uid, profile: profile, question: text)) {
        if (mounted) setState(() => _streamingText += part);
      }
      ref.invalidate(coachMessagesProvider(uid));
    } catch (error) {
      if (mounted)
        setState(
          () => _error =
              'The coach could not complete this reply: ${aiErrorMessage(error)}',
        );
    } finally {
      if (mounted)
        setState(() {
          _busy = false;
          _streamingText = '';
        });
    }
  }

  Future<void> _clear(String uid) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear coach conversation?'),
        content: const Text(
          'All messages in this account’s coach conversation will be deleted.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep messages'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear conversation'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await ref.read(coachRepositoryProvider).clearMessages(uid);
      ref.invalidate(coachMessagesProvider(uid));
    } catch (error) {
      if (mounted)
        setState(() => _error = 'Conversation could not be cleared: $error');
    }
  }

  @override
  Widget build(BuildContext context) {
    final uid = ref.watch(authStateProvider).value?.uid;
    final profile = ref.watch(currentProfileProvider).value;
    final messages = uid == null ? null : ref.watch(coachMessagesProvider(uid));
    final allowed = profile?.aiProcessingConsent == true;
    return AppPage(
      appBar: AppBar(
        title: const Text('AI coach'),
        actions: [
          if (uid != null)
            IconButton(
              tooltip: 'Clear conversation',
              onPressed: _busy ? null : () => _clear(uid),
              icon: const Icon(Icons.delete_outline),
            ),
        ],
      ),
      body: Column(
        children: [
          if (!allowed)
            const MaterialBanner(
              content: Text(
                'Enable AI processing consent in Settings before sending profile context to Firebase AI Logic.',
              ),
              actions: [SizedBox.shrink()],
            ),
          if (profile?.readinessFlag == true)
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Text(
                'Readiness answers restrict prescriptive training. The coach can provide general education, but cannot clear you to exercise.',
              ),
            ),
          Expanded(
            child: messages == null
                ? const Center(
                    child: Text(
                      'Sign in to start a private coach conversation.',
                    ),
                  )
                : messages.when(
                    loading: () =>
                        const Center(child: CircularProgressIndicator()),
                    error: (error, _) => Center(
                      child: Text('Conversation could not be loaded: $error'),
                    ),
                    data: (items) => items.isEmpty && _streamingText.isEmpty
                        ? Center(
                            child: SingleChildScrollView(
                              padding: AppLayout.pagePadding(context),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(
                                  maxWidth: 560,
                                ),
                                child: Column(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Container(
                                      padding: const EdgeInsets.all(20),
                                      decoration: BoxDecoration(
                                        color: Theme.of(context)
                                            .colorScheme
                                            .secondaryContainer,
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Icon(
                                        Icons.auto_awesome_outlined,
                                        size: 32,
                                        color: Theme.of(context)
                                            .colorScheme
                                            .secondary,
                                      ),
                                    ),
                                    const SizedBox(height: 24),
                                    const Eyebrow('A LITTLE PERSPECTIVE'),
                                    const SizedBox(height: 14),
                                    Text(
                                      'Find your next step.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .headlineMedium,
                                    ),
                                    const SizedBox(height: 12),
                                    Text(
                                      'Talk through your routine, build consistency, or understand your progress. Your coach offers guidance; you stay in control.',
                                      textAlign: TextAlign.center,
                                      style: Theme.of(context)
                                          .textTheme
                                          .bodyLarge
                                          ?.copyWith(
                                            color: Theme.of(context)
                                                .colorScheme
                                                .onSurfaceVariant,
                                          ),
                                    ),
                                    const SizedBox(height: 24),
                                    Wrap(
                                      alignment: WrapAlignment.center,
                                      spacing: 10,
                                      runSpacing: 10,
                                      children: [
                                        for (final prompt in [
                                          'How can I stay consistent?',
                                          'Help me build a routine',
                                          'How should I approach recovery?',
                                        ])
                                          ActionChip(
                                            label: Text(prompt),
                                            onPressed: allowed
                                                ? () => setState(
                                                    () => _input.text = prompt,
                                                  )
                                                : null,
                                          ),
                                      ],
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          )
                        : ListView.builder(
                            controller: _scroll,
                            reverse: true,
                            padding: const EdgeInsets.all(16),
                            itemCount:
                                items.length + (_streamingText.isEmpty ? 0 : 1),
                            itemBuilder: (context, index) {
                              if (index == 0 && _streamingText.isNotEmpty)
                                return _Bubble(
                                  text: _streamingText,
                                  isUser: false,
                                  pending: true,
                                );
                              final message =
                                  items[index -
                                      (_streamingText.isNotEmpty ? 1 : 0)];
                              return _Bubble(
                                text: message.text,
                                isUser: message.role == 'user',
                                pending: false,
                              );
                            },
                          ),
                  ),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Text(
                _error!,
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Expanded(
                    child: TextField(
                      controller: _input,
                      minLines: 1,
                      maxLines: 5,
                      maxLength: 3000,
                      enabled: allowed && !_busy,
                      onChanged: (_) => setState(() {}),
                      onSubmitted: (_) => _send(),
                      decoration: const InputDecoration(
                        hintText: 'Ask your coach…',
                        counterText: '',
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    tooltip: 'Send message',
                    onPressed:
                        allowed && !_busy && _input.text.trim().isNotEmpty
                        ? _send
                        : null,
                    icon: _busy
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          )
                        : const Icon(Icons.send),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({
    required this.text,
    required this.isUser,
    required this.pending,
  });
  final String text;
  final bool isUser;
  final bool pending;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 620),
        child: Card(
          color: isUser
              ? scheme.primaryContainer
              : scheme.surfaceContainerHighest,
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(text),
                if (pending)
                  const Padding(
                    padding: EdgeInsets.only(top: 8),
                    child: LinearProgressIndicator(),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
