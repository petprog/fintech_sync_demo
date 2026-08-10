import 'package:get_it/get_it.dart';
import 'package:injectable/injectable.dart';

import 'injection.config.dart';

/// Global service locator instance.
///
/// [Interview note]: We use GetIt + Injectable for DI because:
/// - GetIt provides a simple, compile-time-safe service locator.
/// - Injectable auto-generates the registration boilerplate via code gen.
/// - Named environments (`dev`, `prod`, `test`) allow swapping mock vs
///   real implementations without changing business logic.
///
/// Trade-off vs. Provider/Riverpod for DI: GetIt is framework-agnostic
/// and works outside the widget tree (e.g., in Isolates, platform channels),
/// which is critical for the sync engine that runs independently of the UI.
final GetIt getIt = GetIt.instance;

@InjectableInit(
  initializerName: 'init',
  preferRelativeImports: true,
  asExtension: true,
)
Future<void> configureDependencies({String? environment}) async {
  getIt.init(environment: environment ?? Environment.dev);
}

/// Environment constants for DI registration.
abstract class Env {
  static const String dev = 'dev';
  static const String prod = 'prod';
  static const String test = 'test';
}
