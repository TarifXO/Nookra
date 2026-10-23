import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../core/brand.dart';
import '../../data/commerce_repository.dart';
import '../../core/copy.dart';
import '../../core/store_controller.dart';

class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key, required this.store, this.admin = false});
  final StoreController store;
  final bool admin;
  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final form = GlobalKey<FormState>();
  final name = TextEditingController();
  final email = TextEditingController(), password = TextEditingController();
  bool registering = false, busy = false, obscure = true;
  String? message;
  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final copy = Copy.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(
          widget.admin
              ? copy.t('دخول الإدارة', 'Admin sign-in')
              : copy.t('حساب العميل', 'Customer account'),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(28),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 430),
            child: Form(
              key: form,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(
                    widget.admin
                        ? Icons.admin_panel_settings_outlined
                        : Icons.spa_outlined,
                    size: 40,
                    color: Brand.clay,
                  ),
                  const SizedBox(height: 24),
                  Text(
                    widget.admin
                        ? copy.t('إدارة متجرك.', 'Your store, in control.')
                        : registering
                        ? copy.t('مكانك بيننا.', 'Make yourself at home.')
                        : copy.t('أهلًا بعودتك.', 'Welcome back.'),
                    style: Theme.of(context).textTheme.headlineMedium,
                  ),
                  const SizedBox(height: 9),
                  Text(
                    widget.admin
                        ? copy.t(
                            'دخول خاص بالحسابات التي منحها المالك صلاحية الإدارة. لا يمكن إنشاء حساب إدارة من التطبيق.',
                            'For accounts granted admin access by the owner. Admin accounts cannot be created from the app.',
                          )
                        : copy.t(
                            'احفظ اختياراتك وتابع طلباتك بسهولة.',
                            'Keep your favorites close and your orders in sight.',
                          ),
                    style: const TextStyle(color: Brand.muted),
                  ),
                  const SizedBox(height: 30),
                  if (registering && !widget.admin) ...[
                    TextFormField(
                      key: const ValueKey('signup-name'),
                      controller: name,
                      autofillHints: const [AutofillHints.name],
                      textCapitalization: TextCapitalization.words,
                      textInputAction: TextInputAction.next,
                      maxLength: 80,
                      decoration: InputDecoration(
                        labelText: copy.t('الاسم', 'Your name'),
                      ),
                      validator: (value) {
                        try {
                          normalizeDisplayName(value ?? '');
                          return null;
                        } on ArgumentError {
                          return copy.t(
                            'أدخل اسمًا من حرفين إلى ٨٠ حرفًا',
                            'Enter a name between 2 and 80 characters',
                          );
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                  ],
                  TextFormField(
                    key: const ValueKey('auth-email'),
                    controller: email,
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: copy.t('البريد الإلكتروني', 'Email address'),
                    ),
                    validator: (value) =>
                        RegExp(
                          r'^[^@\s]+@[^@\s]+\.[^@\s]+$',
                        ).hasMatch(value?.trim() ?? '')
                        ? null
                        : copy.t(
                            'أدخل بريدًا إلكترونيًا صحيحًا',
                            'Enter a valid email address',
                          ),
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    key: const ValueKey('auth-password'),
                    controller: password,
                    obscureText: obscure,
                    autofillHints: registering
                        ? const [AutofillHints.newPassword]
                        : const [AutofillHints.password],
                    textDirection: TextDirection.ltr,
                    decoration: InputDecoration(
                      labelText: copy.t('كلمة المرور', 'Password'),
                      suffixIcon: IconButton(
                        tooltip: copy.t('إظهار كلمة المرور', 'Show password'),
                        onPressed: () => setState(() => obscure = !obscure),
                        icon: Icon(
                          obscure
                              ? Icons.visibility_outlined
                              : Icons.visibility_off_outlined,
                        ),
                      ),
                    ),
                    validator: (value) => (value?.length ?? 0) >= 8
                        ? null
                        : copy.t(
                            'استخدم ٨ أحرف على الأقل',
                            'Use at least 8 characters',
                          ),
                  ),
                  if (!registering)
                    Align(
                      alignment: AlignmentDirectional.centerEnd,
                      child: TextButton(
                        onPressed: busy ? null : _reset,
                        child: Text(
                          copy.t('نسيت كلمة المرور؟', 'Forgot password?'),
                        ),
                      ),
                    ),
                  if (message != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      child: Text(
                        message!,
                        style: const TextStyle(color: Brand.clay, fontSize: 12),
                      ),
                    ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      onPressed: busy ? null : _submit,
                      child: busy
                          ? const SizedBox(
                              width: 20,
                              height: 20,
                              child: CircularProgressIndicator(strokeWidth: 2),
                            )
                          : Text(
                              registering
                                  ? copy.t('إنشاء حساب', 'Create account')
                                  : copy.t('تسجيل الدخول', 'Sign in'),
                            ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (!widget.admin)
                    Center(
                      child: TextButton(
                        onPressed: busy
                            ? null
                            : () => setState(() {
                                registering = !registering;
                                message = null;
                              }),
                        child: Text(
                          registering
                              ? copy.t(
                                  'لديك حساب؟ سجّل الدخول',
                                  'Already at home? Sign in',
                                )
                              : copy.t(
                                  'جديد هنا؟ أنشئ حسابًا',
                                  'New here? Create an account',
                                ),
                        ),
                      ),
                    ),
                  if (widget.store.demo)
                    Text(
                      copy.t(
                        'أنت في المعاينة التجريبية. استخدم أي بريد وكلمة مرور من ٨ أحرف.',
                        'You are in the demo. Use any email and an 8-character password.',
                      ),
                      style: const TextStyle(fontSize: 11, color: Brand.muted),
                    ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _submit() async {
    if (!form.currentState!.validate()) {
      return;
    }
    setState(() {
      busy = true;
      message = null;
    });
    try {
      await widget.store.authenticate(
        email.text,
        password.text,
        register: registering,
        admin: widget.admin,
        displayName: name.text,
      );
      if (mounted && Navigator.canPop(context)) {
        Navigator.pop(context);
      }
    } on AdminAccessDenied {
      if (mounted) {
        setState(
          () => message = Copy.of(context).t(
            'هذا حساب عميل ولا يملك صلاحية الإدارة. استخدم حساب الإدارة المصرح به.',
            'This customer account has no admin access. Use your authorized admin account.',
          ),
        );
      }
    } on FirebaseAuthException catch (error) {
      if (mounted) {
        setState(() => message = _authMessage(error.code));
      }
    } catch (_) {
      if (mounted) {
        setState(() => message = Copy.of(context).genericError);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }

  String _authMessage(String code) {
    final copy = Copy.of(context);
    return switch (code) {
      'email-already-in-use' => copy.t(
        'هذا البريد مسجل بالفعل. جرّب تسجيل الدخول.',
        'This email is already registered. Try signing in.',
      ),
      'weak-password' => copy.t(
        'اختر كلمة مرور أقوى.',
        'Choose a stronger password.',
      ),
      'too-many-requests' => copy.t(
        'محاولات كثيرة. انتظر قليلًا ثم حاول مجددًا.',
        'Too many attempts. Please wait and try again.',
      ),
      'network-request-failed' => copy.t(
        'تحقق من اتصالك بالإنترنت.',
        'Check your internet connection.',
      ),
      _ => copy.t(
        'تعذر الدخول. راجع البريد وكلمة المرور.',
        'Could not sign in. Check your email and password.',
      ),
    };
  }

  Future<void> _reset() async {
    if (!email.text.contains('@')) {
      setState(
        () => message = Copy.of(
          context,
        ).t('أدخل بريدك الإلكتروني أولًا.', 'Enter your email address first.'),
      );
      return;
    }
    setState(() => busy = true);
    try {
      await widget.store.repository.resetPassword(email.text);
      if (mounted) {
        setState(
          () => message = Copy.of(context).t(
            'إذا كان البريد مسجلًا، ستصلك رسالة استعادة.',
            'If the email is registered, a reset link will arrive shortly.',
          ),
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => message = Copy.of(context).genericError);
      }
    } finally {
      if (mounted) {
        setState(() => busy = false);
      }
    }
  }
}
