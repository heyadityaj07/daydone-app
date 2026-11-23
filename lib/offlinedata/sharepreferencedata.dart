import 'package:shared_preferences/shared_preferences.dart';

class AppPreferences {
  static SharedPreferences? _prefs;

  /// In-memory flag: set by SignInController before navigating so AuthGate
  /// skips its own navigation and avoids double-navigation race conditions.
  static bool _navigationHandled = false;
  static void markNavigationHandled() => _navigationHandled = true;
  static bool consumeNavigationHandled() {
    final val = _navigationHandled;
    _navigationHandled = false;
    return val;
  }

  /// Initialize once (Call in main())
  static Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ================== KEYS ==================
  static const String _onBoardingKey = "onboarding_completed";
  static const String _isLoggedInKey = "is_logged_in";
  static const String _emailKey = "user_email";
  static const String _displayNameKey = "user_display_name";
  static const String _tenantIdKey = "user_tenant_id";
  static const String _roleKey = "user_role";
  static const String _userIdKey = "user_id";
  static const String _biometricsEnabledKey = "biometrics_enabled";
  static const String _themeModeKey = "app_theme_mode";
  static const String _sessionIdKey = "session_id";

  // ================== ONBOARDING ==================
  static Future<void> setOnBoardingCompleted(bool value) async {
    await _prefs?.setBool(_onBoardingKey, value);
  }

  static bool isOnBoardingCompleted() {
    return _prefs?.getBool(_onBoardingKey) ?? false;
  }

  // ================== LOGIN STATUS ==================
  static Future<void> setLoginStatus(bool value) async {
    await _prefs?.setBool(_isLoggedInKey, value);
  }

  static bool isLoggedIn() {
    return _prefs?.getBool(_isLoggedInKey) ?? false;
  }

  // ================== EMAIL ==================
  static Future<void> setEmail(String email) async {
    await _prefs?.setString(_emailKey, email);
  }

  static String? getEmail() {
    return _prefs?.getString(_emailKey);
  }

  // ================== DISPLAY NAME ==================
  static Future<void> setDisplayName(String name) async {
    await _prefs?.setString(_displayNameKey, name);
  }

  static String? getDisplayName() {
    return _prefs?.getString(_displayNameKey);
  }

  // ================== TENANT ID ==================
  static Future<void> setTenantId(String tenantId) async {
    await _prefs?.setString(_tenantIdKey, tenantId);
  }

  static String? getTenantId() {
    return _prefs?.getString(_tenantIdKey);
  }

  // ================== ROLE ==================
  static Future<void> setRole(String role) async {
    await _prefs?.setString(_roleKey, role);
  }

  static String? getRole() {
    return _prefs?.getString(_roleKey);
  }

  // ================== USER ID ==================
  static Future<void> setUserId(String userId) async {
    await _prefs?.setString(_userIdKey, userId);
  }

  static String? getUserId() {
    return _prefs?.getString(_userIdKey);
  }

  // ================== BIOMETRICS ==================
  static Future<void> setBiometricsEnabled(bool value) async {
    await _prefs?.setBool(_biometricsEnabledKey, value);
  }

  static bool isBiometricsEnabled() {
    return _prefs?.getBool(_biometricsEnabledKey) ?? false;
  }

  // ================== THEME MODE ==================
  static Future<void> setThemeMode(String mode) async {
    await _prefs?.setString(_themeModeKey, mode);
  }

  static String getThemeMode() {
    return _prefs?.getString(_themeModeKey) ?? "system";
  }

  // ================== NOTIFICATION PREFS ==================
  static const String _showOverdueNotificationsKey = "show_overdue_notifications";

  static Future<void> setShowOverdueNotifications(bool value) async {
    await _prefs?.setBool(_showOverdueNotificationsKey, value);
  }

  static bool getShowOverdueNotifications() {
    return _prefs?.getBool(_showOverdueNotificationsKey) ?? true;
  }

  // ================== SESSION ID ==================
  static Future<void> setSessionId(String sessionId) async {
    await _prefs?.setString(_sessionIdKey, sessionId);
  }

  static String? getSessionId() {
    return _prefs?.getString(_sessionIdKey);
  }

  // ================== ONBOARDING CUSTOMER ==================
  static const String _onboardingCustomerIdKey = 'onboarding_customer_id';

  static Future<void> setOnboardingCustomerId(String id) async {
    await _prefs?.setString(_onboardingCustomerIdKey, id);
  }

  static String? getOnboardingCustomerId() {
    return _prefs?.getString(_onboardingCustomerIdKey);
  }

  static Future<void> clearOnboardingCustomerId() async {
    await _prefs?.remove(_onboardingCustomerIdKey);
  }

  // ================== LOGOUT ==================
  static Future<void> clearUserSession() async {
    await _prefs?.remove(_isLoggedInKey);
    await _prefs?.remove(_emailKey);
    await _prefs?.remove(_displayNameKey);
    await _prefs?.remove(_tenantIdKey);
    await _prefs?.remove(_roleKey);
    await _prefs?.remove(_sessionIdKey);
  }
}
