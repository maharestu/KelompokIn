import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/network/dio_api_client.dart';
import 'core/network/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/file_provider.dart';
import 'providers/group_provider.dart';
import 'providers/task_provider.dart';
import 'repositories/api/laravel_auth_repository.dart';
import 'repositories/api/laravel_file_repository.dart';
import 'repositories/api/laravel_group_repository.dart';
import 'repositories/api/laravel_task_repository.dart';
import 'repositories/contracts/auth_repository.dart';
import 'repositories/contracts/file_repository.dart';
import 'repositories/contracts/group_repository.dart';
import 'repositories/contracts/task_repository.dart';
import 'repositories/mock/mock_auth_repository.dart';
import 'repositories/mock/mock_file_repository.dart';
import 'repositories/mock/mock_group_repository.dart';
import 'repositories/mock/mock_seed_data.dart';
import 'repositories/mock/mock_task_repository.dart';
import 'routes/app_router.dart';

/// Root widget aplikasi KelompokIn.
/// Secara default terhubung ke Laravel REST API (`useMock = false`).
/// Dapat diarahkan ke mode Mock untuk testing atau via `--dart-define=USE_MOCK=true`.
class KelompokInApp extends StatefulWidget {
  final bool useMock;
  final MockSeedData? seedData;
  final Duration mockDelay;
  final String? apiBaseUrl;

  const KelompokInApp({
    super.key,
    this.useMock = const bool.fromEnvironment('USE_MOCK', defaultValue: false),
    this.seedData,
    this.mockDelay = const Duration(milliseconds: 450),
    this.apiBaseUrl,
  });

  @override
  State<KelompokInApp> createState() => _KelompokInAppState();
}

class _KelompokInAppState extends State<KelompokInApp> {
  late final TokenStorage _tokenStorage;
  late final AuthRepository _authRepository;
  late final GroupRepository _groupRepository;
  late final TaskRepository _taskRepository;
  late final FileRepository _fileRepository;
  late final AuthProvider _authProvider;
  late final GroupProvider _groupProvider;
  late final TaskProvider _taskProvider;
  late final FileProvider _fileProvider;
  late final AppRouter _appRouter;

  String? _lastAuthUserId;

  @override
  void initState() {
    super.initState();
    if (widget.useMock) {
      final seedData = widget.seedData ?? MockSeedData();
      _tokenStorage = InMemoryTokenStorage();
      _authRepository = MockAuthRepository(
        seedData,
        _tokenStorage,
        delay: widget.mockDelay,
      );
      _groupRepository = MockGroupRepository(
        seedData,
        delay: widget.mockDelay,
      );
      _taskRepository = MockTaskRepository(
        seedData,
        delay: widget.mockDelay,
      );
      _fileRepository = MockFileRepository(
        seedData,
        delay: widget.mockDelay,
      );
    } else {
      _tokenStorage = PersistentTokenStorage();
      final apiClient = DioApiClient(
        _tokenStorage,
        baseUrl: widget.apiBaseUrl,
      );
      _authRepository = LaravelAuthRepository(apiClient, _tokenStorage);
      _groupRepository = LaravelGroupRepository(apiClient);
      _taskRepository = LaravelTaskRepository(apiClient);
      _fileRepository = LaravelFileRepository(apiClient);
    }

    _authProvider = AuthProvider(_authRepository);
    _groupProvider = GroupProvider(_groupRepository);
    _taskProvider = TaskProvider(_taskRepository);
    _fileProvider = FileProvider(_fileRepository);

    _authProvider.addListener(_handleAuthChanged);
    _appRouter = AppRouter(_authProvider);
  }

  void _handleAuthChanged() {
    final currentId = _authProvider.currentUser?.id;
    if (currentId != _lastAuthUserId) {
      _lastAuthUserId = currentId;
      if (currentId == null) {
        _groupProvider.reset();
        _taskProvider.reset();
        _fileProvider.reset();
      }
    }
  }

  @override
  void dispose() {
    _authProvider.removeListener(_handleAuthChanged);
    _appRouter.router.dispose();
    _authProvider.dispose();
    _groupProvider.dispose();
    _taskProvider.dispose();
    _fileProvider.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        Provider<AuthRepository>.value(value: _authRepository),
        Provider<GroupRepository>.value(value: _groupRepository),
        Provider<TaskRepository>.value(value: _taskRepository),
        Provider<FileRepository>.value(value: _fileRepository),
        ChangeNotifierProvider<AuthProvider>.value(value: _authProvider),
        ChangeNotifierProvider<GroupProvider>.value(value: _groupProvider),
        ChangeNotifierProvider<TaskProvider>.value(value: _taskProvider),
        ChangeNotifierProvider<FileProvider>.value(value: _fileProvider),
      ],
      child: MaterialApp.router(
        title: 'KelompokIn',
        debugShowCheckedModeBanner: false,
        theme: AppTheme.lightTheme,
        routerConfig: _appRouter.router,
      ),
    );
  }
}
