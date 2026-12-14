import 'package:admissions/business/authentication.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:flutter/material.dart';

/// The user's choice in the exit confirmation dialog.
enum _ExitChoice { exit, logoutAndExit }

/// Asks the user to confirm closing the app. Signed in users can also clear
/// their session first. Completes to true when the app should close.
Future<bool> showExitDialog(BuildContext context) async {
  final authentication = context(authenticationProvider);
  final choice = await showDialog<_ExitChoice>(
    context: context,
    builder: (context) => ExitScreen(),
  );

  if (choice == _ExitChoice.logoutAndExit) {
    authentication.logout();
    return true;
  }
  return choice == _ExitChoice.exit; // Dismissed means stay
}

class ExitScreen extends SignalConsumer {
  const ExitScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final authentication = context(authenticationProvider);
    final authenticated = authentication.authenticated;
    return AlertDialog(
      title: const Text('Exit App'),
      content: Text(
        authenticated
            ? 'Do you want to log out before closing the application?'
            : 'Do you want to exit the application?',
      ),
      actions: [
        TextButton(
          // Dismiss the dialog without a choice
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        TextButton(
          onPressed: () => Navigator.of(context).pop(_ExitChoice.exit),
          child: const Text('Exit'),
        ),
        if (authenticated)
          TextButton(
            onPressed: () =>
                Navigator.of(context).pop(_ExitChoice.logoutAndExit),
            child: const Text('Logout & Exit'),
          ),
      ],
    );
  }
}
