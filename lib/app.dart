import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/network/token_storage.dart';
import 'core/theme/app_theme.dart';
import 'providers/auth_provider.dart';
import 'providers/file_provider.dart';
import 'providers/group_provider.dart';
import 'providers/task_provider.dart';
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
/// Menggunakan MultiProvider untuk Dependency Injection Repository Pattern:
/// saat integrasi Laravel API siap, cukup ganti implementasi `Mock*Repository`
/// di sini menjadi `Laravel*Repository`.
class KelompokInApp extends StatefulWidget {
  final MockSeedData? seedData;
  final Duration mockDelay;

  const KelompokInApp({
    super.key,
    this.seedData,
    this.mockDelay = const Duration(milliseconds: 450),
  });

  @override
  State<KelompokInApp> createState() => _KelompokInAppState();
}

class _KelompokInAppState extends State<KelompokInApp> {
  late final MockSeedData _seedData;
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
    _seedData = widget.seedData ?? MockSeedData();
    _tokenStorage = InMemoryTokenStorage();

    _authRepository = MockAuthRepository(
      _seedData,
      _tokenStorage,
      delay: widget.mockDelay,
    );
    _groupRepository = MockGroupRepository(
      _seedData,
      delay: widget.mockDelay,
    );
    _taskRepository = MockTaskRepository(
      _seedData,
      delay: widget.mockDelay,
    );
    _fileRepository = MockFileRepository(
      _seedData,
      delay: widget.mockDelay,
    );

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
