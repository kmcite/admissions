import 'package:admissions/domain/api/crud_repository.dart';
import 'package:admissions/domain/models/programs.dart';
import 'package:admissions/domain/models/user.dart';
import 'package:admissions/services/session.dart';
import 'package:admissions/utils/core.dart';
import 'package:admissions/utils/navigation.dart';
import 'package:admissions/utils/provider.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_database/shared_database.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Back is handled by the app itself (exit confirmation), so the platform must
  // not finish the activity on its own.
  SystemNavigator.setFrameworkHandlesBack(true);

  await SharedDatabase.open();
  await SharedDatabase.ensureCollection(userCollection);
  await SharedDatabase.ensureCollection(programCollection);
  await SharedDatabase.ensureCollection(sessionCollection);

  final usersRepository = CrudRepository<User>(
    collection: userCollection,
    fromJson: User.fromJson,
    toJson: (user) => user.toJson(),
  );
  final programsRepository = CrudRepository<Program>(
    collection: programCollection,
    fromJson: Program.fromJson,
    toJson: (program) => program.toJson(),
  );
  await usersRepository.ensureLoaded();
  await programsRepository.ensureLoaded();

  final session = SessionService();
  await session.load();

  runApp(
    ProviderScope(
      overrides: [
        Override(usersRepositoryProvider, usersRepository),
        Override(programsRepositoryProvider, programsRepository),
        Override(sessionServiceProvider, session),
      ],
      child: const AdmissionsApp(),
    ),
  );
}

/// Currently requested brightness, toggled from the home app bar.
final dark = signal(false);

class AdmissionsApp extends SignalConsumer {
  const AdmissionsApp({super.key});

  @override
  Widget build(BuildContext context) {
    final isDark = dark();
    return MaterialApp.router(
      routerConfig: router(context),
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.light,
        ),
        useMaterial3: true,
      ),
      darkTheme: ThemeData(
        colorScheme: ColorScheme.fromSeed(
          seedColor: Colors.indigo,
          brightness: Brightness.dark,
        ),
        useMaterial3: true,
      ),
      themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
    );
  }
}