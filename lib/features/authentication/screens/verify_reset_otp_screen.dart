import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:go_router/go_router.dart';

import '../../auth/data/auth_service.dart';

class VerifyResetOtpScreen extends StatefulWidget {
  final String email;

  const VerifyResetOtpScreen({super.key, required this.email});

  @override
  State<VerifyResetOtpScreen> createState() =>
      _VerifyResetOtpScreenState();
}

class _VerifyResetOtpScreenState extends State<VerifyResetOtpScreen> {
  static const Color primary = Color(0xFFF15A00);
  static const Color secondary = Color(0xFFFF8500);
  static const Color dark = Color(0xFF20242C);
  static const Color muted = Color(0xFF858B98);
  static const Color background = Color(0xFFFFFBF8);
  static const Color success = Color(0xFF16A36A);

  final _pinController = TextEditingController();
  final _focusNode = FocusNode();

  Timer? _timer;

  int _remainingSeconds = 60;
  bool _isLoading = false;
  bool _hasError = false;

  String get _email => widget.email;

  String _errorMessage = 'Incorrect code. Please try again.';

  @override
  void initState() {
    super.initState();
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();

    setState(() {
      _remainingSeconds = 60;
    });

    _timer = Timer.periodic(
      const Duration(seconds: 1),
      (timer) {
        if (!mounted) {
          timer.cancel();
          return;
        }

        if (_remainingSeconds > 0) {
          setState(() => _remainingSeconds--);
        } else {
          timer.cancel();
        }
      },
    );
  }

  Future<void> _verifyCode() async {
    FocusScope.of(context).unfocus();

    if (_pinController.text.length != 6) {
      setState(() {
        _hasError = true;
        _errorMessage = 'Please enter the 6-digit code.';
      });
      return;
    }

    setState(() {
      _isLoading = true;
      _hasError = false;
    });

    try {
      final resetToken = await AuthService.instance.verifyResetOtp(
        email: _email,
        otp: _pinController.text,
      );

      if (!mounted) return;

      _timer?.cancel();
      HapticFeedback.mediumImpact();

      setState(() => _isLoading = false);

      context.pushReplacement(
        '/reset-password'
        '?email=${Uri.encodeQueryComponent(_email)}'
        '&token=${Uri.encodeQueryComponent(resetToken)}',
      );
    } catch (e) {
      if (!mounted) return;

      HapticFeedback.heavyImpact();

      setState(() {
        _isLoading = false;
        _hasError = true;
        _errorMessage = e.toString().replaceFirst('Exception: ', '');
      });
    }
  }

