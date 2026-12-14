import 'package:admissions/business/authentication.dart';
import 'package:admissions/features/authentication/authentication_screen.dart';
import 'package:admissions/features/exit/exit_dialog.dart';
import 'package:admissions/features/home/home.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/provider.dart';
import 'package:admissions/utils/router.dart';
import 'package:flutter/material.dart';

final navigatorKeyProvider = provider((f) => GlobalKey<NavigatorState>());

/// The app's router: it starts on the page matching the restored session and
/// keeps signed out users on the authentication screen.
final router = provider(
  (f) {
    final authentication = authenticationProvider(f);
    final navigatorKey = navigatorKeyProvider(f);
    return AppRouter(
      navigatorKey: navigatorKey,
      home: authentication.authenticated
          ? const HomeScreen()
          : const AuthenticationScreen(),
      guards: [
        (current, proposed) {
          if (authentication.authenticated) return proposed;
          if (proposed.isNotEmpty && proposed.first is AuthenticationScreen) {
            return proposed;
          }
          return [const AuthenticationScreen()];
        },
      ],
      onExitAttempt: () async {
        final navigatorContext = navigatorKey.currentContext;
        if (navigatorContext == null) return false;
        return showExitDialog(navigatorContext);
      },
    );
  },
);

extension NavigationExtension on BuildContext {
  AppRouter get _router => router(this);

  Future<T?> push<T>(SignalConsumer page) => _router.push<T>(page);

  void pop<T>([T? result]) {
    final modalRoute = ModalRoute.of(this);
    // If we are inside a dialog, bottom sheet, or popup (not the primary page route)
    if (modalRoute != null && !modalRoute.isFirst) {
      Navigator.of(this).pop(result);
    } else {
      // Otherwise, pop from your custom router stack
      _router.pop(result);
    }
  }

  void replace(SignalConsumer page) => _router.replace(page);

  void clearAndPush(SignalConsumer page) => _router.clearAndNavigate(page);
}
