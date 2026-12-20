import 'package:flutter/foundation.dart';

import '../core/api_client.dart';
import '../models/user.dart';
import '../models/user_context.dart';
import '../services/auth_service.dart';
import '../services/onboarding_service.dart';

enum AuthStatus { initializing, unauthenticated, authenticated }

class AuthProvider extends ChangeNotifier {
  AuthProvider({
    required this._authService,
    required this._onboardingService,
    AuthStatus initialStatus = AuthStatus.initializing,
    UserModel? initialUser,
    UserContextModel? initialUserContext,
    List<UserContextModel> initialContextHistory = const [],
    bool initialCanUpdateContextRecommended = true,
    int initialDaysUntilNextContextUpdate = 0,
  }) : _status = initialStatus,
       _user = initialUser,
       _userContext = initialUserContext,
       _contextHistory = List<UserContextModel>.from(initialContextHistory),
       _canUpdateContextRecommended = initialCanUpdateContextRecommended,
       _daysUntilNextContextUpdate = initialDaysUntilNextContextUpdate;

  final AuthService _authService;
  final OnboardingService _onboardingService;

  AuthStatus _status;
  UserModel? _user;
  UserContextModel? _userContext;
  List<UserContextModel> _contextHistory;
  bool _canUpdateContextRecommended;
  int _daysUntilNextContextUpdate;
  bool _isLoading = false;
  bool _isContextLoading = false;
  bool _isUploadingAvatar = false;
  bool _inOnboardingFlow = false;
  String? _errorMessage;

  // Draft values across onboarding screens 1/3 -> 2/3 -> transition -> 3/3
  String _draftGender = 'mujer';
  int _draftAge = 27;
  String _draftBreakupTimeframe = 'menos_1_mes';
  String _draftRawStory = '';

  AuthStatus get status => _status;
  UserModel? get user => _user;
  UserContextModel? get userContext => _userContext;
  List<UserContextModel> get contextHistory =>
      List.unmodifiable(_contextHistory);
  bool get canUpdateContextRecommended => _canUpdateContextRecommended;
  int get daysUntilNextContextUpdate => _daysUntilNextContextUpdate;
  bool get isLoading => _isLoading;
  bool get isContextLoading => _isContextLoading;
  bool get isUploadingAvatar => _isUploadingAvatar;
  bool get isAuthenticated => _status == AuthStatus.authenticated;
  bool get needsOnboarding =>
      _status == AuthStatus.authenticated &&
      _user != null &&
      !_user!.isOnboardingCompleted;
  bool get inOnboardingFlow => _inOnboardingFlow;
  String? get errorMessage => _errorMessage;

  String get draftGender => _draftGender;
  int get draftAge => _draftAge;
  String get draftBreakupTimeframe => _draftBreakupTimeframe;
  String get draftRawStory => _draftRawStory;

  void clearError() {
    if (_errorMessage != null) {
      _errorMessage = null;
      notifyListeners();
    }
  }

  void updateDraftBasic({String? gender, int? age, String? breakupTimeframe}) {
    if (gender != null) _draftGender = gender;
    if (age != null) _draftAge = age.clamp(18, 120);
    if (breakupTimeframe != null) _draftBreakupTimeframe = breakupTimeframe;
    notifyListeners();
  }

  void updateDraftStory(String story) {
    _draftRawStory = story;
    notifyListeners();
  }

  Future<void> bootstrap() async {
    _status = AuthStatus.initializing;
    _errorMessage = null;
    notifyListeners();

    final token = await _authService.readStoredToken();
    if (token == null || token.isEmpty) {
      _user = null;
      _userContext = null;
      _status = AuthStatus.unauthenticated;
      notifyListeners();
      return;
    }

    try {
      final fetchedUser = await _authService.me();
      _user = fetchedUser;
      _status = AuthStatus.authenticated;
      _inOnboardingFlow = !fetchedUser.isOnboardingCompleted;
    } catch (_) {
      _user = null;
      _userContext = null;
      _status = AuthStatus.unauthenticated;
      _inOnboardingFlow = false;
    }

    notifyListeners();
  }

  void handleUnauthorized() {
    if (_status == AuthStatus.unauthenticated) return;
    _user = null;
    _userContext = null;
    _inOnboardingFlow = false;
    _status = AuthStatus.unauthenticated;
    _errorMessage = 'Tu sesión expiró. Por favor inicia sesión nuevamente.';
    notifyListeners();
  }

