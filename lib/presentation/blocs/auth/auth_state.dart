import 'package:equatable/equatable.dart';
import '../../../domain/models/user_profile.dart';

enum AuthStatus { initial, unauthenticated, authenticating, otpSent, authenticated, error }

class AuthState extends Equatable {
  final AuthStatus status;
  final UserProfileModel user;
  final String? authToken;
  final String? selectedStoreCode;
  final List<SavedAddressModel> savedAddresses;
  final String? pendingPhone;
  final String? pendingName;
  final String? generatedOtp;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.initial,
    this.user = UserProfileModel.defaultGuest,
    this.authToken,
    this.selectedStoreCode,
    this.savedAddresses = const [],
    this.pendingPhone,
    this.pendingName,
    this.generatedOtp,
    this.errorMessage,
  });

  bool get isLoggedIn => user.isLoggedIn;

  AuthState copyWith({
    AuthStatus? status,
    UserProfileModel? user,
    String? authToken,
    String? selectedStoreCode,
    List<SavedAddressModel>? savedAddresses,
    String? pendingPhone,
    String? pendingName,
    String? generatedOtp,
    String? errorMessage,
    bool clearAuthToken = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      authToken: clearAuthToken ? null : (authToken ?? this.authToken),
      selectedStoreCode: selectedStoreCode ?? this.selectedStoreCode,
      savedAddresses: savedAddresses ?? this.savedAddresses,
      pendingPhone: pendingPhone ?? this.pendingPhone,
      pendingName: pendingName ?? this.pendingName,
      generatedOtp: generatedOtp ?? this.generatedOtp,
      errorMessage: errorMessage,
    );
  }

  @override
  List<Object?> get props => [
        status,
        user,
        authToken,
        selectedStoreCode,
        savedAddresses,
        pendingPhone,
        pendingName,
        generatedOtp,
        errorMessage,
      ];
}
