import 'package:admissions/features/authentication/registeration_screen.dart';
import 'package:admissions/business/authentication.dart';
import 'package:admissions/features/home/home.dart';
import 'package:admissions/utils/navigation.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class AuthenticationScreen extends SignalConsumer {
  const AuthenticationScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final error = authentication.error();
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;

    return Scaffold(
      body: Column(
        children: [
          // Brand hero: the same aurora the profile header uses, so sign in
          // and the signed in pages share one visual language.
          AuroraBackground(
            child: SafeArea(
              bottom: false,
              child: SizedBox(
                height: 320,
                child: Center(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    spacing: 14,
                    children: [
                      Container(
                        width: 72,
                        height: 72,
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Icon(
                          Icons.school_rounded,
                          size: 36,
                          color: Colors.white,
                        ),
                      ),
                      Text(
                        'Admissions',
                        style: theme.textTheme.headlineMedium?.copyWith(
                          color: Colors.white,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'Sign in to manage your applications.',
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.85),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: Container(
              color: scheme.surface,
              child: SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 400),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      spacing: 16,
                      children: [
                        Card(
                          elevation: 0,
                          color: scheme.surfaceContainerHigh,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(22),
                            side: BorderSide(
                              color: scheme.outlineVariant.withValues(
                                alpha: 0.5,
                              ),
                            ),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(20),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              spacing: 16,
                              children: [
                                Text(
                                  'Welcome back',
                                  style: theme.textTheme.titleLarge,
                                ),
                                TextFormField(
                                  initialValue: authentication.email(),
                                  keyboardType: TextInputType.emailAddress,
                                  autofillHints: const [AutofillHints.email],
                                  textInputAction: TextInputAction.next,
                                  autofocus: true,
                                  decoration: const InputDecoration(
                                    labelText: 'Email',
                                    prefixIcon: Icon(Icons.mail_outline),
                                  ),
                                  onChanged: authentication.email.set,
                                ),
                                _PasswordField(
                                  initialValue: authentication.password(),
                                  onChanged: authentication.password.set,
                                  onSubmitted: (_) =>
                                      _login(context, authentication),
                                ),
                                if (error != null) ErrorMessage(error),
                                FilledButton(
                                  onPressed: authentication.isLoginValid
                                      ? () => _login(context, authentication)
                                      : null,
                                  child: const Padding(
                                    padding: EdgeInsets.symmetric(vertical: 4),
                                    child: Text('Sign in'),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        TextButton(
                          onPressed: () {
                            authentication.error.set(null);
                            context.push(const RegisterScreen());
                          },
                          child: const Text('No account yet? Register'),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _login(BuildContext context, AuthenticationSystem authentication) {
    if (authentication.login()) {
      context.clearAndPush(const HomeScreen());
    }
  }
}

/// Password input with a show/hide toggle; the only piece of local UI state
/// the sign in form needs.
class _PasswordField extends StatefulWidget {
  const _PasswordField({
    required this.initialValue,
    required this.onChanged,
    required this.onSubmitted,
  });

  final String initialValue;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  @override
  State<_PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<_PasswordField> {
  bool _obscure = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      initialValue: widget.initialValue,
      obscureText: _obscure,
      autofillHints: const [AutofillHints.password],
      textInputAction: TextInputAction.done,
      decoration: InputDecoration(
        labelText: 'Password',
        prefixIcon: const Icon(Icons.lock_outline),
        suffixIcon: IconButton(
          tooltip: _obscure ? 'Show password' : 'Hide password',
          icon: Icon(
            _obscure
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined,
          ),
          onPressed: () => setState(() => _obscure = !_obscure),
        ),
      ),
      onChanged: widget.onChanged,
      onFieldSubmitted: widget.onSubmitted,
    );
  }
}
