import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/widgets/premium_layout.dart';

class LandingScreen extends StatelessWidget {
  const LandingScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: SingleChildScrollView(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1440),
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: AppLayout.gutter(context),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 22),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 20,
                      runSpacing: 14,
                      children: [
                        const BrandMark(),
                        Wrap(
                          spacing: 12,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: () => context.go('/sign-in'),
                              child: const Text('Sign in'),
                            ),
                            FilledButton(
                              onPressed: () => context.go('/sign-up'),
                              child: const Text('Get started'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(height: 1),
                  LayoutBuilder(
                    builder: (context, box) {
                      final wide = box.maxWidth >= 850;
                      final copy = Padding(
                        padding: EdgeInsets.symmetric(vertical: wide ? 70 : 42),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Eyebrow('YOUR PERSONAL TRAINING SYSTEM'),
                            const SizedBox(height: 24),
                            Text(
                              'Train smarter.\nTrack everything.\nOwn your progress.',
                              style:
                                  (wide
                                          ? Theme.of(context)
                                                .textTheme
                                                .displayLarge
                                          : Theme.of(context)
                                                .textTheme
                                                .displaySmall)
                                      ?.copyWith(height: 1.12),
                            ),
                            const SizedBox(height: 24),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 430),
                              child: Text(
                                'Build your program, log every session and see your progress. Your training, nutrition and recovery, connected.',
                                style: Theme.of(context).textTheme.bodyLarge
                                    ?.copyWith(
                                      color: Theme.of(context)
                                          .colorScheme
                                          .onSurfaceVariant,
                                    ),
                              ),
                            ),
                            const SizedBox(height: 30),
                            Wrap(
                              spacing: 16,
                              runSpacing: 12,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                FilledButton.icon(
                                  onPressed: () => context.go('/sign-up'),
                                  iconAlignment: IconAlignment.end,
                                  icon: const Icon(
                                    Icons.arrow_forward,
                                    size: 18,
                                  ),
                                  label: const Text('Begin your journey'),
                                ),
                                TextButton(
                                  onPressed: () => context.go('/sign-in'),
                                  child: const Text('Already a member?'),
                                ),
                              ],
                            ),
                            const SizedBox(height: 30),
                            Row(
                              children: [
                                Icon(
                                  Icons.check_circle_outline,
                                  size: 16,
                                  color: Theme.of(context)
                                      .colorScheme
                                      .secondary,
                                ),
                                const SizedBox(width: 8),
                                const Expanded(
                                  child: Text(
                                    'Your pace. Your goals. Your own kind of progress.',
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      );
                      final visual = Padding(
                        padding: EdgeInsets.only(
                          left: wide ? 40 : 0,
                          top: 24,
                          bottom: 24,
                        ),
                        child: AspectRatio(
                          aspectRatio:
                              (wide ? .95 : .8) /
                              MediaQuery.textScalerOf(context)
                                  .scale(1)
                                  .clamp(1, 2),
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
                                      colors: [
                                        Color(0x1012091F),
                                        Color(0xEE12091F),
                                      ],
                                    ),
                                  ),
                                ),
                                Padding(
                                  padding: const EdgeInsets.all(28),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 14,
                                          vertical: 9,
                                        ),
                                        decoration: BoxDecoration(
                                          color: const Color(0xEE00F0C8),
                                          borderRadius: BorderRadius.circular(
                                            30,
                                          ),
                                        ),
                                        child: const Text(
                                          'FITFORGE / TRAINING SYSTEM',
                                          style: TextStyle(
                                            color: AppTheme.night,
                                            fontSize: 10,
                                            fontWeight: FontWeight.w600,
                                            letterSpacing: 1.6,
                                          ),
                                        ),
                                      ),
                                      const Spacer(),
                                      const Eyebrow(
                                        'TRAIN. TRACK. REPEAT.',
                                        color: Color(0xFF00F0C8),
                                      ),
                                      const SizedBox(height: 12),
                                      Text(
                                        'Put your goals\nin motion.',
                                        style: Theme.of(context)
                                            .textTheme
                                            .headlineLarge
                                            ?.copyWith(color: Colors.white),
                                      ),
                                      const SizedBox(height: 20),
                                      const Divider(
                                        color: Color(0x55FFFFFF),
                                        height: 1,
                                      ),
                                      const SizedBox(height: 18),
                                      Wrap(
                                        spacing: 20,
                                        runSpacing: 10,
                                        children: [
                                          for (final label in [
                                            'TRAIN WITH INTENT',
                                            'FUEL YOUR DAY',
                                            'SEE YOUR GROWTH',
                                          ])
                                            Text(
                                              label,
                                              style: const TextStyle(
                                                color: Color(0xFFD7CBE5),
                                                fontSize: 9,
                                                letterSpacing: 1.1,
                                                fontWeight: FontWeight.w600,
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
                      );
                      return wide
                          ? Row(
                              children: [
                                Expanded(child: copy),
                                Expanded(child: visual),
                              ],
                            )
                          : Column(children: [copy, visual]);
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 30),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Eyebrow(
                          'A LITTLE STRUCTURE. A LOT OF POSSIBILITY.',
                        ),
                        const SizedBox(height: 14),
                        Text(
                          'Everything you need to keep moving.',
                          style: Theme.of(context).textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 24),
                        AdaptivePanels(
                          minWidth: 270,
                          children: [
                            FeatureTile(
                              number: '01',
                              icon: Icons.fitness_center_outlined,
                              title: 'Train with intention',
                              description: 'Build a personal training profile, save routines, and record every set.',
                              onTap: () => context.go('/sign-up'),
                            ),
                            FeatureTile(
                              number: '02',
                              icon: Icons.restaurant_outlined,
                              title: 'Nourish your progress',
                              description: 'Keep meals, hydration, and your daily habits in a single place.',
                              onTap: () => context.go('/sign-up'),
                            ),
                            FeatureTile(
                              number: '03',
                              icon: Icons.auto_awesome_outlined,
                              title: 'Find your next step',
                              description: 'Reflect on your history and ask your AI coach for a little perspective.',
                              onTap: () => context.go('/sign-up'),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  const Divider(),
                  Padding(
                    padding: const EdgeInsets.only(bottom: 28),
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 16,
                      runSpacing: 14,
                      children: [
                        Text(
                          'FITFORGE / Built for the long run.',
                          style: Theme.of(context).textTheme.bodySmall,
                        ),
                        TextButton(
                          onPressed: () => context.push('/privacy'),
                          child: const Text('Privacy & health information'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}
