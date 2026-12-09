import 'dart:convert';
import 'dart:math';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../data/datasources/haldiram_remote_data_source.dart';
import '../../../domain/models/user_profile.dart';
import 'auth_state.dart';

class AuthCubit extends Cubit<AuthState> {
  static const _kPhoneKey = 'haldiram_user_phone';
  static const _kNameKey = 'haldiram_user_name';
  static const _kEmailKey = 'haldiram_user_email';
  static const _kAddressKey = 'haldiram_user_address';
  static const _kCityKey = 'haldiram_user_city';
  static const _kIsLoggedInKey = 'haldiram_is_logged_in';
  static const _kCustomerIdKey = 'haldiram_customer_id';
  static const _kTokenKey = 'haldiram_auth_token';
  static const _kSavedAddressesKey = 'haldiram_saved_addresses_v1';
  static const _kSelectedStoreCodeKey = 'haldiram_selected_store_code';

  final HaldiramRemoteDataSource remoteDataSource;

  AuthCubit({HaldiramRemoteDataSource? dataSource})
      : remoteDataSource = dataSource ?? HaldiramRemoteDataSourceImpl(),
        super(const AuthState()) {
    loadSavedUser();
  }

  void _safeEmit(AuthState newState) {
    if (!isClosed) {
      emit(newState);
    }
  }

  Future<void> loadSavedUser() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isLoggedIn = prefs.getBool(_kIsLoggedInKey) ?? false;
      final savedAddresses = _decodeAddresses(prefs.getString(_kSavedAddressesKey));
      final selectedStore = prefs.getString(_kSelectedStoreCodeKey);

