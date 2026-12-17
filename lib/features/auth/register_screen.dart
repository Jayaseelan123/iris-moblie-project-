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

/// Multi-step organisation registration:
/// Details → Review → Registration fee → Submit → Payment gateway.
///
/// Only fields supported by `POST /api/v1/auth/register` are collected.
/// Subscription plan assignment happens at Super Admin approval (existing backend).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  static const int _feeInr = 500;

  final _scrollController = ScrollController();
  int _step = 0; // 0 details, 1 review, 2 fee, then submit

  final _orgController = TextEditingController();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _websiteController = TextEditingController();
  final _taxIdController = TextEditingController();
  final _addressController = TextEditingController();
  final _countryController = TextEditingController();
  final _postalCodeController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  final _orgFocus = FocusNode();
  final _nameFocus = FocusNode();
  final _emailFocus = FocusNode();
  final _phoneFocus = FocusNode();
  final _websiteFocus = FocusNode();
  final _taxFocus = FocusNode();
  final _addressFocus = FocusNode();
  final _countryFocus = FocusNode();
  final _postalFocus = FocusNode();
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
    _phoneController.dispose();
    _websiteController.dispose();
    _taxIdController.dispose();
    _addressController.dispose();
    _countryController.dispose();
    _postalCodeController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _orgFocus.dispose();
    _nameFocus.dispose();
    _emailFocus.dispose();
    _phoneFocus.dispose();
    _websiteFocus.dispose();
    _taxFocus.dispose();
    _addressFocus.dispose();
    _countryFocus.dispose();
    _postalFocus.dispose();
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
        if (v.length < 2) {
          return 'Organization name must be at least 2 characters.';
        }
        return null;
      case 'name':
        final v = _fullNameController.text.trim();
        if (v.isEmpty) return 'Please enter the administrator full name.';
        if (v.length < 2) {
          return 'Administrator name must be at least 2 characters.';
        }
        return null;
      case 'email':
        final v = _emailController.text.trim();
        if (v.isEmpty) return 'Please enter a valid email address.';
        final emailRegex =
            RegExp(r'^[A-Za-z0-9._%+\-]+@[A-Za-z0-9.\-]+\.[A-Za-z]{2,}$');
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
        return _agreeTerms
            ? null
            : 'Please accept the Terms of Service and Privacy Policy.';
      default:
        return null;
    }
  }

  void _onFieldChanged(String key) {
    if (_touched.contains(key) || _submittedOnce) {
      setState(() {
        _errors[key] = _validateField(key);
        if (key == 'password' &&
            (_touched.contains('confirm') || _submittedOnce)) {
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
        onPrimaryPressed:
            showAccountActions ? () => Navigator.pop(context) : null,
        secondaryLabel: showAccountActions ? 'Reset Password' : null,
        onSecondaryPressed: showAccountActions
            ? () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ForgotPasswordScreen(),
                  ),
                )
            : null,
      );
    } finally {
      _isPopupOpen = false;
      onClose?.call();
    }
  }

  Future<void> _releaseTextFocusSafely() async {
    final primary = FocusManager.instance.primaryFocus;
    if (primary == null || !primary.hasFocus) return;
    _orgFocus.unfocus();
    _nameFocus.unfocus();
    _emailFocus.unfocus();
    _phoneFocus.unfocus();
    _websiteFocus.unfocus();
    _taxFocus.unfocus();
    _addressFocus.unfocus();
    _countryFocus.unfocus();
    _postalFocus.unfocus();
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

  bool _validateDetailsStep() {
    const orderedKeys = ['org', 'name', 'email', 'password', 'confirm', 'terms'];
    final keyMap = <String, GlobalKey>{
      'org': _orgKey,
      'name': _nameKey,
      'email': _emailKey,
      'password': _passwordKey,
      'confirm': _confirmKey,
      'terms': _termsKey,
    };

    String? firstInvalidKey;
    for (final key in orderedKeys) {
      _touched.add(key);
      final err = _validateField(key);
      _errors[key] = err;
      firstInvalidKey ??= err != null ? key : null;
    }
    _submittedOnce = true;
    setState(() {});

    if (firstInvalidKey != null) {
      final targetCtx = keyMap[firstInvalidKey]?.currentContext;
      if (targetCtx != null) {
        Scrollable.ensureVisible(
          targetCtx,
          duration: const Duration(milliseconds: 260),
          alignment: 0.2,
        );
      }
      return false;
    }
    return true;
  }

  Future<void> _goNext() async {
    if (_isSubmitting) return;
    if (_step == 0) {
      if (!_validateDetailsStep()) {
        String? first;
        for (final e in _errors.entries) {
          if (e.value != null) {
            first = e.key;
            break;
          }
        }
        final warningMsg = first == 'confirm' &&
                _errors['confirm'] == 'Passwords do not match.'
            ? 'Passwords do not match. Please re-enter and confirm your password.'
            : first == 'terms'
                ? 'Terms and conditions are not accepted. Please accept them to continue.'
                : 'Required or invalid fields need attention. Please review the highlighted fields.';
        await _showPopup(
          tone: IrisPopupTone.warning,
          title: 'Review Registration Details',
          message: warningMsg,
        );
        return;
      }
      await _releaseTextFocusSafely();
      if (!mounted) return;
      setState(() => _step = 1);
      _scrollController.jumpTo(0);
      return;
    }
    if (_step == 1) {
      setState(() => _step = 2);
      _scrollController.jumpTo(0);
      return;
    }
    if (_step == 2) {
      await _handleRegister();
    }
  }

  void _goBack() {
    if (_isSubmitting) return;
    if (_step > 0) {
      setState(() => _step -= 1);
      _scrollController.jumpTo(0);
      return;
    }
    Navigator.pop(context);
  }

  Future<void> _handleRegister() async {
    if (_isSubmitting) return;
    _isSubmitting = true;
    setState(() {});

    if (!_validateDetailsStep()) {
      _isSubmitting = false;
      setState(() => _step = 0);
      return;
    }

    final orgName = _orgController.text.trim();
    final fullName = _fullNameController.text.trim();
    final email = _emailController.text.trim();
    final password = _passwordController.text;
    final termsAccepted = _agreeTerms;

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
        phone: _phoneController.text.trim().isEmpty
            ? null
            : _phoneController.text.trim(),
        website: _websiteController.text.trim().isEmpty
            ? null
            : _websiteController.text.trim(),
        taxId: _taxIdController.text.trim().isEmpty
            ? null
            : _taxIdController.text.trim(),
        country: _countryController.text.trim().isEmpty
            ? null
            : _countryController.text.trim(),
        address: _addressController.text.trim().isEmpty
            ? null
            : _addressController.text.trim(),
        postalCode: _postalCodeController.text.trim().isEmpty
            ? null
            : _postalCodeController.text.trim(),
      );

      if (!mounted) return;

      if (res['success'] != true) {
        setState(() => _isSubmitting = false);
        final msg =
            (res['message'] ?? 'Registration failed. Please try again.')
                .toString();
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
                'Your account was created, but the ₹$_feeInr payment session could not be started. Sign in and open registration payment to retry.',
          );
          if (mounted) Navigator.pop(context);
          return;
        }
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
    final titles = [
      'Organisation details',
      'Review details',
      'Registration fee',
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.textPrimary,
            size: 20,
          ),
          onPressed: _isSubmitting ? null : _goBack,
        ),
        title: const Text(
          'Register Organization',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: AppColors.textPrimary,
          ),
        ),
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 520),
            child: Column(
              children: [
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  child: Column(
                    children: [
                      const IrisBrandLogo(size: 48, showSubtitle: false),
                      const SizedBox(height: 10),
                      const Text(
                        'Register Your Organisation',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w900,
                          color: Color(0xFF0F172A),
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Step ${_step + 1} of 3 — ${titles[_step]}',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                        ),
                      ),
                      const SizedBox(height: 12),
                      _ProgressBar(step: _step),
                    ],
                  ),
                ),
                Expanded(
                  child: SingleChildScrollView(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                    child: _step == 0
                        ? _buildDetailsCard()
                        : _step == 1
                            ? _buildReviewCard()
                            : _buildFeeCard(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
                  child: Column(
                    children: [
                      SizedBox(
                        height: 50,
                        width: double.infinity,
                        child: ElevatedButton(
                          onPressed: _isSubmitting ? null : _goNext,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFF075B43),
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            elevation: 0,
                          ),
                          child: _isSubmitting
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.2,
                                  ),
                                )
                              : Text(
                                  _step == 2
                                      ? 'Submit & continue to payment'
                                      : 'Continue',
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      if (_step == 0) ...[
                        const SizedBox(height: 12),
                        Wrap(
                          alignment: WrapAlignment.center,
                          children: [
                            const Text(
                              'Already have an account? ',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            GestureDetector(
                              onTap: _isSubmitting
                                  ? null
                                  : () => Navigator.pop(context),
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
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDetailsCard() {
    return Container(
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
            'Organisation & Administrator',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 12),
          _buildLabeledField(
            fieldKey: _orgKey,
            label: 'Organisation / Company Name',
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
            label: 'Organisation Admin Name',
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
            label: 'Admin / Business Email',
            required: true,
            fieldName: 'email',
            controller: _emailController,
            focusNode: _emailFocus,
            hintText: 'you@company.com',
            icon: Icons.mail_outline_rounded,
            keyboardType: TextInputType.emailAddress,
          ),
          const SizedBox(height: 12),
          _buildLabeledField(
            label: 'Contact Phone Number',
            required: false,
            fieldName: 'phone',
            controller: _phoneController,
            focusNode: _phoneFocus,
            hintText: 'Optional',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
          ),
          const SizedBox(height: 12),
          _buildLabeledField(
            label: 'Organisation Address',
            required: false,
            fieldName: 'address',
            controller: _addressController,
            focusNode: _addressFocus,
            hintText: 'Optional',
            icon: Icons.location_on_outlined,
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _buildLabeledField(
                  label: 'Country',
                  required: false,
                  fieldName: 'country',
                  controller: _countryController,
                  focusNode: _countryFocus,
                  hintText: 'Optional',
                  icon: Icons.public_outlined,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildLabeledField(
                  label: 'Postal Code',
                  required: false,
                  fieldName: 'postal',
                  controller: _postalCodeController,
                  focusNode: _postalFocus,
                  hintText: 'Optional',
                  icon: Icons.markunread_mailbox_outlined,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildLabeledField(
            label: 'Website',
            required: false,
            fieldName: 'website',
            controller: _websiteController,
            focusNode: _websiteFocus,
            hintText: 'Optional',
            icon: Icons.language_outlined,
            keyboardType: TextInputType.url,
          ),
          const SizedBox(height: 12),
          _buildLabeledField(
            label: 'Organisation Registration / Tax ID',
            required: false,
            fieldName: 'taxId',
            controller: _taxIdController,
            focusNode: _taxFocus,
            hintText: 'Optional',
            icon: Icons.badge_outlined,
          ),
          const SizedBox(height: 16),
          const Divider(height: 1, color: AppColors.border),
          const SizedBox(height: 14),
          const Text(
            'Account Security',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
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
                _obscurePassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
              onPressed: () =>
                  setState(() => _obscurePassword = !_obscurePassword),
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
                _obscureConfirmPassword
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                color: AppColors.textSecondary,
                size: 20,
              ),
              onPressed: () => setState(
                () => _obscureConfirmPassword = !_obscureConfirmPassword,
              ),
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
                      activeColor: const Color(0xFF075B43),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(4),
                      ),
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
                        style: const TextStyle(
                          fontSize: 12.5,
                          color: AppColors.textSecondary,
                          height: 1.4,
                        ),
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
                          const TextSpan(
                            text: ' *',
                            style: TextStyle(
                              color: Color(0xFFDC2626),
                              fontWeight: FontWeight.bold,
                            ),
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
                  style: const TextStyle(
                    fontSize: 12,
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildReviewCard() {
    return Container(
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
            'Confirm organisation details',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Review everything before continuing. You can go back to edit.',
            style: TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
          ),
          const SizedBox(height: 14),
          _reviewRow('Organisation', _orgController.text.trim()),
          _reviewRow('Admin name', _fullNameController.text.trim()),
          _reviewRow('Admin email', _emailController.text.trim()),
          if (_phoneController.text.trim().isNotEmpty)
            _reviewRow('Phone', _phoneController.text.trim()),
          if (_addressController.text.trim().isNotEmpty)
            _reviewRow('Address', _addressController.text.trim()),
          if (_countryController.text.trim().isNotEmpty)
            _reviewRow('Country', _countryController.text.trim()),
          if (_postalCodeController.text.trim().isNotEmpty)
            _reviewRow('Postal code', _postalCodeController.text.trim()),
          if (_websiteController.text.trim().isNotEmpty)
            _reviewRow('Website', _websiteController.text.trim()),
          if (_taxIdController.text.trim().isNotEmpty)
            _reviewRow('Registration / Tax ID', _taxIdController.text.trim()),
          const Divider(height: 24),
          _reviewRow('Registration fee', '₹$_feeInr (one-time)'),
          _reviewRow('Billing period', 'One-time registration fee'),
          _reviewRow(
            'Subscription plan',
            'Assigned by IRIS Super Admin on approval',
          ),
          _reviewRow('Total payable', '₹$_feeInr'),
          const SizedBox(height: 8),
          TextButton(
            onPressed: _isSubmitting ? null : () => setState(() => _step = 0),
            child: const Text('Edit details'),
          ),
        ],
      ),
    );
  }

  Widget _buildFeeCard() {
    return Container(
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
            'Registration fee',
            style: TextStyle(
              fontSize: 14.5,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0F172A),
            ),
          ),
          const SizedBox(height: 6),
          const Text(
            'Mobile self-service registration requires a one-time fee verified by the IRIS payment gateway. Subscription plan and module entitlements are activated after Super Admin approval.',
            style: TextStyle(
              fontSize: 12.5,
              color: AppColors.textSecondary,
              height: 1.4,
            ),
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFF0FDF4),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: const Color(0xFFBBF7D0)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'IRIS Organisation Registration',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFF14532D),
                  ),
                ),
                const SizedBox(height: 8),
                _feeLine('Fee type', 'One-time registration'),
                _feeLine('Amount', '₹$_feeInr'),
                _feeLine('Taxes', 'Included in payable amount'),
                _feeLine('Final payable', '₹$_feeInr'),
                _feeLine(
                  'After payment',
                  'Pending Super Admin approval (24-hour review target)',
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          _reviewRow('Organisation', _orgController.text.trim()),
          _reviewRow('Admin email', _emailController.text.trim()),
          const SizedBox(height: 8),
          const Text(
            'Submitting creates your registration application. Payment is verified on the server — the app never marks payment successful from the client alone.',
            style: TextStyle(
              fontSize: 12,
              color: Color(0xFF64748B),
              height: 1.4,
            ),
          ),
        ],
      ),
    );
  }

  Widget _feeLine(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: const TextStyle(fontSize: 12.5, color: Color(0xFF166534)),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w700,
              color: Color(0xFF14532D),
            ),
          ),
        ],
      ),
    );
  }

  Widget _reviewRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: const TextStyle(
                fontSize: 12.5,
                color: Color(0xFF64748B),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '—' : value,
              style: const TextStyle(
                fontSize: 13.5,
                color: Color(0xFF0F172A),
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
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
    final isValid =
        hasInteracted && err == null && controller.text.trim().isNotEmpty;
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
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontWeight: FontWeight.bold,
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 6),
        Container(
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: borderColor,
              width: err != null ? 1.4 : 1.0,
            ),
          ),
          child: TextField(
            controller: controller,
            focusNode: focusNode,
            readOnly: _isSubmitting,
            obscureText: obscureText,
            keyboardType: keyboardType,
            onChanged: _isSubmitting ? null : (_) => _onFieldChanged(fieldName),
            style: const TextStyle(fontSize: 14, color: AppColors.textPrimary),
            decoration: InputDecoration(
              prefixIcon: Icon(
                icon,
                color: err != null
                    ? const Color(0xFFDC2626)
                    : AppColors.textSecondary,
                size: 20,
              ),
              suffixIcon: suffixIcon,
              hintText: hintText,
              hintStyle:
                  const TextStyle(color: AppColors.textMuted, fontSize: 13.5),
              border: InputBorder.none,
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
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

class _ProgressBar extends StatelessWidget {
  const _ProgressBar({required this.step});

  final int step;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: List.generate(3, (i) {
        final active = i <= step;
        return Expanded(
          child: Container(
            margin: EdgeInsets.only(right: i < 2 ? 6 : 0),
            height: 4,
            decoration: BoxDecoration(
              color: active
                  ? const Color(0xFF075B43)
                  : const Color(0xFFE2E8F0),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        );
      }),
    );
  }
}