  Future<bool> login({required String email, required String password}) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final result = await _authService.login(email: email, password: password);
      _user = result.user;
      _userContext = null;
      _status = AuthStatus.authenticated;
      _inOnboardingFlow = !result.user.isOnboardingCompleted;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo iniciar sesión. Intenta nuevamente.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> register({
    required String name,
    required String email,
    required String password,
    required String passwordConfirmation,
    required bool consentAccepted,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final result = await _authService.register(
        name: name,
        email: email,
        password: password,
        passwordConfirmation: passwordConfirmation,
        consentAccepted: consentAccepted,
      );
      _user = result.user;
      _userContext = null;
      _status = AuthStatus.authenticated;
      _inOnboardingFlow = true;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No se pudo crear tu cuenta. Intenta nuevamente.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> loginWithGoogle() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final result = await _authService.loginWithGoogle(consentAccepted: true);
      _user = result.user;
      _clearContextCache();
      _status = AuthStatus.authenticated;
      _inOnboardingFlow = !result.user.isOnboardingCompleted;
      _setLoading(false);
      return true;
    } on GoogleSignInCancelledException {
      _errorMessage = null;
      _setLoading(false);
      return false;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage =
          'No se pudo continuar con Google en este dispositivo. Usa tu correo y contraseña.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> submitOnboarding() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final result = await _onboardingService.submitOnboarding(
        gender: _draftGender,
        age: _draftAge,
        breakupTimeframe: _draftBreakupTimeframe,
        rawStory: _draftRawStory,
      );
      _user = result.user;
      _userContext = result.context;
      _inOnboardingFlow = true;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos guardar tu historia. Intenta nuevamente.';
      _setLoading(false);
      return false;
    }
  }

  Future<bool> updateJourneyStartDate(
    DateTime date, {
    bool completeOnboardingFlow = false,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final result = await _onboardingService.updateJourneyStartDate(date);
      if (_user != null) {
        _user = _user!.copyWith(
          journeyStartDate: result.journeyStartDate ?? date,
          daysSinceStart: result.daysSinceStart,
          daysUntilStart: result.daysUntilStart,
        );
      }
      if (completeOnboardingFlow) {
        _inOnboardingFlow = false;
      }
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos guardar tu fecha de inicio.';
      _setLoading(false);
      return false;
    }
  }

  Future<void> refreshMe() async {
    try {
      _user = await _authService.me();
      notifyListeners();
    } catch (_) {
      // Keep current cached user if offline.
    }
  }

  Future<bool> uploadAvatar({
    required List<int> bytes,
    required String filename,
  }) async {
    _isUploadingAvatar = true;
    _errorMessage = null;
    notifyListeners();
    try {
      _user = await _authService.uploadAvatar(bytes: bytes, filename: filename);
      _isUploadingAvatar = false;
      notifyListeners();
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos actualizar tu foto de perfil.';
      _isUploadingAvatar = false;
      notifyListeners();
      return false;
    }
  }

  Future<void> loadContext({bool force = false}) async {
    if (_userContext != null && !force) return;
    _isContextLoading = true;
    _errorMessage = null;
    notifyListeners();
    try {
      final bundle = await _onboardingService.getContext();
      _applyContextBundle(bundle);
    } on ApiException catch (e) {
      if (e.statusCode != 404) {
        _errorMessage = e.message;
      }
    } finally {
      _isContextLoading = false;
      notifyListeners();
    }
  }

  Future<bool> updateContext({
    required String rawStory,
    bool force = false,
  }) async {
    _setLoading(true);
    _errorMessage = null;
    try {
      final bundle = await _onboardingService.updateContext(
        rawStory: rawStory,
        force: force,
      );
      _applyContextBundle(bundle);
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos actualizar tu contexto emocional.';
      _setLoading(false);
      return false;
    }
  }

  void _applyContextBundle(UserContextHistoryBundle bundle) {
    _userContext = bundle.current;
    _contextHistory = List<UserContextModel>.from(bundle.history);
    _canUpdateContextRecommended = bundle.canUpdateRecommended;
    _daysUntilNextContextUpdate = bundle.daysUntilNextUpdate;
  }

  void _clearContextCache() {
    _userContext = null;
    _contextHistory = [];
    _canUpdateContextRecommended = true;
    _daysUntilNextContextUpdate = 0;
  }

  Future<void> logout() async {
    _setLoading(true);
    try {
      await _authService.logout();
    } finally {
      _user = null;
      _clearContextCache();
      _inOnboardingFlow = false;
      _status = AuthStatus.unauthenticated;
      _errorMessage = null;
      _setLoading(false);
    }
  }

  Future<bool> deleteAccount() async {
    _setLoading(true);
    _errorMessage = null;
    try {
      await _authService.deleteAccount();
      _user = null;
      _clearContextCache();
      _inOnboardingFlow = false;
      _status = AuthStatus.unauthenticated;
      _setLoading(false);
      return true;
    } on ApiException catch (e) {
      _errorMessage = e.message;
      _setLoading(false);
      return false;
    } catch (_) {
      _errorMessage = 'No pudimos eliminar tu cuenta. Intenta nuevamente.';
      _setLoading(false);
      return false;
    }
  }

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }
}
