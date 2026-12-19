import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../app/router/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/lite/lite_plan.dart';
import '../../core/providers/app_state.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/iris_brand_logo.dart';
import '../../shared/components/iris_status_popup.dart';
import '../legal/legal_document_screen.dart';
import 'forgot_password_screen.dart';
import 'register_screen.dart';
import 'registration_payment_screen.dart';
import 'registration_status_screen.dart';

/// Screen 2 — Sign In / Login Screen
/// Matches official IRIS Construction Management ERP UI Specification:
/// Golden brand emblem, email/password inputs with field-level validation,
/// Remember me / Forgot Password, Deep emerald "Sign In" button, and popup notifications.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key, this.returnTo});

  /// Optional route/page to open after a successful login.
  final Widget? returnTo;

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();

  bool _obscurePassword = true;
  bool _rememberMe = true;
  bool _isSubmitting = false;
  bool _isPopupOpen = false;
  bool _submittedOnce = false;

  bool _emailTouched = false;
  bool _passwordTouched = false;
  String? _emailError;
  String? _passwordError;

  @override
  void initState() {
    super.initState();
    _emailFocus.addListener(() {
      if (!_emailFocus.hasFocus && mounted) {
        setState(() {
          _emailTouched = true;
          _emailError = _validateEmail(_emailController.text);
        });
      }
    });
    _passwordFocus.addListener(() {
      if (!_passwordFocus.hasFocus && mounted) {
        setState(() {
          _passwordTouched = true;
          _passwordError = _validatePassword(_passwordController.text);
        });
      }
    });
    // Logged-in users who open /login go to the dashboard.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final state = Provider.of<AppState>(context, listen: false);
      if (state.isAuthenticated || ApiService().isAuthenticated) {
        if (widget.returnTo != null) return;
        context.go(AppRoutes.dashboard);
      }
    });
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    super.dispose();
  }

  String? _validateEmail(String raw) {
    if (raw.isEmpty) return 'Please enter your email or username.';
    final trimmed = raw.trim();
    if (trimmed.isEmpty) return 'Email or username cannot be spaces only.';

    final digitsOnly = trimmed.replaceAll(RegExp(r'[\s\-\+\(\)]'), '');
    final isMobile = RegExp(r'^\d{10,15}$').hasMatch(digitsOnly);
    final emailRegex =
        RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
    final isEmail = emailRegex.hasMatch(trimmed);
    final isUsername = RegExp(r'^[A-Za-z0-9._\-]{3,64}$').hasMatch(trimmed);

    if (!isEmail && !isMobile && !isUsername) {
      return 'Please enter a valid email or username.';
    }
    return null;
  }

  String? _validatePassword(String raw) {
    if (raw.isEmpty) return 'Please enter your password.';
    if (raw.trim().isEmpty) return 'Password cannot be spaces only.';
    if (raw.length < 6) return 'Password must be at least 6 characters.';
    return null;
  }

  String _mapLoginError(Map<String, dynamic> result) {
    final status = result['statusCode'];
    final code = (result['code'] ?? '').toString();
    final raw = (result['message'] ?? '').toString();
    final lower = raw.toLowerCase();
    if (code == 'ORGANIZATION_PENDING_APPROVAL' ||
        result['organizationPendingApproval'] == true) {
      return raw.isNotEmpty
          ? raw
          : 'Your organisation is waiting for IRIS Super Admin approval.';
    }
    if (code == 'ORGANIZATION_REJECTED' ||
        result['organizationRejected'] == true) {
      return raw.isNotEmpty
          ? raw
          : 'Your organisation registration was not approved.';
    }
    if (code == 'EMAIL_NOT_CONFIRMED' ||
        lower.contains('confirm') ||
        lower.contains('verif')) {
      return raw;
    }
    if (status == 429 || lower.contains('too many')) {
      return 'Too many attempts, try again later';
    }
    if (status == 403 ||
        lower.contains('disabled') ||
        lower.contains('inactive') ||
        lower.contains('suspended')) {
      return 'Account disabled';
    }
    if (lower.contains('network') ||
        lower.contains('connect') ||
        lower.contains('timeout') ||
        status == null && lower.contains('unable to reach')) {
      return 'Network error';
    }
    // Never reveal whether email or password was wrong.
    return 'Invalid email or password';
  }

  Future<void> _showPopup({
    required IrisPopupTone tone,
    required String title,
    required String message,
    bool showResendVerification = false,
    VoidCallback? onClose,
  }) async {
    if (_isPopupOpen || !mounted) return;
    _isPopupOpen = true;
    try {
      await showIrisStatusPopup(
        context,
        tone: tone,
        title: title,
        message: message,
        secondaryLabel: showResendVerification ? 'Resend confirmation email' : null,
        onSecondaryPressed: showResendVerification ? _resendConfirmation : null,
      );
    } finally {
      _isPopupOpen = false;
      onClose?.call();
    }
  }

  Future<void> _resendConfirmation() async {
    final res = await ApiService().resendConfirmationEmail(_emailController.text.trim().toLowerCase());
    if (!mounted) return;
    await _showPopup(
      tone: res['success'] == true ? IrisPopupTone.info : IrisPopupTone.error,
      title: res['success'] == true ? 'Verification Email Sent' : 'Could Not Resend Email',
      message: '${res['message']}',
    );
  }

  Future<void> _handleLogin() async {
    // Sync guard before any await — prevents double submit.
    if (_isSubmitting) return;
    _isSubmitting = true;

    final rawEmail = _emailController.text;
    final rawPassword = _passwordController.text; // Do NOT silently trim password.
    final emailErr = _validateEmail(rawEmail);
    final passErr = _validatePassword(rawPassword);

    _submittedOnce = true;
    _emailTouched = true;
    _passwordTouched = true;
    _emailError = emailErr;
    _passwordError = passErr;

    if (emailErr != null) {
      _isSubmitting = false;
      if (mounted) setState(() {});
      _emailFocus.requestFocus();
      await _showPopup(
        tone: IrisPopupTone.warning,
        title: 'Sign-In Details Required',
        message: (emailErr.startsWith('Please enter your email') && passErr != null)
            ? 'Please enter your email and password.'
            : emailErr,
      );
      return;
    }

    if (passErr != null) {
      _isSubmitting = false;
      if (mounted) setState(() {});
      _passwordFocus.requestFocus();
      await _showPopup(
        tone: IrisPopupTone.warning,
        title: 'Password Required',
        message: passErr,
      );
      return;
    }

    // Release focus via nodes (not FocusScope.unfocus on web), then mark read-only.
    _emailFocus.unfocus();
    _passwordFocus.unfocus();
    await Future<void>.delayed(Duration.zero);
    if (!mounted) {
      _isSubmitting = false;
      return;
    }

    final trimmedIdentifier = rawEmail.trim();
    final normalizedIdentifier = trimmedIdentifier.contains('@')
        ? trimmedIdentifier.toLowerCase()
        : trimmedIdentifier;

    setState(() {});

    try {
      final appState = Provider.of<AppState>(context, listen: false);
      final result = await appState.login(
        normalizedIdentifier,
        rawPassword,
        rememberMe: _rememberMe,
      );

      if (!mounted) return;
      setState(() => _isSubmitting = false);

      if (result['success'] == true) {
        if (widget.returnTo != null) {
          Navigator.of(context).pushReplacement(
            MaterialPageRoute(builder: (_) => widget.returnTo!),
          );
        } else {
          String? from;
          try {
            from = GoRouterState.of(context).uri.queryParameters['from'];
          } catch (_) {
            from = null;
          }
          context.go(AppRoutes.sanitizeRedirectTarget(from));
        }
        return;
      }

      if (result['registrationPaymentRequired'] == true ||
          result['code'] == 'REGISTRATION_PAYMENT_REQUIRED') {
        final api = ApiService();
        var token = result['paymentAccessToken']?.toString() ??
            await api.readStoredRegistrationPaymentToken();
        if (token == null || token.isEmpty) {
          final order = await api.createRegistrationPaymentOrder();
          if (order['success'] == true) {
            token = order['paymentAccessToken']?.toString();
          }
        }
        if (!mounted) return;
        await Navigator.of(context).push(
          MaterialPageRoute(
            builder: (_) => RegistrationPaymentScreen(
              email: normalizedIdentifier,
              paymentAccessToken: token,
              resumeWithSession: true,
            ),
          ),
        );
        return;
      }

      if (result['organizationPendingApproval'] == true ||
          result['code'] == 'ORGANIZATION_PENDING_APPROVAL') {
        if (!mounted) return;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RegistrationStatusScreen(
              mode: RegistrationStatusMode.pendingApproval,
              email: normalizedIdentifier,
              rejectionReason: null,
            ),
          ),
        );
        return;
      }

      if (result['organizationRejected'] == true ||
          result['code'] == 'ORGANIZATION_REJECTED') {
        if (!mounted) return;
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute(
            builder: (_) => RegistrationStatusScreen(
              mode: RegistrationStatusMode.rejected,
              email: normalizedIdentifier,
              rejectionReason: (result['message'] ?? '').toString(),
            ),
          ),
        );
        return;
      }

      if (result['code'] == 'WEB_ACCESS_BLOCKED') {
        await _showPopup(
          tone: IrisPopupTone.warning,
          title: 'Mobile app required',
          message: (result['message'] ??
                  'Site Engineer access is available only through the IRIS mobile application. Please sign in using your registered mobile app account.')
              .toString(),
        );
        return;
      }

      final mapped = _mapLoginError(result);
      final lower = mapped.toLowerCase();
      if (lower.contains('confirm') || lower.contains('verif')) {
        await _showPopup(
          tone: IrisPopupTone.warning,
          title: 'Email Verification Pending',
          message:
              'Please verify your email before signing in. Check your inbox for the verification link.',
          showResendVerification: true,
        );
      } else if (mapped == 'Account disabled') {
        await _showPopup(
          tone: IrisPopupTone.warning,
          title: 'Account disabled',
          message: 'Account disabled',
        );
      } else if (mapped.startsWith('Too many attempts')) {
        await _showPopup(
          tone: IrisPopupTone.warning,
          title: 'Too many attempts',
          message: 'Too many attempts, try again later',
        );
      } else if (mapped == 'Network error') {
        await _showPopup(
          tone: IrisPopupTone.error,
          title: 'Network error',
          message: 'Network error',
        );
      } else {
        await _showPopup(
          tone: IrisPopupTone.error,
          title: 'Authentication Failed',
          message: 'Invalid email or password',
        );
      }
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        await _showPopup(
          tone: IrisPopupTone.error,
          title: 'Network error',
          message: 'Network error',
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final emailValid = (_emailTouched || _submittedOnce) &&
        _emailError == null &&
        _emailController.text.trim().isNotEmpty;
    final passwordValid = (_passwordTouched || _submittedOnce) &&
        _passwordError == null &&
        _passwordController.text.isNotEmpty;

    return Scaffold(
      backgroundColor: Colors.white,
      // Keeps physical size stable while the OSK opens/closes on Flutter web.
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Stack(
          children: [
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              height: 120,
              child: Opacity(
                opacity: 0.05,
                child: Icon(
                  Icons.foundation_rounded,
                  size: 160,
                  color: AppColors.primary,
                ),
              ),
            ),
            Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 460),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Center(
                        child: IrisBrandLogo(
                          size: 64,
                          isDarkBackground: false,
                          showSubtitle: false,
                          isVertical: true,
                        ),
                      ),
                      const SizedBox(height: 20),
                      const Text(
                        'IRIS Construction',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 22,
                          fontWeight: FontWeight.w800,
                          color: AppColors.textPrimary,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'Sign in as Organisation Admin or Team Member',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 28),

                      // Email / Username Label + Input
                      const Text(
                        'Email or username *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _emailError != null
                                ? const Color(0xFFDC2626)
                                : (emailValid ? const Color(0xFF16A34A) : AppColors.border),
                            width: _emailError != null ? 1.4 : 1.0,
                          ),
                        ),
                        child: TextField(
                          controller: _emailController,
                          focusNode: _emailFocus,
                          readOnly: _isSubmitting,
                          keyboardType: TextInputType.emailAddress,
                          textInputAction: TextInputAction.next,
                          autocorrect: false,
                          enableSuggestions: false,
                          onSubmitted: _isSubmitting ? null : (_) => _passwordFocus.requestFocus(),
                          onChanged: _isSubmitting
                              ? null
                              : (v) {
                                  if (_emailTouched || _submittedOnce) {
                                    setState(() => _emailError = _validateEmail(v));
                                  }
                                },
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              Icons.person_outline_rounded,
                              color: _emailError != null ? const Color(0xFFDC2626) : AppColors.textSecondary,
                              size: 20,
                            ),
                            hintText: 'you@company.com or username',
                            hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                        ),
                      ),
                      if (_emailError != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          _emailError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),

                      // Password Label + Input
                      const Text(
                        'Password *',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1E293B),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: _passwordError != null
                                ? const Color(0xFFDC2626)
                                : (passwordValid ? const Color(0xFF16A34A) : AppColors.border),
                            width: _passwordError != null ? 1.4 : 1.0,
                          ),
                        ),
                        child: TextField(
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          readOnly: _isSubmitting,
                          obscureText: _obscurePassword,
                          textInputAction: TextInputAction.done,
                          onSubmitted: _isSubmitting ? null : (_) => _handleLogin(),
                          onChanged: _isSubmitting
                              ? null
                              : (v) {
                                  if (_passwordTouched || _submittedOnce) {
                                    setState(() => _passwordError = _validatePassword(v));
                                  }
                                },
                          decoration: InputDecoration(
                            prefixIcon: Icon(
                              Icons.lock_outline_rounded,
                              color: _passwordError != null ? const Color(0xFFDC2626) : AppColors.textSecondary,
                              size: 20,
                            ),
                            suffixIcon: IconButton(
                              tooltip: _obscurePassword ? 'Show password' : 'Hide password',
                              icon: Icon(
                                _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                                color: AppColors.textSecondary,
                                size: 20,
                              ),
                              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                            ),
                            hintText: '••••••••',
                            hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 14),
                            border: InputBorder.none,
                            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                          ),
                        ),
                      ),
                      if (_passwordError != null) ...[
                        const SizedBox(height: 5),
                        Text(
                          _passwordError!,
                          style: const TextStyle(
                            fontSize: 12,
                            color: Color(0xFFDC2626),
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),

                      // Remember Me & Forgot Password
                      Wrap(
                        alignment: WrapAlignment.spaceBetween,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 8,
                        runSpacing: 4,
                        children: [
                          Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: 22,
                                height: 22,
                                child: Checkbox(
                                  value: _rememberMe,
                                  activeColor: AppColors.primary,
                                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                  onChanged: _isSubmitting ? null : (val) => setState(() => _rememberMe = val ?? false),
                                ),
                              ),
                              const SizedBox(width: 8),
                              const Flexible(
                                child: Text(
                                  'Remember me',
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(fontSize: 13, color: AppColors.textSecondary),
                                ),
                              ),
                            ],
                          ),
                          GestureDetector(
                            onTap: _isSubmitting
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                                    );
                                  },
                            child: const Text(
                              'Forgot Password?',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: AppColors.primary,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 24),

                      // Sign In Button
                      SizedBox(
                        width: double.infinity,
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _handleLogin,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF075B43),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.2),
                                )
                              : const Text(
                                  'Sign In',
                                  style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                ),
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Register link
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          const Text(
                            'Need an account for your organization? ',
                            style: TextStyle(
                              fontSize: 13,
                              color: AppColors.textSecondary,
                            ),
                          ),
                          GestureDetector(
                            onTap: _isSubmitting
                                ? null
                                : () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(builder: (_) => const RegisterScreen()),
                                    );
                                  },
                              child: const Text(
                                'Register Here',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.bold,
                                  color: Color(0xFF1D5CE5),
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      Wrap(
                        alignment: WrapAlignment.center,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        spacing: 12,
                        runSpacing: 4,
                        children: [
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const TermsConditionsScreen()),
                            ),
                            child: const Text(
                              'Terms & Conditions',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          const Text('•', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          GestureDetector(
                            onTap: () => Navigator.push(
                              context,
                              MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
                            ),
                            child: const Text(
                              'Privacy Policy',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                          const Text('•', style: TextStyle(fontSize: 12, color: AppColors.textMuted)),
                          GestureDetector(
                            onTap: () => launchUrl(
                              Uri.parse(LitePlan.deleteAccountUrl),
                              mode: LaunchMode.externalApplication,
                            ),
                            child: const Text(
                              'Delete Account',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.textSecondary,
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
