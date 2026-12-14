import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:razorpay_flutter/razorpay_flutter.dart';
import '../../app/router/app_router.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_service.dart';
import '../../shared/components/iris_brand_logo.dart';
import '../../shared/components/iris_status_popup.dart';
import '../../shared/design_system/app_components.dart';
import '../../shared/design_system/app_tokens.dart';

/// Premium one-time ₹500 registration payment screen for IRIS mobile.
class RegistrationPaymentScreen extends StatefulWidget {
  const RegistrationPaymentScreen({
    super.key,
    required this.email,
    this.fullName,
    this.organizationName,
    this.paymentAccessToken,
    this.resumeWithSession = false,
  });

  final String email;
  final String? fullName;
  final String? organizationName;
  final String? paymentAccessToken;
  final bool resumeWithSession;

  @override
  State<RegistrationPaymentScreen> createState() =>
      _RegistrationPaymentScreenState();
}

class _RegistrationPaymentScreenState extends State<RegistrationPaymentScreen>
    with WidgetsBindingObserver {
  static const int _amountInr = 500;
  static const int _amountPaise = 50000;

  final ApiService _api = ApiService();
  Razorpay? _razorpay;

  String _status = 'PENDING';
  bool _loading = true;
  bool _paying = false;
  String? _error;
  String? _paymentAccessToken;
  String? _orderId;
  String? _keyId;
  String? _paymentId;
  String? _paidAt;
  String? _transactionRef;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _paymentAccessToken = widget.paymentAccessToken;
    if (!kIsWeb) {
      _razorpay = Razorpay();
      _razorpay!.on(Razorpay.EVENT_PAYMENT_SUCCESS, _onPaymentSuccess);
      _razorpay!.on(Razorpay.EVENT_PAYMENT_ERROR, _onPaymentError);
      _razorpay!.on(Razorpay.EVENT_EXTERNAL_WALLET, _onExternalWallet);
    }
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _razorpay?.clear();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _refreshStatus(silent: true);
    }
  }

  Future<void> _bootstrap() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    // Restore token from secure storage when the widget was opened without one.
    if (_paymentAccessToken == null || _paymentAccessToken!.isEmpty) {
      _paymentAccessToken = await _api.readStoredRegistrationPaymentToken();
    }

    await _refreshStatus(silent: false);

    // Unpaid resume without a usable token: mint via authenticated order create.
    if (mounted &&
        _status != 'SUCCESS' &&
        (_paymentAccessToken == null || _paymentAccessToken!.isEmpty) &&
        (widget.resumeWithSession || _api.isAuthenticated)) {
      final order = await _api.createRegistrationPaymentOrder();
      if (order['success'] == true) {
        final token = order['paymentAccessToken']?.toString();
        if (token != null && token.isNotEmpty) {
          _paymentAccessToken = token;
        }
        _orderId = order['razorpayOrderId']?.toString() ?? _orderId;
        _keyId = order['razorpayKeyId']?.toString() ?? _keyId;
        final st = order['status']?.toString().toUpperCase();
        if (st != null && st.isNotEmpty) {
          _status = st;
        }
      } else if (mounted && _error == null) {
        setState(() {
          _error = (order['message'] ??
                  'Could not restore registration payment session.')
              .toString();
        });
      }
    }

    if (!mounted) return;
    if (_status == 'SUCCESS') {
      await _onVerifiedSuccess();
      return;
    }
    setState(() => _loading = false);
  }

  Future<void> _refreshStatus({required bool silent}) async {
    try {
      final res = await _api.getRegistrationPaymentStatus(
        paymentAccessToken: _paymentAccessToken,
      );
      if (!mounted) return;
      if (res['success'] == true) {
        final status = (res['status'] ?? _status).toString().toUpperCase();
        setState(() {
          _status = status.isEmpty ? _status : status;
          _paymentId = res['paymentId']?.toString() ?? _paymentId;
          _paidAt = res['paidAt']?.toString() ?? _paidAt;
          _error = null;
        });
        if (status == 'SUCCESS') {
          await _onVerifiedSuccess();
        }
      } else if (!silent) {
        // 404 with no session means we still need the registration token.
        setState(() {
          _error = (res['message'] ?? 'Could not load payment status.').toString();
        });
      }
    } catch (_) {
      if (!silent && mounted) {
        setState(() => _error = 'Network error while checking payment status.');
      }
    }
  }

  Future<void> _onVerifiedSuccess() async {
    if (!mounted) return;
    await _api.clearStoredRegistrationPayment();
    final details = StringBuffer(
      'Your ₹$_amountInr registration fee was verified by the server.',
    );
    if (_transactionRef != null && _transactionRef!.isNotEmpty) {
      details.writeln('\nTransaction: $_transactionRef');
    } else if (_paymentId != null && _paymentId!.isNotEmpty) {
      details.writeln('\nPayment reference: $_paymentId');
    }
    if (_paidAt != null && _paidAt!.isNotEmpty) {
      details.writeln('Paid at: $_paidAt');
    }
    details.write(
      '\n\nNext: verify your email (if required), then sign in to open the dashboard.',
    );

    if (!mounted) return;
    await showIrisStatusPopup(
      context,
      tone: IrisPopupTone.success,
      title: 'Payment Successful',
      message: details.toString(),
      onPrimaryPressed: () {
        if (!mounted) return;
        // Prefer GoRouter login so unpaid session cannot jump to dashboard.
        try {
          context.go(AppRoutes.login);
        } catch (_) {
          Navigator.of(context).pushNamedAndRemoveUntil('/', (route) => false);
        }
      },
    );
  }

  Future<void> _startPayment() async {
    if (_paying || _status == 'SUCCESS') return;
    if (kIsWeb) {
      await showIrisStatusPopup(
        context,
        tone: IrisPopupTone.warning,
        title: 'Mobile Payment Required',
        message:
            'Complete the ₹$_amountInr registration payment in the IRIS Android or iOS app. Flutter web cannot open Razorpay checkout.',
      );
      return;
    }

    setState(() {
      _paying = true;
      _error = null;
    });

    try {
      final order = await _api.createRegistrationPaymentOrder(
        paymentAccessToken: _paymentAccessToken,
      );
      if (!mounted) return;

      if (order['success'] != true) {
        setState(() {
          _paying = false;
          _status = 'FAILED';
          _error =
              (order['message'] ?? 'Could not create payment order.').toString();
        });
        return;
      }

      // Already paid (idempotent server response).
      final existingStatus = order['status']?.toString().toUpperCase();
      if (existingStatus == 'SUCCESS') {
        setState(() {
          _status = 'SUCCESS';
          _paying = false;
          _paymentId = order['paymentId']?.toString() ?? _paymentId;
          _paidAt = order['paidAt']?.toString() ?? _paidAt;
        });
        await _onVerifiedSuccess();
        return;
      }

      final refreshedToken = order['paymentAccessToken']?.toString();
      if (refreshedToken != null && refreshedToken.isNotEmpty) {
        _paymentAccessToken = refreshedToken;
      }

      _orderId = order['razorpayOrderId']?.toString();
      _keyId = order['razorpayKeyId']?.toString();
      final amountPaise =
          int.tryParse('${order['amountPaise']}') ?? _amountPaise;

      if (_orderId == null ||
          _orderId!.isEmpty ||
          _keyId == null ||
          _keyId!.isEmpty) {
        setState(() {
          _paying = false;
          _status = 'FAILED';
          _error =
              'Payment gateway is not configured. Please try again later or contact IRIS support.';
        });
        return;
      }

      if (amountPaise != _amountPaise) {
        setState(() {
          _paying = false;
          _status = 'FAILED';
          _error = 'Unexpected payment amount. Payment was not started.';
        });
        return;
      }

      setState(() => _status = 'PENDING');

      _razorpay!.open({
        'key': _keyId,
        'amount': _amountPaise,
        'currency': 'INR',
        'name': 'IRIS',
        'description': 'One-Time Registration Fee',
        'order_id': _orderId,
        'prefill': {
          'email': widget.email,
          if (widget.fullName != null && widget.fullName!.isNotEmpty)
            'name': widget.fullName,
        },
        'theme': {'color': '#0E382F'},
        'retry': {'enabled': true, 'max_count': 1},
      });
      // Checkout UI opened — keep _paying true until success/error callback.
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _paying = false;
        _status = 'FAILED';
        _error = 'Network interruption while starting payment. Please retry.';
      });
    }
  }

  Future<void> _onPaymentSuccess(PaymentSuccessResponse response) async {
    setState(() => _paying = true);
    final paymentId = response.paymentId ?? '';
    final orderId = response.orderId ?? _orderId ?? '';
    final signature = response.signature ?? '';
    _transactionRef = paymentId.isNotEmpty ? paymentId : null;

    if (paymentId.isEmpty || orderId.isEmpty || signature.isEmpty) {
      if (!mounted) return;
      setState(() {
        _status = 'FAILED';
        _paying = false;
        _error =
            'Incomplete payment response from gateway. Refresh status or retry. The server has not marked you as paid.';
      });
      await _refreshStatus(silent: true);
      return;
    }

    try {
      final verify = await _api.verifyRegistrationPayment(
        paymentAccessToken: _paymentAccessToken,
        razorpayOrderId: orderId,
        razorpayPaymentId: paymentId,
        razorpaySignature: signature,
      );
      if (!mounted) return;
      if (verify['success'] == true &&
          (verify['status']?.toString().toUpperCase() == 'SUCCESS' ||
              verify['verified'] == true)) {
        setState(() {
          _status = 'SUCCESS';
          _paying = false;
          _error = null;
          _paymentId = verify['paymentId']?.toString() ?? _paymentId;
          _paidAt = verify['paidAt']?.toString() ?? _paidAt;
          _transactionRef = paymentId;
        });
        await _onVerifiedSuccess();
      } else {
        setState(() {
          _status = 'FAILED';
          _paying = false;
          _error = (verify['message'] ??
                  'Payment could not be verified by the server. No access granted.')
              .toString();
        });
        await _refreshStatus(silent: true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _status = 'PENDING';
        _paying = false;
        _error =
            'Network interrupted after payment. Re-open this screen or tap Refresh — the server will sync the verified status if the charge succeeded.';
      });
      await _refreshStatus(silent: true);
    }
  }

  Future<void> _onPaymentError(PaymentFailureResponse response) async {
    final code = response.code;
    final cancelled = code == 2 ||
        (response.message ?? '').toLowerCase().contains('cancel');
    final outcome = cancelled ? 'CANCELLED' : 'FAILED';
    try {
      await _api.cancelRegistrationPayment(
        paymentAccessToken: _paymentAccessToken,
        outcome: outcome,
        reason: response.message,
      );
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _paying = false;
      _status = outcome;
      _error = cancelled
          ? 'Payment cancelled. You can retry when ready. Your registration is still saved.'
          : (response.message ??
              'Payment failed. You can retry. Your registration is still saved.');
    });
  }

  void _onExternalWallet(ExternalWalletResponse response) {
    // External wallets still complete via payment success/error callbacks.
  }

  Color get _statusColor {
    switch (_status) {
      case 'SUCCESS':
        return AppColors.success;
      case 'FAILED':
        return AppColors.danger;
      case 'CANCELLED':
        return AppColors.warning;
      default:
        return AppColors.amber;
    }
  }

  String get _statusLabel {
    switch (_status) {
      case 'SUCCESS':
        return 'SUCCESS';
      case 'FAILED':
        return 'FAILED — RETRY AVAILABLE';
      case 'CANCELLED':
        return 'CANCELLED — RETRY AVAILABLE';
      default:
        return 'PENDING';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: _loading
            ? const Center(
                child: CircularProgressIndicator(color: AppColors.primary),
              )
            : SingleChildScrollView(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 32),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const Align(
                      alignment: Alignment.centerLeft,
                      child: IrisBrandLogo(size: 52),
                    ),
                    const SizedBox(height: 28),
                    Text(
                      'Complete Registration Payment',
                      style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w700,
                            fontFamily: 'NotoSans',
                          ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Pay the one-time ₹$_amountInr IRIS registration fee. Access opens only after the server verifies payment, then email verification and sign-in.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: AppColors.textSecondary,
                            height: 1.45,
                          ),
                    ),
                    const SizedBox(height: 28),
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(AppTokens.radiusLg),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _row('Registration Fee', '₹$_amountInr.00'),
                          const SizedBox(height: 14),
                          _row('Currency', 'INR'),
                          const SizedBox(height: 14),
                          _row('Payment Purpose', 'IRIS account registration'),
                          const SizedBox(height: 14),
                          _row('Payment Type', 'One-Time Registration Fee'),
                          const SizedBox(height: 14),
                          _row('Email', widget.email),
                          if (widget.organizationName != null &&
                              widget.organizationName!.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _row('Organization', widget.organizationName!),
                          ],
                          if (_paymentId != null && _paymentId!.isNotEmpty) ...[
                            const SizedBox(height: 14),
                            _row('Payment ID', _paymentId!),
                          ],
                          const SizedBox(height: 18),
                          const Divider(height: 1, color: AppColors.divider),
                          const SizedBox(height: 18),
                          Text(
                            'Payment Status',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(
                                  color: AppColors.textMuted,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                          const SizedBox(height: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 12,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _statusColor.withValues(alpha: 0.12),
                              borderRadius:
                                  BorderRadius.circular(AppTokens.radiusSm),
                            ),
                            child: Text(
                              _statusLabel,
                              style: TextStyle(
                                color: _statusColor,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: AppColors.primaryLight,
                        borderRadius: BorderRadius.circular(AppTokens.radiusMd),
                      ),
                      child: const Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Icon(Icons.lock_outline,
                              color: AppColors.primary, size: 20),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              'Secure payment is processed by Razorpay. IRIS verifies the payment signature on the server before granting access. Gateway success alone is never trusted.',
                              style: TextStyle(
                                color: AppColors.primaryDark,
                                height: 1.4,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (_error != null) ...[
                      const SizedBox(height: 16),
                      Text(
                        _error!,
                        style: const TextStyle(
                          color: AppColors.danger,
                          height: 1.4,
                        ),
                      ),
                    ],
                    const SizedBox(height: 28),
                    AppPrimaryButton(
                      label: _status == 'SUCCESS'
                          ? 'Payment Complete'
                          : (_status == 'FAILED' || _status == 'CANCELLED'
                              ? 'Retry Pay ₹$_amountInr'
                              : 'Pay ₹$_amountInr'),
                      isLoading: _paying,
                      onPressed: _status == 'SUCCESS' ? null : _startPayment,
                    ),
                    const SizedBox(height: 12),
                    TextButton(
                      onPressed: _paying
                          ? null
                          : () async {
                              setState(() => _loading = true);
                              await _refreshStatus(silent: false);
                              if (mounted) setState(() => _loading = false);
                            },
                      child: const Text('Refresh payment status'),
                    ),
                    TextButton(
                      onPressed: _paying
                          ? null
                          : () async {
                              // Leave payment; do not mark paid. Sign-in will
                              // re-block until the fee is verified.
                              try {
                                context.go(AppRoutes.login);
                              } catch (_) {
                                if (mounted) Navigator.of(context).pop();
                              }
                            },
                      child: const Text(
                        'Back to Sign In',
                        style: TextStyle(color: AppColors.textSecondary),
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  Widget _row(String label, String value) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          flex: 2,
          child: Text(
            label,
            style: const TextStyle(
              color: AppColors.textMuted,
              fontWeight: FontWeight.w600,
              fontSize: 13,
            ),
          ),
        ),
        Expanded(
          flex: 3,
          child: Text(
            value,
            textAlign: TextAlign.right,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontWeight: FontWeight.w700,
              fontSize: 15,
            ),
          ),
        ),
      ],
    );
  }
}
