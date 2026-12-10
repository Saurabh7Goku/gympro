import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/widgets/premium_layout.dart';

class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.eyebrow,
    required this.title,
    required this.subtitle,
    required this.child,
  });
  final String eyebrow;
  final String title;
  final String subtitle;
  final Widget child;
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: LayoutBuilder(
        builder: (context, box) {
          final wide = box.maxWidth >= 960;
          final form = Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.all(wide ? 48 : AppLayout.gutter(context)),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 440),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const BrandMark(),
                        const Spacer(),
                        IconButton(
                          tooltip: 'Back to welcome',
                          onPressed: () => context.go('/welcome'),
                          icon: const Icon(Icons.arrow_outward),
                        ),
                      ],
                    ),
                    const SizedBox(height: 32),
                    Eyebrow(eyebrow),
                    const SizedBox(height: 14),
                    Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      subtitle,
                      style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Card(
                      margin: EdgeInsets.zero,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: child,
                      ),
                    ),
                    const SizedBox(height: 30),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.lock_outline,
                          size: 13,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                        const SizedBox(width: 7),
                        Flexible(
                          child: Text(
                            'Your account. Your training. Your progress.',
                            textAlign: TextAlign.center,
                            style: Theme.of(context).textTheme.bodySmall,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          );
          return Row(
            children: [
              if (wide)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.all(20),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(24),
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Image.asset(
                            'assets/images/training-studio.jpg',
                            fit: BoxFit.cover,
                          ),
                          const DecoratedBox(
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                begin: Alignment.topCenter,
                                end: Alignment.bottomCenter,
                                colors: [Color(0x6624073E), Color(0xF212091F)],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.all(40),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                const Eyebrow(
                                  'YOUR PERSONAL TRAINING SYSTEM',
                                  color: Color(0xFF00F0C8),
                                ),
                                const Spacer(),
                                Text(
                                  'Train with purpose.\nSee every gain.',
                                  style: Theme.of(context)
                                      .textTheme
                                      .displayMedium
                                      ?.copyWith(color: Colors.white),
                                ),
                                const SizedBox(height: 20),
                                Text(
                                  'Training, nutrition and progress.\nConnected in one place.',
                                  style: Theme.of(context).textTheme.bodyLarge
                                      ?.copyWith(
                                        color: const Color(0xFFC6B8DA),
                                      ),
                                ),
                                const SizedBox(height: 36),
                                const Divider(color: Color(0x55FFFFFF)),
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.spa_outlined,
                                      color: Color(0xFF00F0C8),
                                      size: 20,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Built for your next level.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .labelLarge
                                            ?.copyWith(color: Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              Expanded(child: form),
            ],
          );
        },
      ),
    ),
  );
}
