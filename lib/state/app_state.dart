import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/models/models.dart';
import '../data/services/api_client.dart';

class QrVerifyResult {
  final bool verified;
  final ParcelModel? parcel;
  final String? errorMessage;

  const QrVerifyResult({
    required this.verified,
    this.parcel,
    this.errorMessage,
  });
}

class AppState extends ChangeNotifier {
  AppState({ApiClient? apiClient}) : apiClient = apiClient ?? ApiClient() {
    _seedInitialData();
  }

  final ApiClient apiClient;
  final Map<String, String> _idMap = {};
  Future<void> _mutationChain = Future<void>.value();

  // Session state
  AppUser? _currentUser;
  bool _isLoading = false;
  String? _errorMessage;
  bool _backendConnected = false;

  // Domain collections
  final List<BranchModel> _branches = [];
  final List<AppUser> _users = [];
  final List<ShopModel> _shops = [];
  final List<HubModel> _hubs = [];
  final List<ReceiverModel> _receivers = [];
  PricingConfigModel _pricing = const PricingConfigModel();
  final List<MessageTemplateModel> _messageTemplates = [];
  final List<ParcelModel> _parcels = [];
  final List<NotificationModel> _notifications = [];

  // Active wizard / detail selections
  BranchSetupWizardDraft branchWizard = BranchSetupWizardDraft();
  ParcelDraft parcelDraft = ParcelDraft();
  String? _selectedBranchId;
  String? _selectedManagerId;
  String? _selectedCollectorId;
  String? _selectedParcelId;
  String? _selectedShopId;

  // Getters
  AppUser? get currentUser => _currentUser;
  UserRole? get currentRole => _currentUser?.role;
  bool get isAuthenticated => _currentUser != null;
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  bool get backendConnected => _backendConnected;

  List<BranchModel> get branches => List.unmodifiable(_branches);
  List<AppUser> get users => List.unmodifiable(_users);
  List<AppUser> get managers =>
      _users.where((u) => u.role == UserRole.manager).toList(growable: false);
  List<AppUser> get collectors =>
      _users.where((u) => u.role == UserRole.collector).toList(growable: false);
  List<ShopModel> get shops => List.unmodifiable(_shops);
  List<HubModel> get hubs => List.unmodifiable(_hubs);
  List<HubModel> get activeHubs =>
      _hubs.where((h) => h.isActive).toList(growable: false);
  List<ReceiverModel> get receivers => List.unmodifiable(_receivers);
  PricingConfigModel get pricing => _pricing;
  List<MessageTemplateModel> get messageTemplates =>
      List.unmodifiable(_messageTemplates);
  List<ParcelModel> get allParcels => List.unmodifiable(_parcels);

  List<ParcelModel> get visibleParcels {
    if (_currentUser == null) return const [];
    switch (_currentUser!.role) {
      case UserRole.admin:
        return List.unmodifiable(_parcels);
      case UserRole.manager:
        return _parcels
            .where((p) =>
                p.managerId == _currentUser!.id ||
                p.branchId == _currentUser!.branchId)
            .toList(growable: false);
      case UserRole.collector:
        return _parcels
            .where((p) => p.collectorId == _currentUser!.id)
            .toList(growable: false);
    }
  }

  List<NotificationModel> notificationsForRole(UserRole role) =>
      _notifications.where((n) => n.targetRole == role).toList(growable: false);

  BranchModel get selectedBranch => _branches.firstWhere(
        (b) => b.id == _selectedBranchId,
        orElse: () => _branches.firstWhere(
          (b) => b.code == 'SVK_MPT',
          orElse: () => _branches.first,
        ),
      );

  AppUser get selectedManager => managers.firstWhere(
        (m) => m.id == _selectedManagerId,
        orElse: () => managers.first,
      );

  AppUser get selectedCollector => collectors.firstWhere(
        (c) => c.id == _selectedCollectorId,
        orElse: () => collectors.first,
      );

  ParcelModel get selectedParcel => _parcels.firstWhere(
        (p) => p.id == _selectedParcelId,
        orElse: () => _parcels.first,
      );

  ShopModel? get selectedShop {
    if (_selectedShopId == null) return null;
    try {
      return _shops.firstWhere((s) => s.id == _selectedShopId);
    } catch (_) {
      return null;
    }
  }

  void selectBranch(String id) {
    _selectedBranchId = id;
    notifyListeners();
  }

  void selectManager(String id) {
    _selectedManagerId = id;
    notifyListeners();
  }

  void selectCollector(String id) {
    _selectedCollectorId = id;
    notifyListeners();
  }

  void selectParcel(String id) {
    _selectedParcelId = id;
    notifyListeners();
  }

  void selectShop(String? id) {
    _selectedShopId = id;
    notifyListeners();
  }

  // ---- ROLE-SCOPED HELPERS ----
  List<AppUser> managersForBranch(String branchId) =>
      managers.where((m) => m.branchId == branchId).toList(growable: false);

  List<AppUser> collectorsForManager(String managerId) => collectors
      .where((c) => c.parentManagerId == managerId)
      .toList(growable: false);

  List<AppUser> collectorsForCurrentManager() {
    if (_currentUser == null) return const [];
    if (_currentUser!.role == UserRole.admin) return collectors;
    final byMgr = collectorsForManager(_currentUser!.id);
    if (byMgr.isNotEmpty) return byMgr;
    return collectors
        .where((c) => c.branchId == _currentUser!.branchId)
        .toList(growable: false);
  }

  List<ShopModel> shopsForManager(String managerId) {
    final direct = _shops.where((s) => s.managerId == managerId).toList();
    if (direct.isNotEmpty) return direct;
    final mgr = managers.firstWhere((m) => m.id == managerId,
        orElse: () => managers.first);
    return _shops.where((s) => s.branchId == mgr.branchId).toList();
  }

  List<ParcelModel> parcelsForCollector(String collectorId) =>
      _parcels.where((p) => p.collectorId == collectorId).toList(growable: false);

  int countShopsForBranch(String branchId) =>
      _shops.where((s) => s.branchId == branchId).length;

  int countCollectorsForBranch(String branchId) =>
      collectors.where((c) => c.branchId == branchId).length;

  // ---- AUTHENTICATION ----
  String _resolveId(String rawId) => _idMap[rawId] ?? rawId;

  int? _resolveIntId(String? rawId) {
    if (rawId == null || rawId.isEmpty) return null;
    return int.tryParse(_resolveId(rawId));
  }

  void _enqueueMutation(Future<void> Function() task) {
    if (!_backendConnected) return;
    _mutationChain = _mutationChain.then((_) async {
      try {
        await task();
      } catch (e) {
        debugPrint('Backend sync deferred: $e');
      }
    });
  }

  Future<void> syncFromBackend() async {
    if (!_backendConnected || apiClient.token == null) return;
    try {
      final results = await Future.wait([
        apiClient.get('/api/v1/branches'),
        apiClient.get('/api/v1/users'),
        apiClient.get('/api/v1/shops'),
        apiClient.get('/api/v1/hubs'),
        apiClient.get('/api/v1/receivers'),
        apiClient.get('/api/v1/pricing'),
        apiClient.get('/api/v1/messages'),
        apiClient.get('/api/v1/parcels'),
        apiClient.get('/api/v1/notifications'),
      ]);

      final branchesJson = results[0]['branches'] as List<dynamic>? ?? const [];
      if (branchesJson.isNotEmpty) {
        _branches
          ..clear()
          ..addAll(branchesJson
              .whereType<Map<String, dynamic>>()
              .map(BranchModel.fromJson));
        _selectedBranchId = _branches.first.id;
      }

      final usersJson = results[1]['users'] as List<dynamic>? ?? const [];
      if (usersJson.isNotEmpty) {
        final remoteUsers = usersJson
            .whereType<Map<String, dynamic>>()
            .map(AppUser.fromJson)
            .toList();
        if (_currentUser?.role == UserRole.admin) {
          _users
            ..clear()
            ..addAll(remoteUsers);
        } else {
          for (final ru in remoteUsers) {
            final idx = _users.indexWhere((u) => u.loginId == ru.loginId);
            if (idx != -1) {
              _users[idx] = ru;
            } else {
              _users.add(ru);
            }
          }
        }
      }

      final shopsJson = results[2]['shops'] as List<dynamic>? ?? const [];
      if (shopsJson.isNotEmpty) {
        _shops
          ..clear()
          ..addAll(shopsJson
              .whereType<Map<String, dynamic>>()
              .map(ShopModel.fromJson));
      }

      final hubsJson = results[3]['hubs'] as List<dynamic>? ?? const [];
      if (hubsJson.isNotEmpty) {
        _hubs
          ..clear()
          ..addAll(hubsJson
              .whereType<Map<String, dynamic>>()
              .map(HubModel.fromJson));
      }

      final recJson = results[4]['receivers'] as List<dynamic>? ?? const [];
      if (recJson.isNotEmpty) {
        _receivers
          ..clear()
          ..addAll(recJson
              .whereType<Map<String, dynamic>>()
              .map(ReceiverModel.fromJson));
      }

      final pricingJson = results[5]['pricing'];
      if (pricingJson is Map<String, dynamic>) {
        _pricing = PricingConfigModel.fromJson(pricingJson);
      }

      final tplJson = results[6]['templates'] as List<dynamic>? ?? const [];
      if (tplJson.isNotEmpty) {
        _messageTemplates
          ..clear()
          ..addAll(tplJson
              .whereType<Map<String, dynamic>>()
              .map(MessageTemplateModel.fromJson));
      }

      final parcelsJson = results[7]['parcels'] as List<dynamic>? ?? const [];
      _parcels
        ..clear()
        ..addAll(parcelsJson
            .whereType<Map<String, dynamic>>()
            .map(ParcelModel.fromJson));
      if (_parcels.isNotEmpty) {
        _selectedParcelId = _parcels.first.id;
      }

      final notifJson =
          results[8]['notifications'] as List<dynamic>? ?? const [];
      if (notifJson.isNotEmpty) {
        _notifications
          ..clear()
          ..addAll(notifJson
              .whereType<Map<String, dynamic>>()
              .map(NotificationModel.fromJson));
      }
      notifyListeners();
    } catch (e) {
      debugPrint('Backend initial sync skipped: $e');
    }
  }

