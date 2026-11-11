import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/providers/repository_providers.dart';
import '../../../../core/network/api_exception.dart';
import '../../../address/presentation/providers/address_provider.dart';
import '../../../cart/presentation/providers/cart_provider.dart';
import '../../domain/models/user_model.dart';

enum AuthStatus { unknown, guestNoAddress, guestWithAddress, authenticated }

class AuthState {
  final AuthStatus status;
  final UserModel? user;
  final bool isLoading;
  final String? errorMessage;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.isLoading = false,
    this.errorMessage,
  });

  AuthState copyWith({
    AuthStatus? status,
    UserModel? user,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
  }) {
    return AuthState(
      status: status ?? this.status,
      user: user ?? this.user,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

final authStateProvider = StateNotifierProvider<AuthNotifier, AuthState>((ref) {
  return AuthNotifier(ref);
});

class AuthNotifier extends StateNotifier<AuthState> {
  final Ref ref;
  int _authGeneration = 0;

  AuthNotifier(this.ref) : super(const AuthState()) {
    ref.listen<int>(sessionExpiryProvider, (previous, next) {
      if (previous != null && next > previous) {
        _handleSessionExpired();
      }
    });
    checkAuthStatus();
  }

  Future<void> _handleSessionExpired() async {
    ref.read(cartProvider.notifier).resetLocal();
    await ref.read(activeAddressProvider.notifier).loadActiveAddress();
    ref.invalidate(savedAddressesProvider);
    ref.read(homeDataRevisionProvider.notifier).state++;
    if (mounted) {
      state = const AuthState(
        status: AuthStatus.guestWithAddress,
        errorMessage: 'Your session has expired. Please sign in again.',
      );
    }
  }

  Future<void> checkAuthStatus() async {
    final generation = ++_authGeneration;
    state = state.copyWith(isLoading: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.getCurrentUser();
      if (!mounted || generation != _authGeneration) return;
      if (user != null) {
        state = AuthState(status: AuthStatus.authenticated, user: user);
        await ref.read(cartProvider.notifier).refresh();
      } else {
        state = const AuthState(status: AuthStatus.guestWithAddress);
      }
    } catch (e) {
      if (!mounted || generation != _authGeneration) return;
      final token = await ref.read(tokenStoreProvider).read();
      if (!mounted || generation != _authGeneration) return;
      state = token == null || token.isEmpty
          ? const AuthState(status: AuthStatus.guestWithAddress)
          : AuthState(
              status: AuthStatus.unknown,
              errorMessage: e is ApiException ? e.message : e.toString(),
            );
    }
  }

  Future<bool> login(String phone, String password) async {
    _authGeneration++;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.login(phone, password);
      String? migrationError;
      try {
        await ref
            .read(addressRepositoryProvider)
            .syncGuestAddress(
              defaultName: user.fullName,
              defaultPhone: user.phone,
            );
        await ref
            .read(activeAddressProvider.notifier)
            .loadActiveAddress(throwOnError: true);
        ref.invalidate(savedAddressesProvider);
        ref.read(homeDataRevisionProvider.notifier).state++;
      } catch (error) {
        migrationError = error is ApiException
            ? error.message
            : error.toString();
      }
      await ref.read(cartProvider.notifier).refresh();
      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
        errorMessage: migrationError,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is ApiException
            ? e.message
            : 'Invalid phone or password. Please try again.',
      );
      return false;
    }
  }

  Future<void> retryGuestAddressSync() async {
    final user = state.user;
    if (state.status != AuthStatus.authenticated || user == null) return;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref
          .read(addressRepositoryProvider)
          .syncGuestAddress(
            defaultName: user.fullName,
            defaultPhone: user.phone,
          );
      await ref
          .read(activeAddressProvider.notifier)
          .loadActiveAddress(throwOnError: true);
      ref.invalidate(savedAddressesProvider);
      ref.read(homeDataRevisionProvider.notifier).state++;
      state = AuthState(status: AuthStatus.authenticated, user: user);
    } catch (error) {
      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
        errorMessage: error is ApiException ? error.message : error.toString(),
      );
    }
  }

  Future<bool> register(
    String firstName,
    String lastName,
    String phone,
    String password,
    String otp, {
    String? referralId,
  }) async {
    _authGeneration++;
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      final repo = ref.read(authRepositoryProvider);
      final user = await repo.register(
        firstName,
        lastName,
        phone,
        password,
        otp,
        referralId: referralId,
      );
      state = AuthState(status: AuthStatus.authenticated, user: user);
      String? bootstrapWarning;
      try {
        await ref
            .read(addressRepositoryProvider)
            .syncGuestAddress(
              defaultName: user.fullName,
              defaultPhone: user.phone,
            );
        await ref
            .read(activeAddressProvider.notifier)
            .loadActiveAddress(throwOnError: true);
        ref.invalidate(savedAddressesProvider);
        await ref.read(cartProvider.notifier).refresh();
      } catch (error) {
        bootstrapWarning = error is ApiException
            ? error.message
            : error.toString();
      }
      state = AuthState(
        status: AuthStatus.authenticated,
        user: user,
        errorMessage: bootstrapWarning,
      );
      return true;
    } catch (e) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: e is ApiException
            ? e.message
            : 'Registration failed. Please try again.',
      );
      return false;
    }
  }

  Future<bool> sendRegistrationOtp(String phone) async {
    state = state.copyWith(isLoading: true, clearError: true);
    try {
      await ref.read(authRepositoryProvider).sendRegistrationOtp(phone);
      state = state.copyWith(isLoading: false, clearError: true);
      return true;
    } catch (error) {
      state = state.copyWith(
        isLoading: false,
        errorMessage: error is ApiException ? error.message : error.toString(),
      );
      return false;
    }
  }

  Future<void> clearError() async {
    state = state.copyWith(clearError: true);
  }

  Future<void> logout() async {
    _authGeneration++;
    state = state.copyWith(isLoading: true);
    final repo = ref.read(authRepositoryProvider);
    String? errorMessage;
    try {
      await repo.logout();
    } catch (error) {
      errorMessage = error is ApiException ? error.message : error.toString();
    } finally {
      await ref.read(tokenStoreProvider).clear();
      ref.read(cartProvider.notifier).resetLocal();
      await ref.read(activeAddressProvider.notifier).loadActiveAddress();
      ref.invalidate(savedAddressesProvider);
      state = AuthState(
        status: AuthStatus.guestWithAddress,
        errorMessage: errorMessage,
      );
    }
  }

  Future<void> updateProfile(UserModel updatedUser) async {
    final repo = ref.read(authRepositoryProvider);
    final user = await repo.updateProfile(updatedUser);
    state = state.copyWith(user: user);
  }
}