  Future<void> _resendCode() async {
    if (_remainingSeconds > 0) return;

    _pinController.clear();
    setState(() => _hasError = false);

    try {
      await AuthService.instance.forgotPassword(email: _email);

      if (!mounted) return;

      _startTimer();

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('A new verification code has been sent.'),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceFirst('Exception: ', '')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pinController.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      body: Stack(
        children: [
          Positioned(
            top: -130,
            right: -100,
            child: _ambientCircle(300),
          ),
          Positioned(
            bottom: -140,
            left: -100,
            child: _ambientCircle(270),
          ),
          SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.symmetric(
                horizontal: 25,
                vertical: 16,
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  minHeight: MediaQuery.of(context).size.height - 100,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeader(),

                    const SizedBox(height: 45),

                    _buildVerificationContent(),

                    const SizedBox(height: 35),

                    _buildFooter(),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _ambientCircle(double size) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: const Color(0xFFFFDCC8).withOpacity(0.25),
      ),
    );
  }

  // HEADER

  Widget _buildHeader() {
    return Row(
      children: [
        GestureDetector(
          onTap: () => context.pop(),
          child: Container(
            width: 43,
            height: 43,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFECE9E6)),
            ),
            child: const Icon(
              Icons.arrow_back_rounded,
              color: dark,
              size: 20,
            ),
          ),
        ),
        const Spacer(),
        const Text(
          'X10 SHIPPING',
          style: TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w900,
            letterSpacing: 1,
          ),
        ),
        const Spacer(),
        const SizedBox(width: 43),
      ],
    );
  }

  // VERIFICATION CONTENT

  Widget _buildVerificationContent() {
    return Column(
      key: const ValueKey('verification'),
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        _buildEmailIllustration(),

        const SizedBox(height: 35),

        const Text(
          'PASSWORD RESET',
          style: TextStyle(
            color: primary,
            fontSize: 10,
            fontWeight: FontWeight.w900,
            letterSpacing: 1.5,
          ),
        ),

        const SizedBox(height: 17),

        const Text(
          'Enter the\nverification code.',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: dark,
            fontSize: 32,
            height: 1.2,
            fontWeight: FontWeight.w900,
            letterSpacing: -1.2,
          ),
        ),

        const SizedBox(height: 15),

        const Text(
          'We have sent a 6-digit verification code to',
          textAlign: TextAlign.center,
          style: TextStyle(
            color: muted,
            fontSize: 12,
            height: 1.7,
          ),
        ),

        const SizedBox(height: 5),

        Text(
          _email,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: dark,
            fontSize: 13,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(height: 34),

        _buildPinInput(),

        if (_hasError) ...[
          const SizedBox(height: 12),
          Text(
            _errorMessage,
            style: TextStyle(
              color: Color(0xFFE54848),
              fontSize: 11,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],

        const SizedBox(height: 27),

        _buildVerifyButton(),

        const SizedBox(height: 24),

        _buildResendSection(),

      ],
    ).animate().fadeIn().slideY(begin: 0.08);
  }

  // ILLUSTRATION

  Widget _buildEmailIllustration() {
    return Center(
      child: SizedBox(
        width: 190,
        height: 175,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: 160,
              height: 160,
              decoration: const BoxDecoration(
                color: Color(0xFFFFEDE2),
                shape: BoxShape.circle,
              ),
            ),
            Container(
              width: 125,
              height: 95,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(22),
                boxShadow: [
                  BoxShadow(
                    color: primary.withOpacity(0.13),
                    blurRadius: 25,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: const Icon(
                Icons.mark_email_unread_rounded,
                color: primary,
                size: 65,
              ),
            ),
            Positioned(
              top: 7,
              right: 13,
              child: Container(
                width: 42,
                height: 42,
                decoration: const BoxDecoration(
                  color: success,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.verified_rounded,
                  color: Colors.white,
                  size: 23,
                ),
              ),
            ),
            Positioned(
              bottom: 5,
              left: 10,
              child: Container(
                width: 36,
                height: 36,
                decoration: const BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.security_rounded,
                  color: primary,
                  size: 19,
                ),
              ),
            ),
          ],
        ),
      ).animate(
        onPlay: (controller) => controller.repeat(reverse: true),
      ).moveY(
        begin: -5,
        end: 5,
        duration: 2200.ms,
      ),
    );
  }

  // PIN INPUT

  Widget _buildPinInput() {
    // Custom OTP input (no Material ancestor required).
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => _focusNode.requestFocus(),
      child: ListenableBuilder(
        listenable: Listenable.merge([_pinController, _focusNode]),
        builder: (context, _) {
          final text = _pinController.text;
          final activeIndex = text.length > 5 ? 5 : text.length;

          return Stack(
            alignment: Alignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(6, (i) {
                  final hasChar = i < text.length;
                  final isActive = _focusNode.hasFocus && i == activeIndex;

                  Color borderColor = const Color(0xFFECE9E6);
                  Color fill = Colors.white;

                  if (_hasError) {
                    borderColor = const Color(0xFFE54848);
                    fill = const Color(0xFFFFEEEE);
                  } else if (isActive) {
                    borderColor = primary;
                  } else if (hasChar) {
                    borderColor = primary;
                    fill = const Color(0xFFFFF2EA);
                  }

                  return Container(
                    width: 47,
                    height: 57,
                    margin: EdgeInsets.only(left: i == 0 ? 0 : 8),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: fill,
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: borderColor,
                        width: isActive ? 1.7 : 1,
                      ),
                    ),
                    child: Text(
                      hasChar ? text[i] : '',
                      style: const TextStyle(
                        color: dark,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                }),
              ),

              // Invisible input that captures the keyboard.
              Positioned.fill(
                child: Opacity(
                  opacity: 0,
                  child: EditableText(
                    controller: _pinController,
                    focusNode: _focusNode,
                    style: const TextStyle(fontSize: 1, color: Colors.transparent),
                    cursorColor: Colors.transparent,
                    backgroundCursorColor: Colors.transparent,
                    keyboardType: TextInputType.number,
                    inputFormatters: [
                      FilteringTextInputFormatter.digitsOnly,
                      LengthLimitingTextInputFormatter(6),
                    ],
                    onChanged: (value) {
                      if (_hasError) setState(() => _hasError = false);
                      if (value.length == 6) _verifyCode();
                    },
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  // VERIFY BUTTON

  Widget _buildVerifyButton() {
    return SizedBox(
      width: double.infinity,
      height: 57,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [primary, secondary],
          ),
          borderRadius: BorderRadius.circular(17),
          boxShadow: [
            BoxShadow(
              color: primary.withOpacity(0.23),
              blurRadius: 20,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ElevatedButton(
          onPressed: _isLoading ? null : _verifyCode,
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.transparent,
            disabledBackgroundColor: Colors.transparent,
            shadowColor: Colors.transparent,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(17),
            ),
          ),
          child: _isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2.5,
                  ),
                )
              : const Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Verify Code',
                      style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 14,
                      ),
                    ),
                    SizedBox(width: 10),
                    Icon(
                      Icons.arrow_forward_rounded,
                      color: Colors.white,
                      size: 19,
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  // RESEND

  Widget _buildResendSection() {
    final canResend = _remainingSeconds == 0;

    final minutes =
        (_remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final seconds =
        (_remainingSeconds % 60).toString().padLeft(2, '0');

    return Column(
      children: [
        const Text(
          "Didn't receive the code?",
          style: TextStyle(
            color: muted,
            fontSize: 12,
          ),
        ),

        const SizedBox(height: 9),

        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              onTap: canResend ? _resendCode : null,
              child: Text(
                'Resend code',
                style: TextStyle(
                  color: canResend ? primary : muted,
                  fontSize: 12,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),

            if (!canResend) ...[
              const SizedBox(width: 9),
              Text(
                '$minutes:$seconds',
                style: const TextStyle(
                  color: dark,
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }

  Widget _buildFooter() {
    return const Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.verified_user_rounded,
          size: 15,
          color: success,
        ),
        SizedBox(width: 7),
        Text(
          'Your account security is our priority',
          style: TextStyle(
            color: muted,
            fontSize: 10,
          ),
        ),
      ],
    );
  }
}