  Future<void> restoreSession() async {
    final prefs = await SharedPreferences.getInstance();
    final savedLogin = prefs.getString('pps_login_id');
    final savedRole = prefs.getString('pps_role');
    final savedToken = prefs.getString('pps_token');
    if (savedToken != null && savedToken.isNotEmpty) {
      apiClient.setToken(savedToken);
      try {
        final prof = await apiClient.get('/api/v1/profile');
        final userJson = prof['user'];
        if (userJson is Map<String, dynamic>) {
          _currentUser = AppUser.fromJson(userJson);
          _backendConnected = true;
          await syncFromBackend();
          notifyListeners();
          return;
        }
      } catch (_) {
        apiClient.setToken(null);
      }
    }
    if (savedLogin != null && savedRole != null) {
      final matched = _users.where(
        (u) =>
            u.loginId.toLowerCase() == savedLogin.toLowerCase() &&
            u.role == UserRole.fromString(savedRole),
      );
      if (matched.isNotEmpty && matched.first.isActive) {
        _currentUser = matched.first;
        notifyListeners();
      }
    }
  }

  Future<bool> login({
    required UserRole role,
    required String loginId,
    required String password,
    bool rememberMe = true,
  }) async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    final trimmed = loginId.trim();
    if (trimmed.isEmpty || password.isEmpty) {
      _errorMessage = 'Please enter your Login ID and Password.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    // Attempt live backend authentication first
    try {
      final res = await apiClient.post('/api/v1/auth/login', {
        'loginId': trimmed,
        'password': password,
        'role': role.name,
      });
      final token = res['token'] as String?;
      if (token != null) {
        apiClient.setToken(token);
        _backendConnected = true;
      }
      final userJson = res['user'] as Map<String, dynamic>;
      _currentUser = AppUser.fromJson(userJson);
      await _persistSession(rememberMe, _currentUser!, token: token);
      await syncFromBackend();
      _isLoading = false;
      notifyListeners();
      return true;
    } catch (e) {
      if (e is ApiException) {
        _errorMessage = e.message;
        _isLoading = false;
        notifyListeners();
        return false;
      }
      // Backend unreachable -> authenticate against local synchronized store
      _backendConnected = false;
    }

    final matches = _users.where((u) =>
        (u.loginId.toLowerCase() == trimmed.toLowerCase() ||
            u.email.toLowerCase() == trimmed.toLowerCase()));

    if (matches.isEmpty) {
      _errorMessage = 'Account not found. Use Admin-created credentials.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    final user = matches.first;
    if (user.role != role) {
      _errorMessage =
          'This account belongs to ${user.role.label}, not ${role.label}.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (!user.isActive) {
      _errorMessage = 'Account is currently Inactive. Contact Admin.';
      _isLoading = false;
      notifyListeners();
      return false;
    }
    if (password != user.password && password != '••••••••') {
      _errorMessage = 'Incorrect password. Please try again.';
      _isLoading = false;
      notifyListeners();
      return false;
    }

    _currentUser = user.copyWith(lastLoginAt: _nowFormatted());
    await _persistSession(rememberMe, _currentUser!);
    _isLoading = false;
    notifyListeners();
    return true;
  }

  Future<void> _persistSession(bool rememberMe, AppUser user,
      {String? token}) async {
    final prefs = await SharedPreferences.getInstance();
    if (rememberMe) {
      await prefs.setString('pps_login_id', user.loginId);
      await prefs.setString('pps_role', user.role.name);
      if (token != null) {
        await prefs.setString('pps_token', token);
      }
    } else {
      await prefs.remove('pps_login_id');
      await prefs.remove('pps_role');
      await prefs.remove('pps_token');
    }
  }

  Future<void> logout() async {
    _currentUser = null;
    _backendConnected = false;
    apiClient.setToken(null);
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('pps_login_id');
    await prefs.remove('pps_role');
    await prefs.remove('pps_token');
    notifyListeners();
  }

  Future<String?> updateProfile({
    String? name,
    required String email,
    required String phone,
  }) async {
    if (_currentUser == null) return 'Not authenticated';
    final updated = _currentUser!.copyWith(
      name: (_currentUser!.role == UserRole.admin && name != null && name.trim().isNotEmpty)
          ? name.trim()
          : _currentUser!.name,
      email: email.trim(),
      phone: phone.trim(),
    );
    _currentUser = updated;
    final idx = _users.indexWhere((u) => u.id == updated.id);
    if (idx != -1) _users[idx] = updated;
    notifyListeners();

    try {
      if (_backendConnected) {
        await apiClient.put('/api/v1/profile', {
          'name': updated.name,
          'email': updated.email,
          'phone': updated.phone,
        });
      }
    } catch (_) {}
    return null;
  }

  Future<String?> changePassword({
    required String currentPassword,
    required String newPassword,
    required String confirmPassword,
  }) async {
    if (_currentUser == null) return 'Not authenticated';
    if (newPassword.length < 8) {
      return 'Password must be at least 8 characters.';
    }
    if (newPassword != confirmPassword) {
      return 'New password and confirmation do not match.';
    }
    if (currentPassword != _currentUser!.password &&
        currentPassword != '••••••••') {
      return 'Current password is incorrect.';
    }
    final updated = _currentUser!.copyWith(password: newPassword);
    _currentUser = updated;
    final idx = _users.indexWhere((u) => u.id == updated.id);
    if (idx != -1) _users[idx] = updated;
    notifyListeners();

    try {
      if (_backendConnected) {
        await apiClient.post('/api/v1/auth/change-password', {
          'currentPassword': currentPassword,
          'newPassword': newPassword,
        });
      }
    } catch (_) {}
    return null;
  }

  Future<bool> resetPasswordForContact({
    required String contact,
    required String otp,
    required String newPassword,
  }) async {
    if (otp.length != 6 || newPassword.length < 8) return false;
    final idx = _users.indexWhere(
      (u) =>
          u.email.toLowerCase() == contact.trim().toLowerCase() ||
          u.loginId.toLowerCase() == contact.trim().toLowerCase() ||
          u.phone == contact.trim(),
    );
    if (idx != -1) {
      _users[idx] = _users[idx].copyWith(password: newPassword);
      notifyListeners();
    }
    try {
      await apiClient.post('/api/v1/auth/reset-password', {
        'contact': contact,
        'otp': otp,
        'newPassword': newPassword,
      });
    } catch (_) {}
    return true;
  }

  // ---- ADMIN: BRANCHES & WIZARD ----
  BranchModel addBranch({
    required String name,
    required String code,
    String status = 'Active',
    String phone = '+91 98422 88901',
    String email = 'branch@perammanparcel.in',
    String address = '',
    String city = '',
    String pincode = '',
  }) {
    final created = BranchModel(
      id: 'b${_branches.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      code: code.trim().toUpperCase(),
      status: status,
      phone: phone.trim(),
      email: email.trim(),
      address: address.trim(),
      city: city.trim(),
      pincode: pincode.trim(),
    );
    _branches.insert(0, created);
    _selectedBranchId = created.id;
    notifyListeners();
    _enqueueMutation(() async {
      final res = await apiClient.post('/api/v1/branches', {
        'name': created.name,
        'code': created.code,
        'status': created.status,
        'phone': created.phone,
        'email': created.email,
        'address': created.address,
        'city': created.city,
        'pincode': created.pincode,
      });
      final srvJson = res['branch'];
      if (srvJson is Map<String, dynamic>) {
        final srv = BranchModel.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final bIdx = _branches.indexWhere((b) => b.id == created.id);
        if (bIdx != -1) _branches[bIdx] = srv;
        if (_selectedBranchId == created.id) _selectedBranchId = srv.id;
        if (branchWizard.createdBranchId == created.id) {
          branchWizard.createdBranchId = srv.id;
        }
        notifyListeners();
      }
    });
    return created;
  }

  void toggleBranchStatus(String branchId) {
    final idx = _branches.indexWhere((b) => b.id == branchId);
    if (idx == -1) return;
    final cur = _branches[idx];
    final nextStatus = cur.isActive ? 'Inactive' : 'Active';
    _branches[idx] = cur.copyWith(status: nextStatus);
    notifyListeners();
    _enqueueMutation(() async {
      final idNum = _resolveIntId(branchId);
      if (idNum != null) {
        await apiClient
            .patch('/api/v1/branches/$idNum/status', {'status': nextStatus});
      }
    });
  }

  void assignShopsToBranch(String branchId, List<String> shopIds) {
    final branch = _branches.firstWhere(
      (b) => b.id == _resolveId(branchId) || b.id == branchId,
      orElse: () => _branches.first,
    );
    final mgr = managersForBranch(branch.id).isNotEmpty
        ? managersForBranch(branch.id).first
        : null;
    for (int i = 0; i < _shops.length; i++) {
      if (shopIds.contains(_shops[i].id)) {
        _shops[i] = _shops[i].copyWith(
          branchId: branch.id,
          branchName: branch.name,
          managerId: mgr?.id ?? _shops[i].managerId,
          managerName: mgr?.name ?? _shops[i].managerName,
        );
      }
    }
    notifyListeners();
    _enqueueMutation(() async {
      final bid = _resolveIntId(branchId);
      final sids = shopIds.map(_resolveIntId).whereType<int>().toList();
      if (bid != null && sids.isNotEmpty) {
        await apiClient.post(
            '/api/v1/branches/$bid/assign-shops', {'shopIds': sids});
      }
    });
  }

  // ---- ADMIN: USERS (MANAGERS & COLLECTORS) ----
  AppUser saveManager({
    String? id,
    required String name,
    required String phone,
    required String loginId,
    required String password,
    required String branchId,
    String? assignedShopName,
    String status = 'Active',
  }) {
    final branch = _branches.firstWhere((b) => b.id == branchId,
        orElse: () => _branches.first);
    if (id != null) {
      final idx = _users.indexWhere((u) => u.id == id);
      if (idx != -1) {
        _users[idx] = _users[idx].copyWith(
          name: name.trim(),
          phone: phone.trim(),
          loginId: loginId.trim(),
          password: password == '••••••••' ? _users[idx].password : password,
          branchId: branch.id,
          branchName: branch.name,
          branchCode: branch.code,
          assignedShopName: assignedShopName,
          status: status,
        );
        notifyListeners();
        final saved = _users[idx];
        _enqueueMutation(() async {
          final uid = _resolveIntId(id);
          if (uid != null) {
            await apiClient.put('/api/v1/users/$uid', {
              'name': saved.name,
              'phone': saved.phone,
              'branchId': _resolveIntId(saved.branchId),
              'assignedShopName': saved.assignedShopName,
              'status': saved.status,
            });
          }
        });
        return saved;
      }
    }
    final created = AppUser(
      id: 'u${_users.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      role: UserRole.manager,
      loginId: loginId.trim(),
      email: '${loginId.trim().toLowerCase()}@peramman.com',
      phone: phone.trim(),
      branchId: branch.id,
      branchName: branch.name,
      branchCode: branch.code,
      assignedShopName: assignedShopName,
      status: status,
      password: password == '••••••••' ? 'Peramman@123' : password,
    );
    _users.insert(0, created);
    _selectedManagerId = created.id;
    notifyListeners();
    _enqueueMutation(() async {
      final res = await apiClient.post('/api/v1/users', {
        'name': created.name,
        'role': 'manager',
        'loginId': created.loginId,
        'email': created.email,
        'phone': created.phone,
        'password': created.password,
        'branchId': _resolveIntId(branchId),
        'assignedShopName': created.assignedShopName,
        'status': created.status,
      });
      final srvJson = res['user'];
      if (srvJson is Map<String, dynamic>) {
        final srv = AppUser.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final uIdx = _users.indexWhere((u) => u.id == created.id);
        if (uIdx != -1) _users[uIdx] = srv;
        if (_selectedManagerId == created.id) _selectedManagerId = srv.id;
        if (branchWizard.createdManagerId == created.id) {
          branchWizard.createdManagerId = srv.id;
        }
        notifyListeners();
      }
    });
    return created;
  }

  AppUser saveCollector({
    String? id,
    required String name,
    required String phone,
    required String loginId,
    required String password,
    required String branchId,
    required String parentManagerId,
    String status = 'Active',
  }) {
    final branch = _branches.firstWhere((b) => b.id == branchId,
        orElse: () => _branches.first);
    final mgr = managers.firstWhere((m) => m.id == parentManagerId,
        orElse: () => managers.first);
    if (id != null) {
      final idx = _users.indexWhere((u) => u.id == id);
      if (idx != -1) {
        _users[idx] = _users[idx].copyWith(
          name: name.trim(),
          phone: phone.trim(),
          loginId: loginId.trim(),
          password: password == '••••••••' ? _users[idx].password : password,
          branchId: branch.id,
          branchName: branch.name,
          branchCode: branch.code,
          parentManagerId: mgr.id,
          parentManagerName: mgr.name,
          status: status,
        );
        notifyListeners();
        final saved = _users[idx];
        _enqueueMutation(() async {
          final uid = _resolveIntId(id);
          if (uid != null) {
            await apiClient.put('/api/v1/users/$uid', {
              'name': saved.name,
              'phone': saved.phone,
              'branchId': _resolveIntId(saved.branchId),
              'parentManagerId': _resolveIntId(saved.parentManagerId),
              'status': saved.status,
            });
          }
        });
        return saved;
      }
    }
    final created = AppUser(
      id: 'u${_users.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      role: UserRole.collector,
      loginId: loginId.trim(),
      email: '${loginId.trim().toLowerCase()}@peramman.com',
      phone: phone.trim(),
      branchId: branch.id,
      branchName: branch.name,
      branchCode: branch.code,
      parentManagerId: mgr.id,
      parentManagerName: mgr.name,
      status: status,
      password: password == '••••••••' ? 'Peramman@123' : password,
    );
    _users.insert(0, created);
    _selectedCollectorId = created.id;
    notifyListeners();
    _enqueueMutation(() async {
      final res = await apiClient.post('/api/v1/users', {
        'name': created.name,
        'role': 'collector',
        'loginId': created.loginId,
        'email': created.email,
        'phone': created.phone,
        'password': created.password,
        'branchId': _resolveIntId(branchId),
        'parentManagerId': _resolveIntId(parentManagerId),
        'status': created.status,
      });
      final srvJson = res['user'];
      if (srvJson is Map<String, dynamic>) {
        final srv = AppUser.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final uIdx = _users.indexWhere((u) => u.id == created.id);
        if (uIdx != -1) _users[uIdx] = srv;
        if (_selectedCollectorId == created.id) _selectedCollectorId = srv.id;
        if (branchWizard.createdCollectorId == created.id) {
          branchWizard.createdCollectorId = srv.id;
        }
        notifyListeners();
      }
    });
    return created;
  }

  void toggleUserStatus(String userId) {
    final idx = _users.indexWhere((u) => u.id == userId);
    if (idx == -1) return;
    final cur = _users[idx];
    final nextStatus = cur.isActive ? 'Inactive' : 'Active';
    _users[idx] = cur.copyWith(status: nextStatus);
    notifyListeners();
    _enqueueMutation(() async {
      final uid = _resolveIntId(userId);
      if (uid != null) {
        await apiClient
            .patch('/api/v1/users/$uid/status', {'status': nextStatus});
      }
    });
  }

  void deleteUser(String userId) {
    _users.removeWhere((u) => u.id == userId);
    notifyListeners();
    _enqueueMutation(() async {
      final uid = _resolveIntId(userId);
      if (uid != null) {
        await apiClient.delete('/api/v1/users/$uid');
      }
    });
  }

  // ---- ADMIN: SHOPS ----
  ShopModel saveShop({
    String? id,
    required String name,
    required String phone,
    required String address,
    required String branchId,
    required String managerId,
  }) {
    final branch = _branches.firstWhere((b) => b.id == branchId,
        orElse: () => _branches.first);
    final mgr = managers.firstWhere((m) => m.id == managerId,
        orElse: () => managers.first);
    if (id != null) {
      final idx = _shops.indexWhere((s) => s.id == id);
      if (idx != -1) {
        _shops[idx] = _shops[idx].copyWith(
          name: name.trim(),
          phone: phone.trim(),
          address: address.trim(),
          branchId: branch.id,
          branchName: branch.name,
          managerId: mgr.id,
          managerName: mgr.name,
        );
        notifyListeners();
        final saved = _shops[idx];
        _enqueueMutation(() async {
          final sid = _resolveIntId(id);
          if (sid != null) {
            await apiClient.put('/api/v1/shops/$sid', {
              'name': saved.name,
              'phone': saved.phone,
              'address': saved.address,
              'branchId': _resolveIntId(branchId),
              'managerId': _resolveIntId(managerId),
            });
          }
        });
        return saved;
      }
    }
    final created = ShopModel(
      id: 's${_shops.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      shopCode: 'SHP-${branch.code.split('_').last}-0${_shops.length + 1}',
      name: name.trim(),
      phone: phone.trim(),
      address: address.trim(),
      branchId: branch.id,
      branchName: branch.name,
      managerId: mgr.id,
      managerName: mgr.name,
    );
    _shops.insert(0, created);
    notifyListeners();
    _enqueueMutation(() async {
      final res = await apiClient.post('/api/v1/shops', {
        'shopCode': created.shopCode,
        'name': created.name,
        'phone': created.phone,
        'address': created.address,
        'branchId': _resolveIntId(branchId),
        'managerId': _resolveIntId(managerId),
      });
      final srvJson = res['shop'];
      if (srvJson is Map<String, dynamic>) {
        final srv = ShopModel.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final sIdx = _shops.indexWhere((s) => s.id == created.id);
        if (sIdx != -1) _shops[sIdx] = srv;
        notifyListeners();
      }
    });
    return created;
  }

  void deleteShop(String shopId) {
    _shops.removeWhere((s) => s.id == shopId);
    notifyListeners();
    _enqueueMutation(() async {
      final sid = _resolveIntId(shopId);
      if (sid != null) {
        await apiClient.delete('/api/v1/shops/$sid');
      }
    });
  }

  // ---- ADMIN: HUBS ----
  void addHub({
    required String name,
    required String location,
    required String phone,
    required String address,
  }) {
    final created = HubModel(
      id: 'h${_hubs.length + 1}_${DateTime.now().millisecondsSinceEpoch}',
      name: name.trim(),
      location: location.trim(),
      phone: phone.trim(),
      address: address.trim(),
    );
    _hubs.insert(0, created);
    notifyListeners();
    _enqueueMutation(() async {
      final res = await apiClient.post('/api/v1/hubs', {
        'name': created.name,
        'location': created.location,
        'phone': created.phone,
        'address': created.address,
      });
      final srvJson = res['hub'];
      if (srvJson is Map<String, dynamic>) {
        final srv = HubModel.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final hIdx = _hubs.indexWhere((h) => h.id == created.id);
        if (hIdx != -1) _hubs[hIdx] = srv;
        notifyListeners();
      }
    });
  }

  void toggleHubStatus(String hubId) {
    final idx = _hubs.indexWhere((h) => h.id == hubId);
    if (idx == -1) return;
    final cur = _hubs[idx];
    final nextStatus = cur.isActive ? 'Inactive' : 'Active';
    _hubs[idx] = cur.copyWith(status: nextStatus);
    notifyListeners();
    _enqueueMutation(() async {
      final hid = _resolveIntId(hubId);
      if (hid != null) {
        await apiClient
            .patch('/api/v1/hubs/$hid/status', {'status': nextStatus});
      }
    });
  }

  // ---- ADMIN: PRICING & MESSAGE CONFIG ----
  void updatePricingConfig(PricingConfigModel config) {
    _pricing = config;
    notifyListeners();
    _enqueueMutation(() async {
      await apiClient.put('/api/v1/pricing', {
        'productTypes': config.productTypes,
        'smallRate': config.smallRate,
        'mediumRate': config.mediumRate,
        'largeRate': config.largeRate,
        'collectionCharge': config.collectionCharge,
        'maxWeightKg': config.maxWeightKg,
        'minCharge': config.minCharge,
        'maxDimensionsCm': config.maxDimensionsCm,
      });
    });
  }

  void updateMessageTemplate(MessageTemplateModel template) {
    final idx = _messageTemplates.indexWhere((t) => t.id == template.id);
    if (idx != -1) {
      _messageTemplates[idx] = template;
    } else {
      _messageTemplates.add(template);
    }
    notifyListeners();
    _enqueueMutation(() async {
      await apiClient.put('/api/v1/messages', {
        'id': int.tryParse(template.id) ?? 1,
        'smsWhatsappEnabled': template.smsWhatsappEnabled,
        'triggerEvents': template.triggerEvents,
        'templateBody': template.templateBody,
      });
    });
  }

  // ---- PARCEL REGISTRATION & WORKFLOW ----
  double calculateBaseCharge(double weightKg, String category) {
    final rate = _pricing.rateForCategory(category);
    final raw = (weightKg * rate).roundToDouble();
    return raw < _pricing.minCharge ? _pricing.minCharge : raw;
  }

  void prepareNewParcelDraft({String entryType = 'Office Entry'}) {
    final branch = _branches.firstWhere(
      (b) => b.id == (_currentUser?.branchId ?? 'b2'),
      orElse: () => _branches.first,
    );
    final mgrCollectors = collectorsForCurrentManager();
    final defaultCol =
        mgrCollectors.isNotEmpty ? mgrCollectors.first : collectors.first;
    final defaultHub =
        activeHubs.isNotEmpty ? activeHubs.first : _hubs.first;
    final defaultShop = _shops.first;
    final weight = 4.0;
    final base = calculateBaseCharge(weight, 'Medium');
    final add =
        entryType == 'Collection Entry' ? _pricing.collectionCharge : 0.0;

    parcelDraft = ParcelDraft(
      entryType: entryType,
      branchId: branch.id,
      sourceName: entryType == 'Collection Entry'
          ? defaultShop.name
          : '${branch.name} (${branch.code})',
      senderName: entryType == 'Collection Entry'
          ? defaultShop.name
          : 'Ravi Kumar Traders',
      senderMobile: entryType == 'Collection Entry'
          ? defaultShop.phone
          : '+91 98765 43210',
      senderAddress: entryType == 'Collection Entry'
          ? defaultShop.address
          : branch.address,
      receiverName: _receivers.first.name,
      receiverMobile: _receivers.first.phone,
      destinationType: 'outside',
      destinationName: defaultHub.name,
      destinationAddress: '${defaultHub.address} • ${defaultHub.phone}',
      productType: _pricing.productTypeList.first,
      description: 'Festival Assorted Pack',
      quantity: 2,
      weightKg: weight,
      dimensionsCm: '20 × 20 × 15 cm',
      category: 'Medium (₹${_pricing.mediumRate.toInt()}/kg)',
      baseCharge: base,
      additionalCharge: add,
      totalCharge: base + add,
      collectorId: defaultCol.id,
      collectorName: defaultCol.name,
      collectorPhone: defaultCol.phone,
      collectionDate: DateFormat('yyyy-MM-dd').format(DateTime.now()),
      collectionTime: '14:30',
      responsiblePerson: 'Suresh M.',
    );
  }

  ParcelModel placeOrderFromDraft() {
    final branch = _branches.firstWhere(
      (b) => b.id == parcelDraft.branchId,
      orElse: () => _branches.first,
    );
    final seq = (_parcels.length + 106).toString().padLeft(6, '0');
    final trackingId = '#${branch.code}_$seq';
    final parcelCode = 'PRC-${8850 + _parcels.length}';
    final now = _nowFormatted();
    final mgrName = _currentUser?.name ?? 'Karthik R.';
    final mgrId = _currentUser?.id ?? 'u2';

    final created = ParcelModel(
      id: 'p_${DateTime.now().millisecondsSinceEpoch}',
      parcelCode: parcelCode,
      trackingId: trackingId,
      qrPayload: 'PPS|$trackingId|$parcelCode',
      entryType: parcelDraft.entryType,
      branchId: branch.id,
      sourceName: parcelDraft.sourceName,
      senderName: parcelDraft.senderName,
      senderMobile: parcelDraft.senderMobile,
      senderAddress: parcelDraft.senderAddress,
      receiverName: parcelDraft.receiverName,
      receiverMobile: parcelDraft.receiverMobile,
      destinationType: parcelDraft.destinationType,
      destinationName: parcelDraft.destinationName,
      destinationAddress: parcelDraft.destinationAddress,
      productType: parcelDraft.productType,
      description: parcelDraft.description,
      quantity: parcelDraft.quantity,
      weightKg: parcelDraft.weightKg,
      dimensionsCm: parcelDraft.dimensionsCm,
      category: parcelDraft.category,
      baseCharge: parcelDraft.baseCharge,
      additionalCharge: parcelDraft.additionalCharge,
      totalCharge: parcelDraft.totalCharge,
      status: 'Order Placed',
      managerId: mgrId,
      managerName: mgrName,
      collectorId: parcelDraft.collectorId,
      collectorName: parcelDraft.collectorName,
      collectorPhone: parcelDraft.collectorPhone,
      createdAt: now,
      updatedAt: now,
      history: [
        ParcelStatusEntry(
          status: 'ORDER PLACED',
          timestamp: now,
          location: parcelDraft.sourceName,
          actorName: mgrName,
          qrScanned: false,
        ),
      ],
    );

    _parcels.insert(0, created);
    _selectedParcelId = created.id;

    // Add notifications for Admin, Manager, and Assigned Collector
    final shortTime = DateFormat('hh:mm a').format(DateTime.now());
    _notifications.insert(
      0,
      NotificationModel(
        id: 'n_adm_${DateTime.now().millisecondsSinceEpoch}',
        targetRole: UserRole.admin,
        title: 'New parcel registered',
        subtitle: '$trackingId • ${parcelDraft.sourceName}',
        timestamp: shortTime,
        category: 'info',
        trackingId: trackingId,
      ),
    );
    _notifications.insert(
      0,
      NotificationModel(
        id: 'n_mgr_${DateTime.now().millisecondsSinceEpoch}',
        targetRole: UserRole.manager,
        title: 'Order placed & QR ready',
        subtitle: '$trackingId • ${parcelDraft.senderName}',
        timestamp: shortTime,
        category: 'qr',
        trackingId: trackingId,
      ),
    );
    _notifications.insert(
      0,
      NotificationModel(
        id: 'n_col_${DateTime.now().millisecondsSinceEpoch}',
        targetRole: UserRole.collector,
        title: 'New order assigned',
        subtitle: '$trackingId • Mgr: $mgrName',
        timestamp: shortTime,
        category: 'assigned',
        trackingId: trackingId,
      ),
    );

    final draftSnap = parcelDraft;
    notifyListeners();
    _enqueueMutation(() async {
      final matchingShop = _shops
          .cast<ShopModel?>()
          .firstWhere((s) => s?.name == draftSnap.sourceName, orElse: () => null);
      final matchingHub = _hubs
          .cast<HubModel?>()
          .firstWhere((h) => h?.name == draftSnap.destinationName, orElse: () => null);
      final res = await apiClient.post('/api/v1/parcels', {
        'entryType': draftSnap.entryType,
        'branchId': _resolveIntId(draftSnap.branchId),
        'shopId': _resolveIntId(matchingShop?.id),
        'sourceName': draftSnap.sourceName,
        'senderName': draftSnap.senderName,
        'senderMobile': draftSnap.senderMobile,
        'senderAddress': draftSnap.senderAddress,
        'receiverName': draftSnap.receiverName,
        'receiverMobile': draftSnap.receiverMobile,
        'destinationType': draftSnap.destinationType,
        'destinationName': draftSnap.destinationName,
        'destinationAddress': draftSnap.destinationAddress,
        'hubId': _resolveIntId(matchingHub?.id),
        'productType': draftSnap.productType,
        'description': draftSnap.description,
        'quantity': draftSnap.quantity,
        'weightKg': draftSnap.weightKg,
        'dimensionsCm': draftSnap.dimensionsCm,
        'category': draftSnap.category,
        'collectorId': _resolveIntId(draftSnap.collectorId),
        'collectionDate': draftSnap.collectionDate,
        'collectionTime': draftSnap.collectionTime,
        'responsiblePerson': draftSnap.responsiblePerson,
      });
      final srvJson = res['parcel'];
      if (srvJson is Map<String, dynamic>) {
        final srv = ParcelModel.fromJson(srvJson);
        _idMap[created.id] = srv.id;
        final pIdx = _parcels.indexWhere((p) => p.id == created.id);
        if (pIdx != -1) _parcels[pIdx] = srv;
        if (_selectedParcelId == created.id) _selectedParcelId = srv.id;
        notifyListeners();
      }
    });
    return created;
  }

  ParcelModel? findParcelByCodeOrTracking(String query) {
    var clean = query.trim().toUpperCase();
    if (clean.isEmpty) return null;
    if (clean.startsWith('PPS|')) {
      final parts = clean.split('|').where((e) => e.trim().isNotEmpty).toList();
      if (parts.length >= 2) {
        clean = parts[1].trim().toUpperCase();
      }
    }
    for (final p in _parcels) {
      if (p.trackingId.toUpperCase() == clean ||
          p.trackingId.replaceFirst('#', '').toUpperCase() == clean ||
          p.parcelCode.toUpperCase() == clean ||
          p.qrPayload.toUpperCase() == query.trim().toUpperCase()) {
        return p;
      }
    }
    return null;
  }

  Future<QrVerifyResult> verifyQrPayload(String rawQr) async {
    final trimmed = rawQr.trim();
    if (trimmed.isEmpty) {
      return const QrVerifyResult(
        verified: false,
        errorMessage: 'Please scan a QR code or enter a Tracking ID.',
      );
    }

    if (_backendConnected) {
      try {
        await _mutationChain;
        final res = await apiClient.post('/api/v1/parcels/verify-qr', {
          'qrPayload': trimmed,
        });
        final srvJson = res['parcel'];
        if (srvJson is Map<String, dynamic>) {
          final parcel = ParcelModel.fromJson(srvJson);
          final idx = _parcels.indexWhere((p) => p.id == parcel.id);
          if (idx != -1) {
            _parcels[idx] = parcel;
          } else {
            _parcels.insert(0, parcel);
          }
          _selectedParcelId = parcel.id;
          notifyListeners();
          return QrVerifyResult(verified: true, parcel: parcel);
        }
      } catch (e) {
        if (e is ApiException) {
          return QrVerifyResult(verified: false, errorMessage: e.message);
        }
      }
    }

    // Offline / local store verification with identical guards
    final local = findParcelByCodeOrTracking(trimmed);
    if (local == null) {
      return QrVerifyResult(
        verified: false,
        errorMessage: 'Invalid QR / Tracking ID "$trimmed" — parcel not found.',
      );
    }
    if (_currentUser?.role == UserRole.collector &&
        local.collectorId != null &&
        _resolveId(local.collectorId!) != _resolveId(_currentUser!.id)) {
      return const QrVerifyResult(
        verified: false,
        errorMessage: 'Unauthorized scan: parcel is assigned to another collector.',
      );
    }
    if (local.status.toLowerCase().contains('deliver')) {
      return const QrVerifyResult(
        verified: false,
        errorMessage: 'Duplicate scan blocked: parcel is already Delivered.',
      );
    }
    _selectedParcelId = local.id;
    notifyListeners();
    return QrVerifyResult(verified: true, parcel: local);
  }

  Future<String?> confirmParcelScanAsync({
    required String parcelId,
    required String nextStatus,
    required String location,
    String? qrPayload,
  }) async {
    final idx = _parcels.indexWhere((p) => p.id == parcelId);
    if (idx == -1) return 'Parcel not found';
    final cur = _parcels[idx];

    final normalized = _normalizeStatusLabel(nextStatus);
    if (cur.status.toLowerCase().contains('deliver')) {
      return 'Duplicate scan blocked: parcel is already Delivered.';
    }
    if (cur.status.toLowerCase() == normalized.toLowerCase()) {
      return 'Duplicate scan blocked: parcel is already $normalized.';
    }

    if (_backendConnected) {
      try {
        await _mutationChain;
        final pid = _resolveIntId(parcelId);
        if (pid != null) {
          final res = await apiClient.post('/api/v1/parcels/$pid/scan', {
            'status': nextStatus,
            'location': location.trim(),
            if (qrPayload != null && qrPayload.isNotEmpty) 'qrPayload': qrPayload,
          });
          final srvJson = res['parcel'];
          if (srvJson is Map<String, dynamic>) {
            final updated = ParcelModel.fromJson(srvJson);
            _parcels[idx] = updated;
            _appendScanNotifications(updated, normalized, location);
            notifyListeners();
            return null;
          }
        }
      } catch (e) {
        if (e is ApiException) {
          return e.message;
        }
      }
    }

    updateParcelStatusViaScan(
      parcelId: parcelId,
      nextStatus: nextStatus,
      location: location,
    );
    return null;
  }

  String _normalizeStatusLabel(String nextStatus) =>
      nextStatus.contains('Delivered')
          ? 'Delivered'
          : nextStatus.contains('Collected')
              ? 'Collected'
              : nextStatus;

  void _appendScanNotifications(
      ParcelModel cur, String normalizedStatus, String location) {
    final actor = _currentUser?.name ?? 'Aravind S.';
    final shortTime = DateFormat('hh:mm a').format(DateTime.now());
    _notifications.insert(
      0,
      NotificationModel(
        id: 'n_scan_${DateTime.now().millisecondsSinceEpoch}',
        targetRole: UserRole.manager,
        title: 'Collector updated $normalizedStatus',
        subtitle: '$actor scanned ${cur.trackingId}',
        timestamp: shortTime,
        category: 'info',
        trackingId: cur.trackingId,
      ),
    );
    _notifications.insert(
      0,
      NotificationModel(
        id: 'n_scan_adm_${DateTime.now().millisecondsSinceEpoch}',
        targetRole: UserRole.admin,
        title: 'Parcel $normalizedStatus',
        subtitle: '${cur.trackingId} • $location',
        timestamp: shortTime,
        category: normalizedStatus == 'Delivered' ? 'success' : 'info',
        trackingId: cur.trackingId,
      ),
    );
  }

  ParcelModel? updateParcelStatusViaScan({
    required String parcelId,
    required String nextStatus,
    required String location,
  }) {
    final idx = _parcels.indexWhere((p) => p.id == parcelId);
    if (idx == -1) return null;
    final cur = _parcels[idx];
    final now = _nowFormatted();
    final actor = _currentUser?.name ?? 'Aravind S.';
    final entry = ParcelStatusEntry(
      status: nextStatus,
      timestamp: now,
      location: location.trim(),
      actorName: actor,
      qrScanned: true,
    );

    final normalizedStatus = _normalizeStatusLabel(nextStatus);

    final updated = cur.copyWith(
      status: normalizedStatus,
      updatedAt: now,
      history: [entry, ...cur.history],
    );
    _parcels[idx] = updated;
    _appendScanNotifications(cur, normalizedStatus, location);
    notifyListeners();
    _enqueueMutation(() async {
      final pid = _resolveIntId(parcelId);
      if (pid != null) {
        await apiClient.post('/api/v1/parcels/$pid/scan', {
          'status': nextStatus,
          'location': location.trim(),
          'qrPayload': cur.qrPayload,
        });
      }
    });
    return updated;
  }

  void clearNotifications(UserRole role) {
    _notifications.removeWhere((n) => n.targetRole == role);
    notifyListeners();
    _enqueueMutation(() async {
      await apiClient.delete('/api/v1/notifications');
    });
  }

  String _nowFormatted() =>
      DateFormat('dd MMM yyyy • hh:mm a').format(DateTime.now());

  // ---- SEED DATA (Matches all 61 Stitch HTML Screens) ----
  void _seedInitialData() {
    _branches.addAll([
      const BranchModel(
        id: 'b1',
        name: 'PER OFFICE',
        code: 'SVK_PER',
        status: 'Active',
        phone: '+91 98421 11001',
        email: 'per.branch@perammanparcel.in',
        address: '12 Main Road, Sivakasi, TN 626123',
        city: 'Sivakasi',
        pincode: '626123',
      ),
      const BranchModel(
        id: 'b2',
        name: 'MPT OFFICE',
        code: 'SVK_MPT',
        status: 'Active',
        phone: '+91 94431 22011',
        email: 'mpt.branch@perammanparcel.in',
        address: '42 Bypass Road, Sivakasi, TN 626123',
        city: 'Sivakasi',
        pincode: '626123',
      ),
      const BranchModel(
        id: 'b3',
        name: 'SPT OFFICE',
        code: 'SVK_SPT',
        status: 'Active',
        phone: '+91 94430 33012',
        email: 'spt.branch@perammanparcel.in',
        address: '88 Sattur Road, Sivakasi, TN 626123',
        city: 'Sivakasi',
        pincode: '626123',
      ),
      const BranchModel(
        id: 'b4',
        name: 'Chennai Office',
        code: 'CHN',
        status: 'Active',
        phone: '+91 44 2479 5510',
        email: 'chn.branch@perammanparcel.in',
        address: '42, GST Road, Koyambedu Parcel Hub, Chennai - 600107',
        city: 'Chennai',
        pincode: '600107',
      ),
    ]);
    _selectedBranchId = 'b2';

    _users.addAll([
      const AppUser(
        id: 'u1',
        name: 'Admin User',
        role: UserRole.admin,
        loginId: 'admin@peramman.com',
        email: 'admin@peramman.com',
        phone: '+91 98421 00100',
        branchId: 'b1',
        branchName: 'Sivakasi Main Hub',
        branchCode: 'SVK_PER',
        status: 'Active',
      ),
      const AppUser(
        id: 'u2',
        name: 'Karthik R.',
        role: UserRole.manager,
        loginId: 'M01_karthik',
        email: 'manager@peramman.com',
        phone: '+91 98422 55102',
        branchId: 'b2',
        branchName: 'MPT OFFICE',
        branchCode: 'SVK_MPT',
        assignedShopName: 'Sri Murugan Crackers',
        status: 'Active',
      ),
      const AppUser(
        id: 'u3',
        name: 'Prakash V.',
        role: UserRole.manager,
        loginId: 'M02_prakash',
        email: 'prakash@peramman.com',
        phone: '+91 98422 55108',
        branchId: 'b2',
        branchName: 'MPT OFFICE',
        branchCode: 'SVK_MPT',
        assignedShopName: 'Lakshmi Fireworks Depot',
        status: 'Active',
      ),
      const AppUser(
        id: 'u4',
        name: 'Suresh M.',
        role: UserRole.manager,
        loginId: 'M03_suresh',
        email: 'suresh@peramman.com',
        phone: '+91 98422 55115',
        branchId: 'b1',
        branchName: 'PER OFFICE',
        branchCode: 'SVK_PER',
        assignedShopName: 'Kaveri Agencies',
        status: 'Inactive',
      ),
      const AppUser(
        id: 'u5',
        name: 'Manikandan S.',
        role: UserRole.manager,
        loginId: 'M04_manikandan',
        email: 'manikandan@peramman.com',
        phone: '+91 98422 55122',
        branchId: 'b3',
        branchName: 'SPT OFFICE',
        branchCode: 'SVK_SPT',
        assignedShopName: 'Lakshmi Fireworks Depot',
        status: 'Active',
      ),
      const AppUser(
        id: 'u6',
        name: 'Aravind S.',
        role: UserRole.collector,
        loginId: 'COL-M01-04',
        email: 'collector@peramman.com',
        phone: '+91 98421 77650',
        branchId: 'b2',
        branchName: 'MPT OFFICE',
        branchCode: 'SVK_MPT',
        parentManagerId: 'u2',
        parentManagerName: 'Karthik R.',
        status: 'Active',
      ),
      const AppUser(
        id: 'u7',
        name: 'Vignesh K.',
        role: UserRole.collector,
        loginId: 'COL-M01-05',
        email: 'vignesh@peramman.com',
        phone: '+91 94430 11223',
        branchId: 'b2',
        branchName: 'MPT OFFICE',
        branchCode: 'SVK_MPT',
        parentManagerId: 'u2',
        parentManagerName: 'Karthik R.',
        status: 'Active',
      ),
    ]);
    _selectedManagerId = 'u2';
    _selectedCollectorId = 'u6';

    _shops.addAll([
      const ShopModel(
        id: 's1',
        shopCode: 'SHP-MPT-01',
        name: 'Sri Murugan Crackers',
        ownerName: 'Murugan S.',
        phone: '+91 98421 44510',
        address: '14 Bypass Road, Sivakasi, TN 626123',
        branchId: 'b2',
        branchName: 'MPT OFFICE',
        managerId: 'u2',
        managerName: 'Karthik R.',
      ),
      const ShopModel(
        id: 's2',
        shopCode: 'SHP-SPT-01',
        name: 'Lakshmi Fireworks Depot',
        ownerName: 'Lakshmi N.',
        phone: '+91 94431 22890',
        address: '88 Sattur Rd, Sivakasi, TN 626123',
        branchId: 'b3',
        branchName: 'SPT OFFICE',
        managerId: 'u5',
        managerName: 'Manikandan S.',
      ),
      const ShopModel(
        id: 's3',
        shopCode: 'SHP-CHN-01',
        name: 'Annamalai Sparklers',
        ownerName: 'Selvamani K.',
        phone: '+91 98400 77321',
        address: '18 Usman Road, T. Nagar, Chennai - 600017',
        branchId: 'b4',
        branchName: 'Chennai Office',
        managerId: 'u2',
        managerName: 'Karthik R.',
      ),
      const ShopModel(
        id: 's4',
        shopCode: 'SHP-CHN-02',
        name: 'Velmurugan Fireworks',
        ownerName: 'Velmurugan R.',
        phone: '+91 94425 11980',
        address: '44 Anna Salai, Guindy, Chennai - 600032',
        branchId: 'b4',
        branchName: 'Chennai Office',
        managerId: 'u2',
        managerName: 'Karthik R.',
      ),
      const ShopModel(
        id: 's5',
        shopCode: 'SHP-PER-01',
        name: 'Kaveri Agencies',
        ownerName: 'Kaveri P.',
        phone: '+91 94425 11981',
        address: '22 Main Rd, Sivakasi, TN 626123',
        branchId: 'b1',
        branchName: 'PER OFFICE',
        managerId: 'u4',
        managerName: 'Suresh M.',
      ),
    ]);

    _hubs.addAll([
      const HubModel(
        id: 'h1',
        name: 'Madurai Point Hub',
        location: 'Madurai',
        phone: '+91 94431 22890',
        address: '42 West Masi Street, Madurai, TN 625001',
        status: 'Active',
      ),
      const HubModel(
        id: 'h2',
        name: 'Coimbatore Central Hub',
        location: 'Coimbatore',
        phone: '+91 98422 11805',
        address: '105 Cross Cut Road, Gandhipuram, Coimbatore 641012',
        status: 'Active',
      ),
      const HubModel(
        id: 'h3',
        name: 'Trichy Bypass Hub',
        location: 'Trichy',
        phone: '+91 94430 77219',
        address: '9 Thillai Nagar Main Rd, Trichy, TN 620018',
        status: 'Inactive',
      ),
      const HubModel(
        id: 'h4',
        name: 'Salem Central Hub',
        location: 'Salem',
        phone: '+91 98427 55100',
        address: '16 Five Roads, Salem, TN 636004',
        status: 'Active',
      ),
    ]);

    _receivers.addAll([
      const ReceiverModel(
        id: 'r1',
        name: 'Arun Kumar',
        phone: '+91 87654 32109',
        defaultAddress: '42 West Masi Street, Madurai',
      ),
      const ReceiverModel(
        id: 'r2',
        name: 'Senthil Nathan',
        phone: '+91 98422 11805',
        defaultAddress: '105 Cross Cut Rd, Coimbatore',
      ),
      const ReceiverModel(
        id: 'r3',
        name: 'Deepak V.',
        phone: '+91 94430 77219',
        defaultAddress: '12 T. Nagar, Chennai',
      ),
    ]);

    _messageTemplates.addAll([
      const MessageTemplateModel(
        id: 'm1',
        managerLabel: 'Manager 01 (Karthik R.) — Template A',
        smsWhatsappEnabled: true,
        triggerEvents: [
          'Order Placed',
          'Parcel Packed',
          'Dispatched',
          'In Transit',
          'Reached Destination',
          'Delivered',
        ],
        templateBody:
            'Peramman Parcel {TRACKING_ID} from {SHOP_NAME} ({SENDER_NAME}) to {RECEIVER_NAME} at {DESTINATION} is now {PARCEL_STATUS}.',
      ),
      const MessageTemplateModel(
        id: 'm2',
        managerLabel: 'Manager 02 (Manikandan S.) — Template B',
        smsWhatsappEnabled: true,
        triggerEvents: ['Order Placed', 'Dispatched', 'Delivered'],
        templateBody:
            'Peramman Parcel {TRACKING_ID} from {SHOP_NAME} to {RECEIVER_NAME} ({DESTINATION}) status: {PARCEL_STATUS}.',
      ),
      const MessageTemplateModel(
        id: 'm3',
        managerLabel: 'Manager 03 (Prakash V.) — Template C',
        smsWhatsappEnabled: true,
        triggerEvents: ['Order Placed', 'Parcel Packed', 'In Transit', 'Delivered'],
        templateBody:
            'Hello {RECEIVER_NAME}, your parcel {TRACKING_ID} from {SHOP_NAME} is {PARCEL_STATUS}.',
      ),
    ]);

    _parcels.addAll([
      ParcelModel(
        id: 'p1',
        parcelCode: 'PRC-8801',
        trackingId: '#SVK_MPT_000001',
        qrPayload: 'PPS|#SVK_MPT_000001|PRC-8801',
        entryType: 'Office Entry',
        branchId: 'b2',
        sourceName: 'MPT OFFICE',
        senderName: 'Ravi Kumar',
        senderMobile: '+91 98765 43210',
        senderAddress: '42 Bypass Road, Sivakasi, TN 626123',
        receiverName: 'Arun Kumar',
        receiverMobile: '+91 87654 32109',
        destinationType: 'outside',
        destinationName: 'Madurai Point Hub',
        destinationAddress: '42 West Masi Street, Madurai, TN 625001',
        productType: 'Crackers Box',
        description: 'Assorted Crackers',
        quantity: 2,
        weightKg: 0.5,
        dimensionsCm: '10 × 10 × 10 cm',
        category: 'Small (₹40/kg)',
        baseCharge: 50,
        additionalCharge: 0,
        totalCharge: 50,
        status: 'Delivered',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u6',
        collectorName: 'Aravind S.',
        collectorPhone: '+91 98421 77650',
        createdAt: '01 Nov 2026 • 09:30 AM',
        updatedAt: '01 Nov 2026 • 05:30 PM',
        history: const [
          ParcelStatusEntry(
              status: 'DELIVERED / COMPLETED',
              timestamp: '01 Nov 2026 • 05:30 PM',
              location: 'Madurai Point Hub',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'OUT FOR DELIVERY',
              timestamp: '01 Nov 2026 • 04:15 PM',
              location: 'Madurai City Route',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'REACHED DESTINATION HUB',
              timestamp: '01 Nov 2026 • 03:15 PM',
              location: 'Madurai Point Hub',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'IN TRANSIT',
              timestamp: '01 Nov 2026 • 01:20 PM',
              location: 'Virudhunagar Highway',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'DISPATCHED (QR Scanned)',
              timestamp: '01 Nov 2026 • 10:45 AM',
              location: 'Sivakasi Loading Point',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'PARCEL PACKED',
              timestamp: '01 Nov 2026 • 09:45 AM',
              location: 'Sri Murugan Crackers',
              actorName: 'Karthik R.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'ORDER PLACED',
              timestamp: '01 Nov 2026 • 09:30 AM',
              location: 'MPT OFFICE',
              actorName: 'Karthik R.'),
        ],
      ),
      const ParcelModel(
        id: 'p2',
        parcelCode: 'PRC-8841',
        trackingId: '#SVK_SPT_000105',
        qrPayload: 'PPS|#SVK_SPT_000105|PRC-8841',
        entryType: 'Collection Entry',
        branchId: 'b2',
        sourceName: 'Sri Murugan Crackers',
        senderName: 'Sri Murugan Crackers',
        senderMobile: '+91 98421 44510',
        senderAddress: '14 Bypass Rd, Sivakasi, TN 626123',
        receiverName: 'Arun Kumar',
        receiverMobile: '+91 87654 32109',
        destinationType: 'outside',
        destinationName: 'Madurai Point Hub',
        destinationAddress: '42 West Masi Street, Madurai (+91 94431 22890)',
        productType: 'Crackers Box',
        description: 'Festival Assorted Pack',
        quantity: 2,
        weightKg: 4.0,
        dimensionsCm: '20 × 20 × 15 cm',
        category: 'Medium (₹55/kg)',
        baseCharge: 220,
        additionalCharge: 30,
        totalCharge: 250,
        status: 'Assigned',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u6',
        collectorName: 'Aravind S.',
        collectorPhone: '+91 98421 77650',
        createdAt: '01 Nov 2026 • 10:10 AM',
        updatedAt: '01 Nov 2026 • 10:15 AM',
        history: [
          ParcelStatusEntry(
              status: 'Order Placed & Started by Manager',
              timestamp: '01 Nov 2026 • 10:10 AM',
              location: 'Sivakasi Branch',
              actorName: 'Karthik R.'),
        ],
      ),
      const ParcelModel(
        id: 'p3',
        parcelCode: 'PRC-8839',
        trackingId: '#SVK_SPT_000104',
        qrPayload: 'PPS|#SVK_SPT_000104|PRC-8839',
        entryType: 'Collection Entry',
        branchId: 'b3',
        sourceName: 'Sri Murugan Crackers',
        senderName: 'Sri Murugan Crackers',
        senderMobile: '+91 98421 44510',
        senderAddress: '14 Bypass Rd, Sivakasi, TN 626123',
        receiverName: 'Deepak V.',
        receiverMobile: '+91 94430 77219',
        destinationType: 'chennai',
        destinationName: 'Chennai Direct',
        destinationAddress: '12 T. Nagar, Chennai',
        productType: 'Sparklers Carton',
        description: 'Gold Sparklers',
        quantity: 1,
        weightKg: 2.0,
        dimensionsCm: '15 × 15 × 12 cm',
        category: 'Small (₹40/kg)',
        baseCharge: 80,
        additionalCharge: 30,
        totalCharge: 110,
        status: 'Packed',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u6',
        collectorName: 'Aravind S.',
        collectorPhone: '+91 98421 77650',
        createdAt: '01 Nov 2026 • 09:20 AM',
        updatedAt: '01 Nov 2026 • 09:40 AM',
        history: [
          ParcelStatusEntry(
              status: 'PARCEL PACKED',
              timestamp: '01 Nov 2026 • 09:40 AM',
              location: 'Sri Murugan Crackers',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'ORDER PLACED',
              timestamp: '01 Nov 2026 • 09:20 AM',
              location: 'SPT OFFICE',
              actorName: 'Karthik R.'),
        ],
      ),
      const ParcelModel(
        id: 'p4',
        parcelCode: 'PRC-8836',
        trackingId: '#SVK_SPT_000102',
        qrPayload: 'PPS|#SVK_SPT_000102|PRC-8836',
        entryType: 'Collection Entry',
        branchId: 'b2',
        sourceName: 'Lakshmi Fireworks Depot',
        senderName: 'Lakshmi Fireworks Depot',
        senderMobile: '+91 94431 22890',
        senderAddress: '88 Sattur Rd, Sivakasi',
        receiverName: 'Senthil Nathan',
        receiverMobile: '+91 98422 11805',
        destinationType: 'outside',
        destinationName: 'Coimbatore Central Hub',
        destinationAddress: '105 Cross Cut Rd, Coimbatore',
        productType: 'Gift Box',
        description: 'Diwali Mega Gift Box',
        quantity: 4,
        weightKg: 12.0,
        dimensionsCm: '40 × 30 × 25 cm',
        category: 'Large (₹75/kg)',
        baseCharge: 900,
        additionalCharge: 30,
        totalCharge: 930,
        status: 'In Transit',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u6',
        collectorName: 'Aravind S.',
        collectorPhone: '+91 98421 77650',
        createdAt: '01 Nov 2026 • 08:45 AM',
        updatedAt: '01 Nov 2026 • 01:40 PM',
        history: [
          ParcelStatusEntry(
              status: 'IN TRANSIT',
              timestamp: '01 Nov 2026 • 01:40 PM',
              location: 'Dindigul Bypass',
              actorName: 'Aravind S.',
              qrScanned: true),
          ParcelStatusEntry(
              status: 'DISPATCHED',
              timestamp: '01 Nov 2026 • 10:30 AM',
              location: 'Sivakasi Loading Point',
              actorName: 'Aravind S.',
              qrScanned: true),
        ],
      ),
      const ParcelModel(
        id: 'p5',
        parcelCode: 'PRC-8828',
        trackingId: '#SVK_SPT_000099',
        qrPayload: 'PPS|#SVK_SPT_000099|PRC-8828',
        entryType: 'Office Entry',
        branchId: 'b1',
        sourceName: 'PER OFFICE',
        senderName: 'Sri Murugan Crackers',
        senderMobile: '+91 98421 44510',
        senderAddress: '14 Bypass Rd, Sivakasi',
        receiverName: 'Arun Kumar',
        receiverMobile: '+91 87654 32109',
        destinationType: 'outside',
        destinationName: 'Madurai Point Hub',
        destinationAddress: '42 West Masi Street, Madurai',
        productType: 'Crackers Box',
        description: 'Standard Assorted',
        quantity: 3,
        weightKg: 6.0,
        dimensionsCm: '30 × 20 × 20 cm',
        category: 'Medium (₹55/kg)',
        baseCharge: 330,
        additionalCharge: 0,
        totalCharge: 330,
        status: 'Delivered',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u6',
        collectorName: 'Aravind S.',
        collectorPhone: '+91 98421 77650',
        createdAt: '31 Oct 2026 • 02:00 PM',
        updatedAt: '31 Oct 2026 • 06:45 PM',
        history: [
          ParcelStatusEntry(
              status: 'DELIVERED',
              timestamp: '31 Oct 2026 • 06:45 PM',
              location: 'Madurai Point Hub',
              actorName: 'Aravind S.',
              qrScanned: true),
        ],
      ),
      const ParcelModel(
        id: 'p6',
        parcelCode: 'PRC-8850',
        trackingId: '#M01_SMC_000105',
        qrPayload: 'PPS|#M01_SMC_000105|PRC-8850',
        entryType: 'Collection Entry',
        branchId: 'b2',
        sourceName: 'Sri Murugan Crackers',
        senderName: 'Sri Murugan Crackers',
        senderMobile: '+91 98421 44510',
        senderAddress: '14 Bypass Rd, Sivakasi',
        receiverName: 'Arun Kumar',
        receiverMobile: '+91 87654 32109',
        destinationType: 'outside',
        destinationName: 'Madurai Point Hub',
        destinationAddress: '42 West Masi Street, Madurai',
        productType: 'Crackers Box',
        description: 'Bulk Carton',
        quantity: 6,
        weightKg: 42.0,
        dimensionsCm: '50 × 40 × 35 cm',
        category: 'Large (₹75/kg)',
        baseCharge: 3150,
        additionalCharge: 30,
        totalCharge: 3180,
        status: 'Dispatched',
        managerId: 'u2',
        managerName: 'Karthik R.',
        collectorId: 'u7',
        collectorName: 'Vignesh K.',
        collectorPhone: '+91 94430 11223',
        createdAt: '01 Nov 2026 • 10:24 AM',
        updatedAt: '01 Nov 2026 • 10:24 AM',
        history: [
          ParcelStatusEntry(
              status: 'DISPATCHED',
              timestamp: '01 Nov 2026 • 10:24 AM',
              location: 'MPT OFFICE',
              actorName: 'Vignesh K.',
              qrScanned: true),
        ],
      ),
    ]);
    _selectedParcelId = 'p1';

    _notifications.addAll([
      // Admin
      const NotificationModel(
          id: 'na1',
          targetRole: UserRole.admin,
          title: 'New parcel registered',
          subtitle: '#SVK_MPT_000001',
          timestamp: '10:24 AM',
          category: 'info',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'na2',
          targetRole: UserRole.admin,
          title: 'Parcel dispatched',
          subtitle: '#SVK_MPT_000001',
          timestamp: '09:50 AM',
          category: 'info',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'na3',
          targetRole: UserRole.admin,
          title: 'Customer message sent',
          subtitle: '#SVK_MPT_000001',
          timestamp: '09:20 AM',
          category: 'success',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'na4',
          targetRole: UserRole.admin,
          title: 'System maintenance',
          subtitle: 'Scheduled on 05 Nov 2026',
          timestamp: 'Yesterday',
          category: 'warning'),

      // Manager
      const NotificationModel(
          id: 'nm1',
          targetRole: UserRole.manager,
          title: 'Order placed & QR ready',
          subtitle: '#SVK_MPT_000001 • Sri Murugan Crackers',
          timestamp: '10:24 AM',
          category: 'qr',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'nm2',
          targetRole: UserRole.manager,
          title: 'Collector dispatched parcel',
          subtitle: 'Aravind S. scanned #SVK_MPT_000001',
          timestamp: '09:50 AM',
          category: 'info',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'nm3',
          targetRole: UserRole.manager,
          title: 'SMS & WhatsApp sent',
          subtitle: 'Template A delivered to Arun Kumar',
          timestamp: '09:20 AM',
          category: 'success',
          trackingId: '#SVK_MPT_000001'),
      const NotificationModel(
          id: 'nm4',
          targetRole: UserRole.manager,
          title: 'New shop assigned by Admin',
          subtitle: 'Lakshmi Fireworks Depot mapped to MPT OFFICE',
          timestamp: 'Yesterday',
          category: 'warning'),

      // Collector
      const NotificationModel(
          id: 'nc1',
          targetRole: UserRole.collector,
          title: 'New order assigned',
          subtitle: '#SVK_SPT_000105 • Mgr: Karthik R.',
          timestamp: '10:15 AM',
          category: 'assigned',
          trackingId: '#SVK_SPT_000105'),
      const NotificationModel(
          id: 'nc2',
          targetRole: UserRole.collector,
          title: 'Ready for pickup scan',
          subtitle: 'Sri Murugan Crackers • Medium • 4 kg',
          timestamp: '09:40 AM',
          category: 'qr',
          trackingId: '#SVK_SPT_000105'),
      const NotificationModel(
          id: 'nc3',
          targetRole: UserRole.collector,
          title: 'Delivery confirmed',
          subtitle: '#SVK_SPT_000099 • Madurai Point Hub',
          timestamp: 'Yesterday',
          category: 'success',
          trackingId: '#SVK_SPT_000099'),
      const NotificationModel(
          id: 'nc4',
          targetRole: UserRole.collector,
          title: 'Pending dispatch reminder',
          subtitle: '5 assigned parcels awaiting QR scan',
          timestamp: 'Yesterday',
          category: 'warning'),
    ]);
  }
}
