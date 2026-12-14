import 'package:admissions/business/authentication.dart';
import 'package:admissions/features/home/home.dart';
import 'package:admissions/utils/navigation.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/widgets.dart';
import 'package:flutter/material.dart';

class RegisterScreen extends SignalConsumer {
  const RegisterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final error = authentication.error();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Create account')),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 400),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                spacing: 16,
                children: [
                  Text(
                    'Join Admissions',
                    style: theme.textTheme.headlineSmall,
                  ),
                  Text(
                    'Create an account to start applying.',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  TextFormField(
                    initialValue: authentication.name(),
                    textCapitalization: TextCapitalization.words,
                    autofillHints: const [AutofillHints.name],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Full name',
                      prefixIcon: Icon(Icons.person_outline),
                    ),
                    onChanged: authentication.name.set,
                  ),
                  TextFormField(
                    initialValue: authentication.email(),
                    keyboardType: TextInputType.emailAddress,
                    autofillHints: const [AutofillHints.email],
                    textInputAction: TextInputAction.next,
                    decoration: const InputDecoration(
                      labelText: 'Email',
                      prefixIcon: Icon(Icons.mail_outline),
                    ),
                    onChanged: authentication.email.set,
                  ),
                  TextFormField(
                    initialValue: authentication.password(),
                    obscureText: true,
                    autofillHints: const [AutofillHints.newPassword],
                    textInputAction: TextInputAction.done,
                    decoration: const InputDecoration(
                      labelText: 'Password',
                      helperText: 'At least 4 characters',
                      prefixIcon: Icon(Icons.lock_outline),
                    ),
                    onChanged: authentication.password.set,
                    onFieldSubmitted: (_) => _register(context, authentication),
                  ),
                  if (error != null) ErrorMessage(error),
                  FilledButton(
                    onPressed: authentication.isRegisterValid
                        ? () => _register(context, authentication)
                        : null,
                    child: const Text('Create account'),
                  ),
                  TextButton(
                    onPressed: () {
                      authentication.error.set(null);
                      context.pop();
                    },
                    child: const Text('Already registered? Sign in'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _register(
    BuildContext context,
    AuthenticationSystem authentication,
  ) async {
    if (await authentication.register() && context.mounted) {
      context.clearAndPush(const HomeScreen());
    }
  }
}
