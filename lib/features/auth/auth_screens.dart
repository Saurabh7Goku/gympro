import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/session.dart';
import '../../models/models.dart';
import '../../theme/app_theme.dart';
import '../../ui/kit.dart';
import '../../ui/look.dart';
import '../../web/welcome.dart';

class WelcomeScreen extends ConsumerWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (onWeb && MediaQuery.sizeOf(context).width >= 900) return const WebWelcome();
    final cloud = ref.watch(cloudReadyProvider), session = ref.read(sessionProvider.notifier);
    const white = Colors.white;
    final c = context.c, back = c.dark ? c.bg : c.heroDeep;
    final sample = OutlinedButton.styleFrom(foregroundColor: white, backgroundColor: white.withValues(alpha: .16), side: BorderSide.none, padding: const EdgeInsets.symmetric(horizontal: 12));
    return SystemBars(light: true, solid: true, child: Scaffold(
      backgroundColor: back,
      body: Stack(children: [
        Positioned(left: 0, right: 0, top: 0, height: MediaQuery.sizeOf(context).height * .72, child: Cover('welcome', fade: back, fadeFrom: .25)),
        // Hides the hairline where the photo ends between two pixels.
        Positioned(left: 0, right: 0, top: MediaQuery.sizeOf(context).height * .72 - 2, height: 4, child: ColoredBox(color: back)),
        SafeArea(
          child: LayoutBuilder(
            builder: (context, box) => SingleChildScrollView(
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Center(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(maxWidth: 520, minHeight: box.maxHeight),
                    child: Padding(
                      padding: const EdgeInsets.fromLTRB(Gap.xl, 220, Gap.xl, Gap.xl),
                      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, mainAxisAlignment: MainAxisAlignment.end, children: [
                        Text('GymPro', style: context.t.titleLarge?.copyWith(color: c.dark ? white : c.pop)),
                        const SizedBox(height: Gap.s),
                        Text('Run the gym. Train in it too.', style: context.display(50, color: white)),
                        const SizedBox(height: Gap.m),
                        Text('Owners look after members, fees and attendance. Members get guided workouts, food tracking and their progress.', style: context.t.bodyLarge?.copyWith(color: white)),
                        const SizedBox(height: Gap.xl),
                        if (cloud) ...[
                          FilledButton(style: photoButton(context), onPressed: () => push(context, const AccountScreen(create: true)), child: const Text('Create account')),
                          const SizedBox(height: Gap.m),
                          OutlinedButton(style: sample, onPressed: () => push(context, const AccountScreen(create: false)), child: const Text('Sign in')),
                          const SizedBox(height: Gap.xl),
                        ],
                        Text('Look around a sample gym, no account needed', style: context.t.labelMedium?.copyWith(color: white)),
                        const SizedBox(height: Gap.s),
                        Row(children: [
                          Expanded(child: OutlinedButton(style: cloud ? sample : photoButton(context), onPressed: () => session.openDemo(Role.owner), child: const Text('Open as owner', textAlign: TextAlign.center))),
                          const SizedBox(width: Gap.m),
                          Expanded(child: OutlinedButton(style: sample, onPressed: () => session.openDemo(Role.member), child: const Text('Open as member', textAlign: TextAlign.center))),
                        ]),
                      ]),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ]),
    ));
  }
}

class AccountScreen extends ConsumerStatefulWidget {
  const AccountScreen({required this.create, super.key});
  final bool create;
  @override
  ConsumerState<AccountScreen> createState() => _AccountScreenState();
}

class _AccountScreenState extends ConsumerState<AccountScreen> {
  final _form = GlobalKey<FormState>();
  final _name = TextEditingController(), _email = TextEditingController(), _password = TextEditingController();
  late bool _create = widget.create;
  String? _error;

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() => _error = null);
    if (!_form.currentState!.validate()) return;
    final s = ref.read(sessionProvider.notifier);
    try {
      // The app rebuilds on its own once the account is signed in.
      _create ? await s.signUp(_name.text, _email.text, _password.text) : await s.signIn(_email.text, _password.text);
    } on Problem catch (e) {
      if (mounted) setState(() => _error = e.message);
    }
  }

  Future<void> _reset() async {
    if (!_email.text.contains('@')) return setState(() => _error = 'Enter your email above first.');
    await attempt(context, () => ref.read(sessionProvider.notifier).resetPassword(_email.text), done: 'If that email has an account, a reset link is on its way.');
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(),
        body: Form(
          key: _form,
          child: AutofillGroup(
            child: PageList(maxWidth: 440, children: [
              Text(_create ? 'Create your account' : 'Welcome back', style: context.t.headlineLarge),
              const SizedBox(height: Gap.xs),
              Text(_create ? 'Next you will set up your gym or join one with its code.' : 'Sign in with the email you registered.', style: context.t.bodyMedium?.copyWith(color: context.c.muted)),
              const SizedBox(height: Gap.xl),
              if (_create) Field('Full name', _name, required: true, autofill: const [AutofillHints.name], caps: TextCapitalization.words),
              Field('Email', _email, required: true, keyboard: TextInputType.emailAddress, caps: TextCapitalization.none, autofill: const [AutofillHints.email],
                  validate: (s) => s.contains('@') && s.contains('.') ? null : 'Enter a valid email address'),
              Field('Password', _password, required: true, obscure: true, autofill: [_create ? AutofillHints.newPassword : AutofillHints.password],
                  action: TextInputAction.done, onSubmit: _go, helper: _create ? 'At least 8 characters' : null,
                  validate: (s) => _create && s.length < 8 ? 'Use at least 8 characters' : null),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.l),
                  child: Semantics(liveRegion: true, child: Text(_error!, style: context.t.bodyMedium?.copyWith(color: context.c.red))),
                ),
              BusyButton(_create ? 'Create account' : 'Sign in', _go),
              const SizedBox(height: Gap.s),
              TextButton(onPressed: () => setState(() => _create = !_create), child: Text(_create ? 'I already have an account' : 'Create an account instead')),
              if (!_create) TextButton(onPressed: _reset, child: const Text('Forgot password')),
            ]),
          ),
        ),
      );
}

