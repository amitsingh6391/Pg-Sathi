import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../core/router/app_router.dart';
import '../../../core/services/post_login_redirect.dart';
import '../../../domain/entities/user.dart';
import '../../admin/screens/admin_intelligence_screen.dart';
import '../../admin/screens/admin_login_screen.dart';
import '../../core/app_ui_constants.dart';
import '../cubit/phone_auth_cubit.dart';
import '../cubit/phone_auth_state.dart';
import '../widgets/auth_brand_header.dart';
import '../widgets/role_selector.dart';

/// Phone authentication screen with OTP verification.
class PhoneAuthScreen extends StatefulWidget {
  const PhoneAuthScreen({super.key});

  @override
  State<PhoneAuthScreen> createState() => _PhoneAuthScreenState();
}

class _PhoneAuthScreenState extends State<PhoneAuthScreen> {
  final _phoneController = TextEditingController();
  final _otpController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  /// India country code - fixed prefix for all phone numbers.
  static const _countryCode = '+91';

  static const _resendSeconds = 30;
  Timer? _resendTimer;
  int _resendLeft = 0;

  /// Counter for hidden admin login trigger.
  int _logoTapCount = 0;
  DateTime? _lastLogoTap;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        context.read<PhoneAuthCubit>().checkAuthStatus();
      }
    });
  }

  @override
  void dispose() {
    _phoneController.dispose();
    _otpController.dispose();
    _resendTimer?.cancel();
    super.dispose();
  }

  void _startResendTimer() {
    _resendTimer?.cancel();
    setState(() => _resendLeft = _resendSeconds);
    _resendTimer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!mounted) {
        t.cancel();
        return;
      }
      setState(() => _resendLeft--);
      if (_resendLeft <= 0) t.cancel();
    });
  }

  /// Validates that phone number is exactly 10 digits.
  String? _validatePhoneNumber(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please enter your phone number';
    }
    if (value.length != 10) {
      return 'Phone number must be exactly 10 digits';
    }
    if (!RegExp(r'^\d{10}$').hasMatch(value)) {
      return 'Phone number must contain only digits';
    }
    return null;
  }

  /// Formats phone number with country code for Firebase.
  String _formatPhoneNumber(String rawNumber) {
    return '$_countryCode$rawNumber';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppUIConstants.background,
      body: SafeArea(
        child: BlocConsumer<PhoneAuthCubit, PhoneAuthState>(
          listener: (context, state) {
            state.mapOrNull(
              error: (errorState) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      errorState.failure.message ?? 'An error occurred',
                    ),
                    backgroundColor: AppUIConstants.error,
                  ),
                );
              },
              otpSent: (_) => _startResendTimer(),
              authenticated: (authState) {
                _navigateBasedOnRole(context, authState.user);
              },
              signedOut: (_) {
                // Stay on this screen after sign out
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Signed out successfully'),
                    backgroundColor: AppUIConstants.success,
                  ),
                );
              },
            );
          },
          builder: (context, state) {
            return state.map(
              initial: (s) => _buildPhoneInput(context, s.selectedRole),
              sendingOtp: (s) => _buildLoading('Sending OTP...'),
              otpSent: (s) => _buildOtpInput(context, s),
              verifyingOtp: (s) => _buildLoading('Verifying OTP...'),
              checkingAuth: (_) => _buildLoading('Checking authentication...'),
              authenticated: (s) => _buildLoading('Redirecting...'),
              signingOut: (_) => _buildLoading('Signing out...'),
              signedOut: (_) => _buildPhoneInput(context, UserRole.owner),
              error: (s) => _buildPhoneInput(context, s.selectedRole),
            );
          },
        ),
      ),
    );
  }

  Widget _buildLoading(String message) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const SizedBox(
            width: 32,
            height: 32,
            child: CircularProgressIndicator(
              strokeWidth: 2.6,
              color: AppUIConstants.primaryLight,
            ),
          ),
          const SizedBox(height: AppUIConstants.spacingLg),
          Text(
            message,
            style: AppUIConstants.labelMd.copyWith(
              color: AppUIConstants.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhoneInput(BuildContext context, UserRole selectedRole) {
    return SafeArea(
      child: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 32, 24, 24),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    GestureDetector(
                      onTap: _handleLogoTap,
                      child: Image.asset(
                        'assets/images/app_logo.png',
                        width: 56,
                        height: 56,
                        alignment: Alignment.centerLeft,
                      ),
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'Welcome back',
                      style: AppUIConstants.headingLg.copyWith(fontSize: 30),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Sign in with your phone number to continue.',
                      style: AppUIConstants.bodyMd,
                    ),
                    const SizedBox(height: 32),
                    Text(
                      'I am a',
                      style: AppUIConstants.labelMd.copyWith(
                        color: AppUIConstants.textPrimary,
                      ),
                    ),
                    const SizedBox(height: AppUIConstants.spacingSm),
                    RoleSelector(
                      selectedRole: selectedRole,
                      onChanged: (role) =>
                          context.read<PhoneAuthCubit>().setRole(role),
                    ),
                    const SizedBox(height: 28),
                    TextFormField(
                      controller: _phoneController,
                      autofocus: true,
                      style: AppUIConstants.bodyLg.copyWith(
                        fontSize: 18,
                        letterSpacing: 0.5,
                      ),
                      decoration: InputDecoration(
                        labelText: 'Mobile number',
                        hintText: '98765 43210',
                        prefixIcon: Padding(
                          padding: const EdgeInsets.only(left: 16, right: 10),
                          child: Text(
                            _countryCode,
                            style: AppUIConstants.bodyLg.copyWith(fontSize: 18),
                          ),
                        ),
                        prefixIconConstraints: const BoxConstraints(
                          minWidth: 0,
                        ),
                        counterText: '',
                      ),
                      keyboardType: TextInputType.phone,
                      maxLength: 10,
                      inputFormatters: [
                        FilteringTextInputFormatter.digitsOnly,
                        LengthLimitingTextInputFormatter(10),
                      ],
                      validator: _validatePhoneNumber,
                      autovalidateMode: AutovalidateMode.onUserInteraction,
                    ),
                    const SizedBox(height: 28),
                    ElevatedButton(
                      style: AppUIConstants.primaryButtonStyle.copyWith(
                        minimumSize: const WidgetStatePropertyAll(
                          Size.fromHeight(56),
                        ),
                      ),
                      onPressed: () {
                        if (_formKey.currentState?.validate() ?? false) {
                          final rawPhone = _phoneController.text.trim();
                          context.read<PhoneAuthCubit>().sendOtp(
                            _formatPhoneNumber(rawPhone),
                          );
                        }
                      },
                      child: const _CtaLabel(
                        label: 'Send OTP',
                        icon: Icons.arrow_forward_rounded,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          // Pinned to the bottom so the screen never looks empty below the form.
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 20),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.lock_outline_rounded,
                  size: 15,
                  color: AppUIConstants.textTertiary,
                ),
                const SizedBox(width: 6),
                Text(
                  'We send a 6-digit code to verify your number',
                  style: AppUIConstants.bodySm.copyWith(
                    color: AppUIConstants.textTertiary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOtpInput(BuildContext context, PhoneAuthOtpSent state) {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 40, 24, 32),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AuthBrandHeader(
            title: 'Verify your number',
            subtitle: 'Enter the 6-digit code sent to\n${state.phoneNumber}',
            onLogoTap: _handleLogoTap,
          ),
          const SizedBox(height: 40),
          TextField(
            controller: _otpController,
            decoration: InputDecoration(
              labelText: 'OTP code',
              hintText: '123456',
              hintStyle: AppUIConstants.statValue.copyWith(
                color: AppUIConstants.disabled,
                fontSize: 24,
                letterSpacing: 8,
                fontWeight: FontWeight.w500,
              ),
              prefixIcon: const Icon(
                Icons.lock_rounded,
                size: 20,
                color: AppUIConstants.primaryLight,
              ),
            ),
            keyboardType: TextInputType.number,
            maxLength: 6,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            textAlign: TextAlign.center,
            style: AppUIConstants.statValue.copyWith(
              fontSize: 24,
              letterSpacing: 8,
            ),
          ),
          const SizedBox(height: 24),
          ElevatedButton(
            style: AppUIConstants.primaryButtonStyle.copyWith(
              minimumSize: const WidgetStatePropertyAll(Size.fromHeight(54)),
            ),
            onPressed: () {
              final otp = _otpController.text.trim();
              if (otp.length == 6) {
                context.read<PhoneAuthCubit>().verifyOtp(otp);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Please enter 6-digit OTP')),
                );
              }
            },
            child: const _CtaLabel(
              label: 'Verify & continue',
              icon: Icons.check_rounded,
            ),
          ),
          const SizedBox(height: AppUIConstants.spacingSm),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              TextButton.icon(
                onPressed: () {
                  _otpController.clear();
                  context.read<PhoneAuthCubit>().goBackToPhoneInput();
                },
                icon: const Icon(Icons.arrow_back_rounded, size: 18),
                label: const Text('Change number'),
              ),
              TextButton.icon(
                onPressed: _resendLeft > 0
                    ? null
                    : () {
                        _otpController.clear();
                        context.read<PhoneAuthCubit>().resendOtp();
                      },
                icon: const Icon(Icons.redo_rounded, size: 18),
                label: Text(
                  _resendLeft > 0 ? 'Resend in ${_resendLeft}s' : 'Resend OTP',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  void _navigateBasedOnRole(BuildContext context, User user) {
    switch (user.role) {
      case UserRole.admin:
        // Admin users go to admin intelligence screen
        Navigator.of(context).pushReplacement(
          MaterialPageRoute(builder: (_) => const AdminIntelligenceScreen()),
        );
        break;
      case UserRole.owner:
        context.goToOwnerDashboard();
        break;
      case UserRole.student:
        final router = GoRouter.of(context);
        context.goToStudentHome(userId: user.id);
        final redirect = PostLoginRedirect.take();
        if (redirect != null) {
          WidgetsBinding.instance.addPostFrameCallback(
            (_) => router.push(redirect),
          );
        }
        break;
    }
  }

  /// Handles logo tap for hidden admin login.
  /// Tapping 7 times within 3 seconds opens admin login.
  void _handleLogoTap() {
    final now = DateTime.now();
    if (_lastLogoTap != null && now.difference(_lastLogoTap!).inSeconds > 3) {
      _logoTapCount = 0;
    }
    _lastLogoTap = now;
    _logoTapCount++;
    if (_logoTapCount >= 7) {
      _logoTapCount = 0;
      Navigator.of(
        context,
      ).push(MaterialPageRoute(builder: (_) => const AdminLoginScreen()));
    }
  }
}

/// Primary CTA content: label followed by a trailing icon, the convention
/// for "continue" actions.
class _CtaLabel extends StatelessWidget {
  const _CtaLabel({required this.label, required this.icon});

  final String label;
  final IconData icon;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: AppUIConstants.headingSm.copyWith(
            color: AppUIConstants.surface,
            fontSize: 16,
          ),
        ),
        const SizedBox(width: AppUIConstants.spacingSm),
        Icon(icon, size: 20),
      ],
    );
  }
}
