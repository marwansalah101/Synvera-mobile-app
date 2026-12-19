import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/i18n.dart';
import '../../core/icons.dart';
import '../../core/session/locale.dart';
import '../../core/session/session.dart';
import '../../core/theme.dart';
import '../../widgets/basics.dart';
import '../../widgets/fields.dart';
import '../../widgets/page.dart';

String? validateEmail(L10n l, String value) =>
    RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(value)
        ? null
        : l('Enter a full email address, like name@clinic.com',
            'أدخل بريدًا إلكترونيًا كاملًا مثل name@clinic.com');

/// The navy frame around every signed-out screen.
class AuthFrame extends StatelessWidget {
  const AuthFrame({required this.title, required this.child, this.message, this.onBack, super.key});

  final String title;
  final String? message;
  final Widget child;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) => Scaffold(
        backgroundColor: AppColors.navy,
        body: SafeArea(
          bottom: false,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: Gap.sm, vertical: Gap.xs),
                child: Row(
                  children: [
                    if (onBack != null)
                      IconButton(
                        tooltip: context.l('Back', 'رجوع'),
                        onPressed: onBack,
                        icon: const Icon(AppIcons.caretLeft, color: Colors.white),
                      ),
                    const Spacer(),
                    const LanguageButton(),
                  ],
                ),
              ),
              const Padding(
                padding: EdgeInsets.only(top: Gap.sm, bottom: Gap.xl),
                child: BrandMark(),
              ),
              Expanded(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
                  ),
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(Gap.xl, Gap.xxl, Gap.xl, Gap.xl),
                    children: [
                      Center(
                        child: ConstrainedBox(
                          constraints: const BoxConstraints(maxWidth: 440),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(title, style: context.text.headlineSmall),
                              if (message != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: Text(
                                    message!,
                                    style: context.text.bodyMedium!.tint(AppColors.muted),
                                  ),
                                ),
                              const SizedBox(height: Gap.xl),
                              child,
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      );
}

class BrandMark extends StatelessWidget {
  const BrandMark({super.key});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisAlignment: MainAxisAlignment.center,
        textDirection: TextDirection.ltr,
        children: [
          Image.asset('assets/brand/symbol_white.png', height: 34, excludeFromSemantics: true),
          const SizedBox(width: 10),
          Text('Synvera', style: context.text.headlineSmall!.white.copyWith(fontSize: 24)),
        ],
      );
}

class LanguageButton extends ConsumerWidget {
  const LanguageButton({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) => TextButton(
        onPressed: ref.read(localeProvider.notifier).toggle,
        style: TextButton.styleFrom(
          foregroundColor: Colors.white,
          minimumSize: const Size(minTouch, minTouch),
        ),
        // Each language is named in itself, so it can be found by its readers.
        child: Text(
          context.l('العربية', 'English'),
          style: context.text.titleSmall!.white,
        ),
      );
}

class SplashScreen extends StatelessWidget {
  const SplashScreen({super.key});

  @override
  Widget build(BuildContext context) => const Scaffold(
        backgroundColor: AppColors.navy,
        body: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              BrandMark(),
              SizedBox(height: Gap.xl),
              SizedBox.square(
                dimension: 24,
                child: CircularProgressIndicator(strokeWidth: 2.4, color: Colors.white),
              ),
            ],
          ),
        ),
      );
}

class SignInScreen extends ConsumerStatefulWidget {
  const SignInScreen({super.key});

  @override
  ConsumerState<SignInScreen> createState() => _SignInScreenState();
}