class ChooseGymScreen extends ConsumerStatefulWidget {
  const ChooseGymScreen({super.key});
  @override
  ConsumerState<ChooseGymScreen> createState() => _ChooseGymScreenState();
}

class _ChooseGymScreenState extends ConsumerState<ChooseGymScreen> {
  final _form = GlobalKey<FormState>();
  final _code = TextEditingController(), _phone = TextEditingController(), _gym = TextEditingController();
  bool _owner = false;

  @override
  void dispose() {
    _code.dispose();
    _phone.dispose();
    _gym.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    if (!_form.currentState!.validate()) return;
    final s = ref.read(sessionProvider.notifier);
    await attempt(context, () => _owner ? s.createGym(name: _gym.text, phone: _phone.text) : s.joinGym(code: _code.text, phone: _phone.text));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
        appBar: AppBar(actions: [TextButton(onPressed: () => ref.read(sessionProvider.notifier).signOut(), child: const Text('Sign out'))]),
        body: Form(
          key: _form,
          child: PageList(maxWidth: 440, children: [
            Text(_owner ? 'Set up your gym' : 'Join your gym', style: context.t.headlineLarge),
            const SizedBox(height: Gap.l),
            SegmentedButton(
              segments: const [ButtonSegment(value: false, label: Text('I am a member')), ButtonSegment(value: true, label: Text('I own a gym'))],
              selected: {_owner}, showSelectedIcon: false, onSelectionChanged: (s) => setState(() => _owner = s.first),
            ),
            const SizedBox(height: Gap.xl),
            if (_owner)
              Field('Gym name', _gym, required: true, caps: TextCapitalization.words)
            else
              Field('Gym code', _code, required: true, hint: 'Six letters and numbers', caps: TextCapitalization.characters, helper: 'Ask at the front desk. The owner finds it under More.'),
            Field('Phone number', _phone, required: true, keyboard: TextInputType.phone, autofill: const [AutofillHints.telephoneNumber], action: TextInputAction.done,
                helper: _owner ? 'Members see this as the gym contact.' : 'The gym uses this to match your membership.',
                validate: (s) => s.replaceAll(RegExp(r'\D'), '').length >= 10 ? null : 'Enter a full phone number'),
            BusyButton(_owner ? 'Create gym' : 'Ask to join', _go),
            if (ref.watch(sessionProvider).error case final e?) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text(e, style: context.t.bodyMedium?.copyWith(color: context.c.red))),
          ]),
        ),
      );
}

class WaitingScreen extends ConsumerWidget {
  const WaitingScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(sessionProvider);
    return Scaffold(
      appBar: AppBar(actions: [TextButton(onPressed: () => ref.read(sessionProvider.notifier).signOut(), child: const Text('Sign out'))]),
      body: PageList(maxWidth: 440, children: [
        const SizedBox(height: Gap.xl),
        Icon(Icons.hourglass_top_rounded, size: 40, color: context.c.accent),
        const SizedBox(height: Gap.l),
        Text('Waiting for your gym', style: context.t.headlineLarge),
        const SizedBox(height: Gap.s),
        Text('The front desk has your request. This screen opens your account as soon as they approve it.', style: context.t.bodyLarge),
        if (s.error != null) Padding(padding: const EdgeInsets.only(top: Gap.l), child: Text(s.error!, style: context.t.bodyMedium?.copyWith(color: context.c.red))),
        const SizedBox(height: Gap.xl),
        OutlinedButton(onPressed: () => attempt(context, () => ref.read(sessionProvider.notifier).cancelJoin()), child: const Text('Cancel request')),
      ]),
    );
  }
}
