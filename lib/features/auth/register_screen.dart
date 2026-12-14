import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/iris_brand_logo.dart';
import '../../shared/components/iris_status_popup.dart';
import '../legal/legal_document_screen.dart';
import 'forgot_password_screen.dart';
import 'registration_payment_screen.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _scrollController = ScrollController();

  final _orgController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _orgFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _passwordFocus = FocusNode();
  final _confirmFocus = FocusNode();

  final _orgKey = GlobalKey();
  final _nameKey = GlobalKey();
  final _emailKey = GlobalKey();
  final _passwordKey = GlobalKey();
  final _confirmKey = GlobalKey();
  final _termsKey = GlobalKey();

  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _agreeTerms = false;
  bool _isSubmitting = false;
  bool _isPopupOpen = false;
  bool _submittedOnce = false;

  final Set<String> _touched = {};
  final Map<String, String?> _errors = {};
  late final TapGestureRecognizer _termsRecognizer;
  late final TapGestureRecognizer _privacyRecognizer;

  @override
  void initState() {
    super.initState();
    _termsRecognizer = TapGestureRecognizer()
      ..onTap = () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const TermsConditionsScreen()),
        );
      };
    _privacyRecognizer = TapGestureRecognizer()
      ..onTap = () {
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => const PrivacyPolicyScreen()),
        );
      };
    _attachBlur('org', _orgFocus);
    _attachBlur('name', _nameFocus);
    _attachBlur('email', _emailFocus);
    _attachBlur('password', _passwordFocus);
    _attachBlur('confirm', _confirmFocus);
  }

  void _attachBlur(String key, FocusNode node) {
    node.addListener(() {
      if (!node.hasFocus && mounted) {
        setState(() {
          _touched.add(key);
          _errors[key] = _validateField(key);
        });
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _orgController.dispose();
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _orgFocus.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _passwordFocus.dispose();
    _confirmFocus.dispose();
    _termsRecognizer.dispose();
    _privacyRecognizer.dispose();
    super.dispose();
  }

  String? _validateField(String key) {
    switch (key) {
      case 'org':
        final v = _orgController.text.trim();
        if (v.isEmpty) return 'Please enter your organization or company name.';
        if (v.length < 2) return 'Organization name must be at least 2 characters.';
        return null;
      case 'name':
        final v = _fullNameController.text.trim();
        if (v.isEmpty) return 'Please enter the administrator full name.';
        if (v.length < 2) return 'Administrator name must be at least 2 characters.';
        return null;
      case 'email':
        final v = _emailController.text.trim();
        if (v.isEmpty) return 'Please enter a valid email address.';
        final emailRegex = RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
        if (!emailRegex.hasMatch(v)) {
          return 'Please enter a valid email address.';
        }
        return null;
      case 'password':
        final v = _passwordController.text;
        if (v.isEmpty) return 'Please enter a password.';
        final hasUpper = RegExp(r'[A-Z]').hasMatch(v);
        final hasLower = RegExp(r'[a-z]').hasMatch(v);
        final hasDigit = RegExp(r'[0-9]').hasMatch(v);
        if (v.length < 8 || !hasUpper || !hasLower || !hasDigit) {
          return 'Password must be 8+ characters with uppercase, lowercase, and a number.';
        }
        return null;
      case 'confirm':
        final v = _confirmPasswordController.text;
        if (v.isEmpty) return 'Please confirm your password.';
        if (v != _passwordController.text) return 'Passwords do not match.';
        return null;
      case 'terms':
        return _agreeTerms ? null : 'Please accept the Terms of Service and Privacy Policy.';
      default:
        return null;
    }
  }

  void _onFieldChanged(String key) {
    if (_touched.contains(key) || _submittedOnce) {
      setState(() {
        _errors[key] = _validateField(key);
        if (key == 'password' && (_touched.contains('confirm') || _submittedOnce)) {
          _errors['confirm'] = _validateField('confirm');
        }
      });
    }
  }

  Future<void> _showPopup({
    required IrisPopupTone tone,
    required String title,
    required String message,
    bool showAccountActions = false,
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
        primaryLabel: showAccountActions ? 'Sign In Now' : 'OK',
        onPrimaryPressed: showAccountActions ? () => Navigator.pop(context) : null,
        secondaryLabel: showAccountActions ? 'Reset Password' : null,
        onSecondaryPressed: showAccountActions
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const ForgotPasswordScreen()),
                )
            : null,
      );
    } finally {
      _isPopupOpen = false;
      onClose?.call();
    }
  }

  /// Flutter web asserts if a focused TextField is disabled/detached while the
  /// text-editing DOM strategy is still active. Settle focus before rebuilds.
  Future<void> _releaseTextFocusSafely() async {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || !primary.hasFocus) return;
    // On web, avoid FocusScope.unfocus() mid-frame — release via focus nodes.
    _orgFocus.unfocus();
    _nameFocus.unfocus();
    _emailFocus.unfocus();
    _passwordFocus.unfocus();
    _confirmFocus.unfocus();
    await SchedulerBinding.instance.endOfFrame;
    if (kIsWeb) {
      await Future<void>.delayed(const Duration(milliseconds: 40));
    }
  }

  Future<void> _openPaymentScreen({
    required String email,
    required String fullName,
    required String organizationName,
    required String paymentAccessToken,
  }) async {
    await _releaseTextFocusSafely();
    if (!mounted) return;
    // Defer route swap one frame so web text-editing strategy can deactivate.
    await SchedulerBinding.instance.endOfFrame;
    if (!mounted) return;
    await Navigator.of(context).pushReplacement(
      MaterialPageRoute(
        builder: (_) => RegistrationPaymentScreen(
          email: email,
          fullName: fullName,
          organizationName: organizationName,
          paymentAccessToken: paymentAccessToken,
        ),
      ),
    );
  }

  Future<void> _handleRegister() async {
    // Sync guard before any await — prevents double POST from rapid taps.
    if (_isSubmitting) return;
    _isSubmitting = true;

    const orderedKeys = ['org', 'name', 'email', 'password', 'confirm', 'terms'];
    final keyMap = <String, GlobalKey>{
      'org': _orgKey,
      'name': _nameKey,
      'email': _emailKey,
      'password': _passwordKey,
      'confirm': _confirmKey,
      'terms': _termsKey,
    };

    // Snapshot values before focus/UI changes.
    final orgName = _orgController.text.trim();
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final termsAccepted = _agreeTerms;

    String? firstInvalidKey;
    for (final key in orderedKeys) {
      _touched.add(key);
      final err = _validateField(key);
      _errors[key] = err;
      firstInvalidKey ??= err != null ? key : null;
    }
    _submittedOnce = true;

    if (firstInvalidKey != null) {
      _isSubmitting = false;
      if (mounted) setState(() {});
      final targetCtx = keyMap[firstInvalidKey]?.currentContext;
      if (targetCtx != null) {
        await Scrollable.ensureVisible(
          targetCtx,
          duration: const Duration(milliseconds: 260),
          alignment: 0.2,
        );
      }
      final warningMsg = firstInvalidKey == 'confirm' &&
              _errors['confirm'] == 'Passwords do not match.'
          ? 'Passwords do not match. Please re-enter and confirm your password.'
          : firstInvalidKey == 'terms'
              ? 'Terms and conditions are not accepted. Please accept them to continue.'
              : 'Required or invalid fields need attention. Please review the highlighted fields.';
      await _showPopup(
        tone: IrisPopupTone.warning,
        title: 'Review Registration Details',
        message: warningMsg,
      );
      return;
    }

    // Release focus BEFORE marking fields read-only (web text-editing assert).
    await _releaseTextFocusSafely();
    if (!mounted) {
      _isSubmitting = false;
      return;
    }
    setState(() {});

    try {
      final res = await ApiService().register(
        fullName: fullName,
        email: email,
        password: password,
        organizationName: orgName,
        termsAccepted: termsAccepted,
      );

      if (!mounted) return;

      if (res['success'] != true) {
        setState(() => _isSubmitting = false);
        final msg =
            (res['message'] ?? 'Registration failed. Please try again.').toString();
        final isDuplicate = msg.toLowerCase().contains('already exists') ||
            msg.toLowerCase().contains('already registered');
        await _showPopup(
          tone: IrisPopupTone.error,
          title: isDuplicate ? 'Account Already Exists' : 'Registration Failed',
          message: msg,
          showAccountActions: isDuplicate,
        );
        return;
      }

      // Required mobile flow: register → ₹500 payment → email verification → sign-in.
      final paymentToken = res['paymentAccessToken']?.toString();
      final needsPayment = res['paymentRequired'] == true ||
          (paymentToken != null && paymentToken.isNotEmpty);
      if (needsPayment) {
        if (paymentToken == null || paymentToken.isEmpty) {
          setState(() => _isSubmitting = false);
          await _showPopup(
            tone: IrisPopupTone.error,
            title: 'Payment Session Missing',
            message:
                'Your account was created, but the ₹500 payment session could not be started. Sign in and open registration payment to retry.',
          );
          if (mounted) Navigator.pop(context);
          return;
        }
        // Keep submitting=true through navigation so the button cannot fire again.
        await _openPaymentScreen(
          email: email.toLowerCase(),
          fullName: fullName,
          organizationName: orgName,
          paymentAccessToken: paymentToken,
        );
        return;
      }

      setState(() => _isSubmitting = false);
      await _showPopup(
        tone: IrisPopupTone.info,
        title: 'Verify Your Email',
        message:
            'Organization registered successfully! A verification link has been sent to $email. Please check your inbox before signing in.',
        onClose: () {
          if (mounted) Navigator.pop(context);
        },
      );
    } catch (_) {
      if (mounted) {
        setState(() => _isSubmitting = false);
        await _showPopup(
          tone: IrisPopupTone.error,
          title: 'Network Connection Failed',
          message:
              'Registration could not be completed. Check your internet connection and try again.',
        );
      } else {
        _isSubmitting = false;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: AppColors.textPrimary, size: 20),
          onPressed: _isSubmitting ? null : () => Navigator.pop(context),
        ),
        title: const Text(
          'Register Organization',
          style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: AppColors.textPrimary),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: SingleChildScrollView(
              controller: _scrollController,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Center(child: IrisBrandLogo(size: 58, showSubtitle: false)),
                  const SizedBox(height: 12),
                  const Text(
                    'Register Your Organization',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 21,
                      fontWeight: FontWeight.w900,
                      color: Color(0xFF0F172A),
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'IRIS AI — Construction Management ERP',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
                  ),
                  const SizedBox(height: 18),

                  // Single Card containing all registration fields, consent, and submit action
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const Text(
                          'Organization & Administrator',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          fieldKey: _orgKey,
                          label: 'Organization / Company Name',
                          required: true,
                          fieldName: 'org',
                          controller: _orgController,
                          focusNode: _orgFocus,
                          hintText: 'e.g. Apex Civil Engineering',
                          icon: Icons.business_outlined,
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          fieldKey: _nameKey,
                          label: 'Administrator Full Name',
                          required: true,
                          fieldName: 'name',
                          controller: _fullNameController,
                          focusNode: _nameFocus,
                          hintText: 'Enter full name',
                          icon: Icons.person_outline_rounded,
                          keyboardType: TextInputType.name,
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          fieldKey: _emailKey,
                          label: 'Work Email Address',
                          required: true,
                          fieldName: 'email',
                          controller: _emailController,
                          focusNode: _emailFocus,
                          hintText: 'you@company.com',
                          icon: Icons.mail_outline_rounded,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),
                        const Divider(height: 1, color: AppColors.border),
                        const SizedBox(height: 14),
                        const Text(
                          'Account Security',
                          style: TextStyle(fontSize: 14.5, fontWeight: FontWeight.bold, color: Color(0xFF0F172A)),
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          fieldKey: _passwordKey,
                          label: 'Password',
                          required: true,
                          fieldName: 'password',
                          controller: _passwordController,
                          focusNode: _passwordFocus,
                          hintText: '8+ chars, upper, lower & number',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscurePassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscurePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                          ),
                        ),
                        const SizedBox(height: 12),
                        _buildLabeledField(
                          fieldKey: _confirmKey,
                          label: 'Confirm Password',
                          required: true,
                          fieldName: 'confirm',
                          controller: _confirmPasswordController,
                          focusNode: _confirmFocus,
                          hintText: 'Re-enter your password',
                          icon: Icons.lock_outline_rounded,
                          obscureText: _obscureConfirmPassword,
                          suffixIcon: IconButton(
                            icon: Icon(
                              _obscureConfirmPassword ? Icons.visibility_outlined : Icons.visibility_off_outlined,
                              color: AppColors.textSecondary,
                              size: 20,
                            ),
                            onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
                          ),
                        ),
                        const SizedBox(height: 14),
                        Column(
                          key: _termsKey,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.center,
                              children: [
                                SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: Checkbox(
                                    value: _agreeTerms,
                                    activeColor: const Color(0xFF0E382F),
                                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(4)),
                                    onChanged: _isSubmitting
                                        ? null
                                        : (val) {
                                            setState(() {
                                              _agreeTerms = val ?? false;
                                              _touched.add('terms');
                                              _errors['terms'] = _validateField('terms');
                                            });
                                          },
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: RichText(
                                    text: TextSpan(
                                      style: const TextStyle(fontSize: 12.5, color: AppColors.textSecondary, height: 1.4),
                                      children: [
                                        const TextSpan(text: 'I accept the '),
                                        TextSpan(
                                          text: 'Terms & Conditions',
                                          recognizer: _termsRecognizer,
                                          style: const TextStyle(
                                            color: Color(0xFF1D5CE5),
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: ' and '),
                                        TextSpan(
                                          text: 'Privacy Policy',
                                          recognizer: _privacyRecognizer,
                                          style: const TextStyle(
                                            color: Color(0xFF1D5CE5),
                                            fontWeight: FontWeight.w600,
                                            decoration: TextDecoration.underline,
                                          ),
                                        ),
                                        const TextSpan(text: ' '),
                                        const TextSpan(
                                          text: '*',
                                          style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            if (_errors['terms'] != null) ...[
                              const SizedBox(height: 6),
                              Text(
                                _errors['terms']!,
                                style: const TextStyle(fontSize: 12, color: Color(0xFFDC2626), fontWeight: FontWeight.w500),
                              ),
                            ],
                          ],
                        ),
                        const SizedBox(height: 18),
                        SizedBox(
                          height: 50,
                          child: ElevatedButton(
                            onPressed: _isSubmitting ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF0E382F),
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
                                    'Register Organization',
                                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),

                  Wrap(
                    alignment: WrapAlignment.center,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      const Text('Already have an account? ', style: TextStyle(fontSize: 14, color: AppColors.textSecondary)),
                      GestureDetector(
                        onTap: _isSubmitting ? null : () => Navigator.pop(context),
                        child: const Text(
                          'Sign In',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: Color(0xFF1D5CE5),
                            decoration: TextDecoration.underline,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledField({
    Key? fieldKey,
    required String label,
    required bool required,
    required String fieldName,
    required TextEditingController controller,
    required FocusNode focusNode,
    required String hintText,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    bool obscureText = false,
    Widget? suffixIcon,
  }) {
    final err = _errors[fieldName];
    final hasInteracted = _touched.contains(fieldName) || _submittedOnce;
    final isValid = hasInteracted && err == null && controller.text.trim().isNotEmpty;
    final borderColor = err != null
        ? const Color(0xFFDC2626)
        : (isValid ? const Color(0xFF16A34A) : AppColors.border);

    return Column(
      key: fieldKey,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        RichText(
          text: TextSpan(
            text: label,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: Color(0xFF1E293B),
            ),
            children: [
              if (required)
                const TextSpan(
                  text: ' *',
                  style: TextStyle(color: Color(0xFFDC2626), fontWeight: FontWeight.bold),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: borderColor, width: err != null ? 1.4 : 1.0),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            // Keep enabled=true on web while submitting — disabling a focused
            // field detaches the text-editing DOM strategy and asserts.
            readOnly: _isSubmitting,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: _isSubmitting ? null : (_) => _onFieldChanged(fieldName),
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              prefixIcon: Icon(
                icon,
                color: err != null ? const Color(0xFFDC2626) : AppColors.textSecondary,
                size: 20,
              ),
              suffixIcon: suffixIcon,
              hintText: hintText,
              hintStyle: const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
            ),
          ),
        ),
        if (err != null) ...[
          const SizedBox(height: 5),
          Text(
            err,
            style: const TextStyle(
              fontSize: 12,
              color: Color(0xFFDC2626),
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ],
    );
  }
}