class _SignInScreenState extends ConsumerState<SignInScreen> with Submitting {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _signIn() async {
    if (!_form.currentState!.validate()) return;
    await submit(() => ref.read(sessionProvider.notifier).signIn(_email.text, _password.text));
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final session = ref.watch(sessionProvider);
    final expired = session is SignedOut && session.expired;
    return AuthFrame(
      title: l('Sign in to your clinic', 'سجّل الدخول إلى عيادتك'),
      message: l('Use the same account as Synvera on the web.', 'استخدم نفس حسابك على موقع سينفيرا.'),
      child: Form(
        key: _form,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (expired && submitError == null)
                Padding(
                  padding: const EdgeInsets.only(bottom: Gap.lg),
                  child: Notice(l('Your session ended. Sign in again.',
                      'انتهت الجلسة. سجّل الدخول مرة أخرى.')),
                ),
              AppField(
                label: l('Email', 'البريد الإلكتروني'),
                controller: _email,
                kind: FieldKind.email,
                autofillHints: const [AutofillHints.email],
                validator: (value) => validateEmail(l, value),
              ),
              AppField(
                label: l('Password', 'كلمة المرور'),
                controller: _password,
                kind: FieldKind.password,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.password],
                onSubmitted: _signIn,
              ),
              submitNotice,
              AppButton(l('Sign in', 'تسجيل الدخول'), busy: busy, onPressed: _signIn),
              const SizedBox(height: Gap.sm),
              AppButton(
                l('Forgot password', 'نسيت كلمة المرور'),
                kind: ButtonKind.ghost,
                onPressed: () => context.push('/forgot-password'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> with Submitting {
  final _form = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _code = TextEditingController();
  final _password = TextEditingController();
  bool _codeSent = false;

  @override
  void dispose() {
    _email.dispose();
    _code.dispose();
    _password.dispose();
    super.dispose();
  }

  Future<void> _next() async {
    if (!_form.currentState!.validate()) return;
    final session = ref.read(sessionProvider.notifier);
    if (!_codeSent) {
      if (await submit(() => session.requestPasswordCode(_email.text)) && mounted) {
        setState(() => _codeSent = true);
      }
      return;
    }
    final done = await submit(() => session.resetPassword(
          email: _email.text,
          code: _code.text,
          newPassword: _password.text,
        ));
    if (!done || !mounted) return;
    showMessage(context, context.l('Password changed. Sign in with the new one.',
        'تم تغيير كلمة المرور. سجّل الدخول بالجديدة.'));
    context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final l = context.l;
    return AuthFrame(
      onBack: () => context.pop(),
      title: l('Set a new password', 'تعيين كلمة مرور جديدة'),
      message: _codeSent
          ? l('If this email has an account, a 6-digit code is on its way to it.',
              'إذا كان هذا البريد مسجلًا، سيصلك عليه كود من 6 أرقام.')
          : l('We will email you a 6-digit code.', 'سنرسل لك كودًا من 6 أرقام على بريدك الإلكتروني.'),
      child: Form(
        key: _form,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (!_codeSent)
              AppField(
                label: l('Email', 'البريد الإلكتروني'),
                controller: _email,
                kind: FieldKind.email,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                validator: (value) => validateEmail(l, value),
                onSubmitted: _next,
              )
            else ...[
              AppField(
                label: l('Code', 'الكود'),
                controller: _code,
                kind: FieldKind.code,
                maxLength: 6,
                autofillHints: const [AutofillHints.oneTimeCode],
                validator: (value) =>
                    value.length == 6 ? null : l('Enter all 6 digits', 'أدخل الأرقام الستة'),
              ),
              AppField(
                label: l('New password', 'كلمة المرور الجديدة'),
                controller: _password,
                kind: FieldKind.password,
                action: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: (value) => value.length < 8 || value.length > 72
                    ? l('Use 8 to 72 characters', 'استخدم من 8 إلى 72 حرفًا')
                    : null,
                onSubmitted: _next,
              ),
            ],
            submitNotice,
            AppButton(
              _codeSent ? l('Change password', 'تغيير كلمة المرور') : l('Send code', 'إرسال الكود'),
              busy: busy,
              onPressed: _next,
            ),
            if (_codeSent) ...[
              const SizedBox(height: Gap.sm),
              AppButton(
                l('Use another email', 'استخدم بريدًا آخر'),
                kind: ButtonKind.ghost,
                onPressed: () => setState(() {
                  _codeSent = false;
                  submitError = null;
                }),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Shown when the account is fine but the clinic cannot be opened.
class SessionHaltScreen extends ConsumerStatefulWidget {
  const SessionHaltScreen({super.key});

  @override
  ConsumerState<SessionHaltScreen> createState() => _SessionHaltScreenState();
}

class _SessionHaltScreenState extends ConsumerState<SessionHaltScreen> {
  @override
  Widget build(BuildContext context) {
    final l = context.l;
    final session = ref.watch(sessionProvider);
    final (title, message) = switch (session) {
      SessionBlocked(reason: BlockReason.subscriptionInactive) => (
          l('The clinic subscription is not active', 'اشتراك العيادة غير نشط'),
          l('The clinic owner can renew it from Synvera on the web. Your records are safe and will be here once it is active.',
              'يمكن لمالك العيادة تجديده من موقع سينفيرا. بياناتك محفوظة وستظهر هنا بعد التفعيل.'),
        ),
      SessionBlocked(reason: BlockReason.setupIncomplete) => (
          l('Finish setting up the clinic', 'أكمل إعداد العيادة'),
          l('This account is not linked to a clinic yet. Finish the setup from Synvera on the web, then check again.',
              'هذا الحساب غير مرتبط بعيادة بعد. أكمل الإعداد من موقع سينفيرا ثم أعد التحقق.'),
        ),
      SessionBlocked(reason: BlockReason.notClinicStaff) => (
          l('This app is for clinic staff', 'هذا التطبيق لفريق العيادة'),
          l('This account is not an active member of a clinic. Sign in with your clinic account.',
              'هذا الحساب ليس عضوًا نشطًا في عيادة. سجّل الدخول بحساب العيادة.'),
        ),
      _ => (
          l('Synvera could not be reached', 'تعذر الاتصال بسينفيرا'),
          l('Check the internet connection, then try again. You are still signed in.',
              'تحقق من اتصال الإنترنت ثم حاول مرة أخرى. ما زلت مسجل الدخول.'),
        ),
    };
    return AuthFrame(
      title: title,
      message: message,
      child: Column(
        children: [
          AppButton(
            l('Check again', 'أعد التحقق'),
            icon: AppIcons.arrowClockwise,
            onPressed: ref.read(sessionProvider.notifier).restore,
          ),
          const SizedBox(height: Gap.sm),
          AppButton(
            l('Sign out', 'تسجيل الخروج'),
            kind: ButtonKind.ghost,
            onPressed: ref.read(sessionProvider.notifier).signOut,
          ),
        ],
      ),
    );
  }
}
