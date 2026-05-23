import 'dart:convert';
import 'package:get/get.dart';
import '../../core/services/secure_storage_service.dart';
import 'auth_repository.dart';
import 'models/user_model.dart';

class AuthController extends GetxController {
  final AuthRepository _authRepository;
  final SecureStorageService _storageService;

  AuthController(this._authRepository, this._storageService);

  final _user = Rxn<UserModel>();
  UserModel? get user => _user.value;

  final _isLoading = false.obs;
  bool get isLoading => _isLoading.value;

  final _errorMessage = RxnString();
  String? get errorMessage => _errorMessage.value;

  bool get isAuthenticated =>
      _user.value != null && !_user.value!.isTokenExpired;

  @override
  void onInit() {
    super.onInit();
    _loadUser();
  }

  Future<void> _loadUser() async {
    final userJson = await _storageService.getUser();
    if (userJson != null) {
      final user = UserModel.fromJson(jsonDecode(userJson));
      if (user.isTokenExpired) {
        await refreshAuthToken();
      } else {
        _user.value = user;
      }
    }
  }

  Future<void> login(String email, String password) async {
    _isLoading.value = true;
    _errorMessage.value = null;

    final result = await _authRepository.login(email, password);

    result.fold(
      (error) {
        _errorMessage.value = error.message;
        _isLoading.value = false;
      },
      (user) async {
        await _saveUser(user);
        _user.value = user;
        _isLoading.value = false;
        Get.offAllNamed('/home');
      },
    );
  }

  Future<void> refreshAuthToken() async {
    if (_user.value == null) return;

    final result = await _authRepository.refreshToken(_user.value!.token);

    await result.fold(
      (error) async {
        await logout();
      },
      (newUser) async {
        await _saveUser(newUser);
        _user.value = newUser;
      },
    );
  }

  Future<void> _saveUser(UserModel user) async {
    await _storageService.saveToken(user.token);
    await _storageService.saveUser(jsonEncode(user.toJson()));
  }

  Future<void> logout() async {
    await _storageService.clearAll();
    _user.value = null;
    Get.offAllNamed('/login');
  }
}
