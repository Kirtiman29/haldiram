import 'package:flutter_test/flutter_test.dart';
import 'package:haldiram/presentation/blocs/auth/auth_cubit.dart';
import 'package:haldiram/presentation/blocs/auth/auth_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('AuthCubit Clean Architecture Tests', () {
    late AuthCubit authCubit;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      authCubit = AuthCubit();
    });

    tearDown(() {
      authCubit.close();
    });

    test('Initial state is unauthenticated or guest', () {
      expect(authCubit.state.isLoggedIn, false);
      expect(authCubit.state.user.name.isNotEmpty, true);
    });

    test('sendOtp emits authenticating then otpSent with normalized phone', () async {
      await authCubit.sendOtp(phone: '9876543210', name: 'Test User');
      expect(authCubit.state.status, AuthStatus.otpSent);
      expect(authCubit.state.pendingPhone, '+91-9876543210');
      expect(authCubit.state.pendingName, 'Test User');
    });

    test('verifyOtp with incorrect OTP emits error', () async {
      await authCubit.sendOtp(phone: '9876543210', name: 'Test User');
      final result = await authCubit.verifyOtp('9999');
      expect(result, false);
      expect(authCubit.state.status, AuthStatus.error);
      expect(authCubit.state.errorMessage, contains('Incorrect OTP'));
    });

    test('verifyOtp with 1234 emits authenticated and saves user', () async {
      await authCubit.sendOtp(phone: '9876543210', name: 'Kirtiman Sharma');
      final result = await authCubit.verifyOtp('1234', address: 'Connaught Place, New Delhi');
      expect(result, true);
      expect(authCubit.state.status, AuthStatus.authenticated);
      expect(authCubit.state.isLoggedIn, true);
      expect(authCubit.state.user.name, 'Kirtiman Sharma');
      expect(authCubit.state.user.phone, '+91-9876543210');
      expect(authCubit.state.user.deliveryAddress, 'Connaught Place, New Delhi');
    });

    test('updateProfile updates fields and persists', () async {
      await authCubit.quickLogin(phone: '9876543210', name: 'Rahul');
      expect(authCubit.state.user.name, 'Rahul');

      await authCubit.updateProfile(name: 'Rahul Verma', city: 'Mumbai');
      expect(authCubit.state.user.name, 'Rahul Verma');
      expect(authCubit.state.user.city, 'Mumbai');
    });

    test('logout clears user session', () async {
      await authCubit.quickLogin(phone: '9876543210', name: 'Rahul');
      expect(authCubit.state.isLoggedIn, true);

      await authCubit.logout();
      expect(authCubit.state.isLoggedIn, false);
      expect(authCubit.state.status, AuthStatus.unauthenticated);
    });
  });
}
