import 'package:dio/dio.dart';
import 'package:get_it/get_it.dart';

import '../../domain/environment_settings.dart';
import '../../domain/repositories/device_runtime_repository.dart';
import '../../domain/repositories/shorten_url_repository.dart';
import '../../external/datasources/device_runtime_datasource.dart';
import '../../external/datasources/shorten_url_datasource.dart';
import '../../external/interceptors/dio_failure_handling_interceptor.dart';
import '../../external/stores/shorten_url_history_store.dart';
import '../../external/repositories/device_runtime_repository_impl.dart';
import '../../external/repositories/shorten_url_repository_impl.dart';
import 'controllers/app_store.dart';

class AppDependencies {
  static final GetIt _app = GetIt.asNewInstance();

  static void init() {
    _registerAll(_app);
  }

  static void _registerAll(GetIt i) {
    const environment = EnvironmentSettings();

    i.registerSingleton(environment);

    final dio = Dio();

    dio.interceptors.add(DioFailureHandlingInterceptor(environment));

    i.registerSingleton(dio);
    i.registerSingleton(AppStore());

    i.registerLazySingleton(ShortenUrlHistoryStore.new);

    i.registerFactory(
      () => ShortenUrlDatasource(
        dio,
        i.get(),
      ),
    );

    i.registerFactory(
      () => const DeviceRuntimeDatasource(),
    );

    i.registerFactory<DeviceRuntimeRepository>(
      () => DeviceRuntimeRepositoryImpl(
        i.get(),
      ),
    );

    i.registerFactory<ShortenUrlRepository>(
      () => ShortenUrlRepositoryImpl(i.get()),
    );
  }

  static void restart() {
    _app.reset();
  }

  static T get<T extends Object>({
    dynamic param1,
    dynamic param2,
    String? instanceName,
    Type? type,
  }) => _app.get();

  static void registerSingleton<T extends Object>(T instance) {
    _app.registerSingleton(instance);
  }
}