      if (isLoggedIn) {
        final phone = prefs.getString(_kPhoneKey) ?? '+91-9876543210';
        final name = prefs.getString(_kNameKey) ?? 'Kirtiman Sharma';
        final email = prefs.getString(_kEmailKey) ?? 'kirtiman@haldiram.com';
        final address = prefs.getString(_kAddressKey) ?? 'Flat 402, Royal Palms, Connaught Place, New Delhi';
        final city = prefs.getString(_kCityKey) ?? 'Delhi NCR';
        final custId = prefs.getString(_kCustomerIdKey) ?? 'CUST-77491';
        final token = prefs.getString(_kTokenKey);

        final user = UserProfileModel(
          customerId: custId,
          name: name,
          phone: phone,
          email: email,
          deliveryAddress: address,
          city: city,
          isLoggedIn: true,
        );

        _safeEmit(state.copyWith(
          status: AuthStatus.authenticated,
          user: user,
          authToken: token,
          selectedStoreCode: selectedStore,
          savedAddresses: savedAddresses,
        ));

        if (token != null && token.isNotEmpty) {
          fetchProfile();
        }
      } else {
        _safeEmit(state.copyWith(
          status: AuthStatus.unauthenticated,
          savedAddresses: savedAddresses,
        ));
      }
    } catch (_) {
      _safeEmit(state.copyWith(status: AuthStatus.unauthenticated));
    }
  }

  List<SavedAddressModel> _decodeAddresses(String? rawJson) {
    if (rawJson == null || rawJson.isEmpty) return const [];
    try {
      final list = jsonDecode(rawJson) as List<dynamic>;
      return list
          .map((e) => SavedAddressModel.fromJson(e as Map<String, dynamic>))
          .toList();
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistAddresses(List<SavedAddressModel> addresses) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _kSavedAddressesKey,
        jsonEncode(addresses.map((a) => a.toJson()).toList()),
      );
    } catch (_) {}
  }

  Future<void> sendOtp({required String phone, required String name}) async {
    _safeEmit(state.copyWith(status: AuthStatus.authenticating));

    final cleanPhone = _normalizePhone(phone);
    if (cleanPhone.length < 10) {
      _safeEmit(state.copyWith(
        status: AuthStatus.error,
        errorMessage: 'Please enter a valid 10-digit mobile number',
      ));
      return;
    }

    try {
      final res = await remoteDataSource.sendOtp(phone: cleanPhone, channel: 'whatsapp');
      String otp = '1234';
      final rawOtpHint = res['dev_otp'] ?? res['dev_hint'];
      if (rawOtpHint != null) {
        final match = RegExp(r'\d{4,6}').firstMatch(rawOtpHint.toString());
        if (match != null) {
          otp = match.group(0)!;
        }
      }

      _safeEmit(state.copyWith(
        status: AuthStatus.otpSent,
        pendingPhone: cleanPhone,
        pendingName: name.trim().isEmpty ? 'Haldiram Guest' : name.trim(),
        generatedOtp: otp,
        errorMessage: null,
      ));
    } catch (_) {
      // Offline fallback simulation
      _safeEmit(state.copyWith(
        status: AuthStatus.otpSent,
        pendingPhone: cleanPhone,
        pendingName: name.trim().isEmpty ? 'Haldiram Guest' : name.trim(),
        generatedOtp: '1234',
        errorMessage: null,
      ));
    }
  }

  Future<bool> verifyOtp(String otp, {String? address, String? email}) async {
    _safeEmit(state.copyWith(status: AuthStatus.authenticating));

    try {
      final res = await remoteDataSource.verifyOtp(
        phone: state.pendingPhone ?? '9876543210',
        otpCode: otp,
        name: state.pendingName,
        email: email,
      );

      final token = res['access_token']?.toString();
      final customer = res['customer'] as Map<String, dynamic>?;
      final custId = customer?['id']?.toString() ?? 'CUST-${10000 + Random().nextInt(89999)}';
      final custName = customer?['name']?.toString() ?? state.pendingName ?? 'Valued Customer';
      final custPhone = customer?['phone']?.toString() ?? state.pendingPhone ?? '+91-9876543210';
      final custEmail = customer?['email']?.toString() ?? email ?? '${custName.toLowerCase().replaceAll(' ', '')}@haldiram.com';
      final selectedStore = customer?['selected_store_code']?.toString();

      final user = UserProfileModel(
        customerId: custId,
        name: custName,
        phone: custPhone,
        email: custEmail,
        deliveryAddress: (address != null && address.isNotEmpty)
            ? address
            : 'Flat 402, Royal Palms, Connaught Place, New Delhi',
        city: 'New Delhi',
        isLoggedIn: true,
      );

      await _saveUserToPrefs(user, token: token, selectedStoreCode: selectedStore);

      _safeEmit(state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        authToken: token,
        selectedStoreCode: selectedStore,
        pendingPhone: null,
        pendingName: null,
        generatedOtp: null,
        errorMessage: null,
      ));

      if (token != null && token.isNotEmpty) {
        fetchProfile();
      }

      return true;
    } catch (_) {
      // Local fallback for dev/test verification
      final isValid = otp == '1234' || otp == state.generatedOtp;
      if (!isValid) {
        _safeEmit(state.copyWith(
          status: AuthStatus.error,
          errorMessage: 'Incorrect OTP. Please enter 1234 or the code sent on WhatsApp.',
        ));
        return false;
      }

      final randomId = 'CUST-${10000 + Random().nextInt(89999)}';
      final user = UserProfileModel(
        customerId: randomId,
        name: state.pendingName ?? 'Valued Customer',
        phone: state.pendingPhone ?? '+91-9876543210',
        email: email ?? '${state.pendingName?.toLowerCase().replaceAll(' ', '') ?? 'user'}@haldiram.com',
        deliveryAddress: address ?? 'Flat 402, Royal Palms, Connaught Place, New Delhi',
        city: 'Delhi NCR',
        isLoggedIn: true,
      );

      await _saveUserToPrefs(user);

      _safeEmit(state.copyWith(
        status: AuthStatus.authenticated,
        user: user,
        pendingPhone: null,
        pendingName: null,
        generatedOtp: null,
        errorMessage: null,
      ));

      return true;
    }
  }

  Future<void> fetchProfile() async {
    if (!state.isLoggedIn) return;
    try {
      final res = await remoteDataSource.getProfile(phone: state.user.phone);
      final profileMap = (res['customer'] is Map<String, dynamic>)
          ? res['customer'] as Map<String, dynamic>
          : (res['profile'] is Map<String, dynamic>)
              ? res['profile'] as Map<String, dynamic>
              : res;

      final rawAddresses = (res['addresses'] ?? profileMap['addresses']) as List<dynamic>?;
      final parsedAddresses = rawAddresses
              ?.whereType<Map<String, dynamic>>()
              .map(SavedAddressModel.fromJson)
              .toList() ??
          state.savedAddresses;

      String updatedAddress = state.user.deliveryAddress;
      if (parsedAddresses.isNotEmpty) {
        final def = parsedAddresses.firstWhere(
          (a) => a.isDefault,
          orElse: () => parsedAddresses.first,
        );
        if (def.addressLine1.isNotEmpty) {
          updatedAddress = def.formattedAddress;
        }
      }

      final updatedUser = state.user.copyWith(
        customerId: profileMap['id']?.toString() ?? profileMap['customer_id']?.toString(),
        name: (profileMap['full_name'] ?? profileMap['name'])?.toString(),
        email: profileMap['email']?.toString(),
        deliveryAddress: updatedAddress,
        city: profileMap['city']?.toString(),
      );

      await _saveUserToPrefs(updatedUser);
      await _persistAddresses(parsedAddresses);
      _safeEmit(state.copyWith(
        user: updatedUser,
        savedAddresses: parsedAddresses,
        selectedStoreCode: profileMap['selected_store_code']?.toString(),
      ));
    } catch (_) {}
  }

  Future<bool> saveDeliveryAddress({
    required String label,
    required String addressLine1,
    String? landmark,
    required String city,
    required String postalCode,
    double? latitude,
    double? longitude,
    bool isDefault = true,
  }) async {
    final newAddr = SavedAddressModel(
      label: label,
      addressLine1: addressLine1,
      landmark: landmark ?? '',
      city: city,
      postalCode: postalCode,
      latitude: latitude,
      longitude: longitude,
      isDefault: isDefault,
    );

    bool syncedRemote = false;
    try {
      await remoteDataSource.saveAddress(
        phone: state.user.phone,
        addressLabel: label,
        fullAddress: addressLine1,
        landmark: landmark,
        city: city,
        pincode: postalCode,
        latitude: latitude,
        longitude: longitude,
        isDefault: isDefault,
      );
      syncedRemote = true;
    } catch (_) {}

    final updatedList = List<SavedAddressModel>.from(state.savedAddresses);
    if (isDefault) {
      for (int i = 0; i < updatedList.length; i++) {
        if (updatedList[i].isDefault) {
          updatedList[i] = SavedAddressModel(
            id: updatedList[i].id,
            label: updatedList[i].label,
            addressLine1: updatedList[i].addressLine1,
            landmark: updatedList[i].landmark,
            city: updatedList[i].city,
            postalCode: updatedList[i].postalCode,
            latitude: updatedList[i].latitude,
            longitude: updatedList[i].longitude,
            isDefault: false,
          );
        }
      }
    }
    updatedList.insert(0, newAddr);

    final updatedUser = isDefault
        ? state.user.copyWith(deliveryAddress: newAddr.formattedAddress, city: city)
        : state.user;

    await _saveUserToPrefs(updatedUser);
    await _persistAddresses(updatedList);
    _safeEmit(state.copyWith(
      user: updatedUser,
      savedAddresses: updatedList,
    ));

    return syncedRemote;
  }

  Future<void> quickLogin({
    required String phone,
    required String name,
    String? address,
    String? email,
  }) async {
    final cleanPhone = _normalizePhone(phone);
    final randomId = 'CUST-${10000 + Random().nextInt(89999)}';
    final user = UserProfileModel(
      customerId: randomId,
      name: name.trim().isEmpty ? 'Valued Customer' : name.trim(),
      phone: cleanPhone,
      email: email ?? '${name.toLowerCase().replaceAll(' ', '')}@haldiram.com',
      deliveryAddress: address ?? 'Flat 402, Royal Palms, Connaught Place, New Delhi',
      city: 'Delhi NCR',
      isLoggedIn: true,
    );

    await _saveUserToPrefs(user);
    _safeEmit(state.copyWith(
      status: AuthStatus.authenticated,
      user: user,
      errorMessage: null,
    ));
  }

  Future<void> updateProfile({
    String? name,
    String? phone,
    String? email,
    String? deliveryAddress,
    String? city,
  }) async {
    final updated = state.user.copyWith(
      name: name,
      phone: phone != null ? _normalizePhone(phone) : null,
      email: email,
      deliveryAddress: deliveryAddress,
      city: city,
    );

    // Call backend profile update
    try {
      await remoteDataSource.updateProfile(
        phone: updated.phone,
        name: updated.name,
        email: updated.email,
      );
    } catch (_) {}

    await _saveUserToPrefs(updated);
    _safeEmit(state.copyWith(user: updated));
  }

  Future<void> logout() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_kIsLoggedInKey);
      await prefs.remove(_kPhoneKey);
      await prefs.remove(_kNameKey);
      await prefs.remove(_kEmailKey);
      await prefs.remove(_kAddressKey);
      await prefs.remove(_kCityKey);
      await prefs.remove(_kCustomerIdKey);
      await prefs.remove(_kTokenKey);
    } catch (_) {}

    _safeEmit(const AuthState(
      status: AuthStatus.unauthenticated,
      user: UserProfileModel.defaultGuest,
    ));
  }

  String _normalizePhone(String raw) {
    String digits = raw.replaceAll(RegExp(r'\D'), '');
    if (digits.startsWith('91') && digits.length > 10) {
      digits = digits.substring(2);
    }
    if (digits.length > 10) {
      digits = digits.substring(digits.length - 10);
    }
    return '+91-$digits';
  }

  Future<void> _saveUserToPrefs(
    UserProfileModel user, {
    String? token,
    String? selectedStoreCode,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(_kIsLoggedInKey, true);
      await prefs.setString(_kPhoneKey, user.phone);
      await prefs.setString(_kNameKey, user.name);
      await prefs.setString(_kEmailKey, user.email);
      await prefs.setString(_kAddressKey, user.deliveryAddress);
      await prefs.setString(_kCityKey, user.city);
      await prefs.setString(_kCustomerIdKey, user.customerId);
      if (token != null) {
        await prefs.setString(_kTokenKey, token);
      }
      if (selectedStoreCode != null) {
        await prefs.setString(_kSelectedStoreCodeKey, selectedStoreCode);
      }
    } catch (_) {}
  }
}
