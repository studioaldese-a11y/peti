import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/auth_repository.dart';

class ForgotPasswordScreen extends ConsumerStatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  ConsumerState<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends ConsumerState<ForgotPasswordScreen> {
  final _emailController = TextEditingController();
  final _codeControllers = List.generate(6, (_) => TextEditingController());
  final _codeFocusNodes = List.generate(6, (_) => FocusNode());
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  int _currentStep = 0; // 0=email, 1=code, 2=new password
  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  int _countdown = 0;
  Timer? _timer;

  static const Color _primaryOrange = Color(0xFFF48C25);
  static const Color _backgroundLight = Color(0xFFF8F7F5);
  TextStyle _jakartaSans({
    double fontSize = 14,
    FontWeight fontWeight = FontWeight.normal,
    Color? color,
    double? height,
    double? letterSpacing,
  }) {
    return GoogleFonts.plusJakartaSans(
      fontSize: fontSize,
      fontWeight: fontWeight,
      color: color,
      height: height,
      letterSpacing: letterSpacing,
    );
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      _showSnackBar('Lütfen e-posta adresinizi girin.');
      return;
    }
    if (!email.contains('@') || !email.contains('.')) {
      _showSnackBar('Geçerli bir e-posta adresi girin.');
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(email);
      if (mounted) {
        setState(() {
          _currentStep = 1;
          _startCountdown();
        });
        _showSnackBar('Doğrulama kodu e-postanıza gönderildi.', isError: false);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(_parseError(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _resendCode() async {
    if (_countdown > 0) return;
    setState(() => _isLoading = true);
    try {
      await ref.read(authRepositoryProvider).requestPasswordReset(_emailController.text.trim());
      if (mounted) {
        _startCountdown();
        for (var c in _codeControllers) {
          c.clear();
        }
        _codeFocusNodes[0].requestFocus();
        _showSnackBar('Yeni kod gönderildi.', isError: false);
      }
    } catch (e) {
      if (mounted) {
        _showSnackBar(_parseError(e.toString()));
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startCountdown() {
    _countdown = 60;
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (mounted) {
        setState(() {
          _countdown--;
          if (_countdown <= 0) t.cancel();
        });
      } else {
        t.cancel();
      }
    });
  }

  Future<void> _verifyAndResetPassword() async {
    final code = _codeControllers.map((c) => c.text).join();
    if (code.length != 6) {
      _showSnackBar('Lütfen 6 haneli kodu girin.');
      return;
    }

    setState(() => _currentStep = 2);
  }

  Future<void> _resetPassword() async {
    final password = _passwordController.text;
    final confirmPassword = _confirmPasswordController.text;

    if (password.isEmpty || confirmPassword.isEmpty) {
      _showSnackBar('Lütfen tüm alanları doldurun.');
      return;
    }
    if (password.length < 6) {
      _showSnackBar('Şifre en az 6 karakter olmalıdır.');
      return;
    }
    if (password != confirmPassword) {
      _showSnackBar('Şifreler uyuşmuyor.');
      return;
    }

    final code = _codeControllers.map((c) => c.text).join();

    setState(() => _isLoading = true);
    try {
      await ref.read(authRepositoryProvider).confirmPasswordReset(
        _emailController.text.trim(),
        code,
        password,
      );
      if (mounted) {
        _showSnackBar('Şifreniz başarıyla güncellendi!', isError: false);
        await Future.delayed(const Duration(seconds: 1));
        if (mounted) context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        final errMsg = _parseError(e.toString());
        // Kod hatası varsa geri dön
        if (errMsg.contains('hatalı') || errMsg.contains('süresi dolmuş') || errMsg.contains('yanlış')) {
          setState(() => _currentStep = 1);
        }
        _showSnackBar(errMsg);
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _parseError(String err) {
    if (err.contains('resource-exhausted')) {
      final match = RegExp(r'(\d+) saniye').firstMatch(err);
      if (match != null) return 'Yeni kod göndermek için ${match.group(1)} saniye bekleyin.';
      return 'Çok fazla deneme. Lütfen daha sonra tekrar deneyin.';
    }
    if (err.contains('deadline-exceeded')) return 'Kodun süresi dolmuş. Lütfen yeni kod talep edin.';
    if (err.contains('invalid-argument')) {
      if (err.contains('hatalı')) {
        final match = RegExp(r'(\d+) deneme').firstMatch(err);
        if (match != null) return 'Kod hatalı. ${match.group(1)} deneme hakkınız kaldı.';
        return 'Girdiğiniz kod hatalı.';
      }
      return 'Geçersiz bilgi girdiniz.';
    }
    if (err.contains('internal')) return 'Bir hata oluştu. Lütfen tekrar deneyin.';
    return 'Bir hata oluştu.';
  }

  void _showSnackBar(String message, {bool isError = true}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.red.shade600 : Colors.green.shade600,
      ),
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    for (var c in _codeControllers) {
      c.dispose();
    }
    for (var f in _codeFocusNodes) {
      f.dispose();
    }
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {    final cardBgColor = Colors.white;
    final textColor = const Color(0xFF1E293B);
    final subtitleColor = const Color(0xFF64748B);
    final inputBgColor = const Color(0xFFF8F7F5);
    final inputBorderColor = const Color(0xFFE2E8F0);

    return Scaffold(
      backgroundColor: _backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () {
                      if (_currentStep > 0) {
                        setState(() => _currentStep--);
                      } else {
                        context.pop();
                      }
                    },
                    icon: Icon(Icons.arrow_back, color: textColor),
                  ),
                  Expanded(
                    child: Text(
                      'Şifremi Unuttum',
                      textAlign: TextAlign.center,
                      style: _jakartaSans(
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        color: textColor,
                      ),
                    ),
                  ),
                  const SizedBox(width: 48), // Balance for back button
                ],
              ),
            ),

            // Step indicator
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Row(
                children: List.generate(3, (i) {
                  return Expanded(
                    child: Container(
                      height: 4,
                      margin: EdgeInsets.only(right: i < 2 ? 8 : 0),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(2),
                        color: i <= _currentStep ? _primaryOrange : inputBorderColor,
                      ),
                    ),
                  );
                }),
              ),
            ),

            // Content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 300),
                  child: _currentStep == 0
                      ? _buildEmailStep(textColor, subtitleColor, inputBgColor, inputBorderColor)
                      : _currentStep == 1
                          ? _buildCodeStep(textColor, subtitleColor, inputBgColor, inputBorderColor)
                          : _buildPasswordStep(textColor, subtitleColor, inputBgColor, inputBorderColor),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Step 1: Email Input
  Widget _buildEmailStep(Color textColor, Color subtitleColor, Color inputBgColor, Color inputBorderColor) {
    return Column(
      key: const ValueKey('email_step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        // Icon
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _primaryOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.lock_reset_rounded, size: 40, color: _primaryOrange),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Şifreni Sıfırla',
            style: _jakartaSans(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Hesabınıza kayıtlı e-posta adresini girin.\nSize 6 haneli bir doğrulama kodu göndereceğiz.',
            textAlign: TextAlign.center,
            style: _jakartaSans(fontSize: 14, color: subtitleColor, height: 1.5),
          ),
        ),
        const SizedBox(height: 32),

        // Email field
        Text(
          'E-posta',
          style: _jakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _emailController,
          keyboardType: TextInputType.emailAddress,
          style: _jakartaSans(fontSize: 16, color: textColor),
          decoration: InputDecoration(
            hintText: 'ornek@email.com',
            hintStyle: _jakartaSans(fontSize: 15, color: subtitleColor.withOpacity(0.5)),
            filled: true,
            fillColor: inputBgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _primaryOrange, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
          ),
        ),
        const SizedBox(height: 24),

        // Send button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _sendCode,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text('Kod Gönder', style: _jakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  // Step 2: Code Verification
  Widget _buildCodeStep(Color textColor, Color subtitleColor, Color inputBgColor, Color inputBorderColor) {
    return Column(
      key: const ValueKey('code_step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _primaryOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.email_outlined, size: 40, color: _primaryOrange),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Doğrulama Kodu',
            style: _jakartaSans(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            '${_emailController.text.trim()} adresine\ngönderilen 6 haneli kodu girin.',
            textAlign: TextAlign.center,
            style: _jakartaSans(fontSize: 14, color: subtitleColor, height: 1.5),
          ),
        ),
        const SizedBox(height: 32),

        // Code input boxes
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: List.generate(6, (i) {
            return SizedBox(
              width: 48,
              height: 56,
              child: TextField(
                controller: _codeControllers[i],
                focusNode: _codeFocusNodes[i],
                textAlign: TextAlign.center,
                keyboardType: TextInputType.number,
                maxLength: 1,
                style: _jakartaSans(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: InputDecoration(
                  counterText: '',
                  filled: true,
                  fillColor: inputBgColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: inputBorderColor),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide(color: inputBorderColor),
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: _primaryOrange, width: 2),
                  ),
                  contentPadding: const EdgeInsets.symmetric(vertical: 14),
                ),
                onChanged: (value) {
                  if (value.isNotEmpty && i < 5) {
                    _codeFocusNodes[i + 1].requestFocus();
                  } else if (value.isEmpty && i > 0) {
                    _codeFocusNodes[i - 1].requestFocus();
                  }
                },
              ),
            );
          }),
        ),
        const SizedBox(height: 16),

        // Resend code
        Center(
          child: _countdown > 0
              ? Text(
                  'Yeni kod gönder ($_countdown s)',
                  style: _jakartaSans(fontSize: 14, color: subtitleColor),
                )
              : GestureDetector(
                  onTap: _isLoading ? null : _resendCode,
                  child: Text(
                    'Tekrar Gönder',
                    style: _jakartaSans(fontSize: 14, fontWeight: FontWeight.bold, color: _primaryOrange),
                  ),
                ),
        ),
        const SizedBox(height: 24),

        // Verify button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _verifyAndResetPassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text('Doğrula', style: _jakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }

  // Step 3: New Password
  Widget _buildPasswordStep(Color textColor, Color subtitleColor, Color inputBgColor, Color inputBorderColor) {
    return Column(
      key: const ValueKey('password_step'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 32),
        Center(
          child: Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: _primaryOrange.withOpacity(0.12),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(Icons.vpn_key_rounded, size: 40, color: _primaryOrange),
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            'Yeni Şifre Belirle',
            style: _jakartaSans(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
          ),
        ),
        const SizedBox(height: 8),
        Center(
          child: Text(
            'Hesabınız için yeni bir şifre belirleyin.',
            textAlign: TextAlign.center,
            style: _jakartaSans(fontSize: 14, color: subtitleColor, height: 1.5),
          ),
        ),
        const SizedBox(height: 32),

        // New password field
        Text(
          'Yeni Şifre',
          style: _jakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _passwordController,
          obscureText: _obscurePassword,
          style: _jakartaSans(fontSize: 16, color: textColor),
          decoration: InputDecoration(
            hintText: 'En az 6 karakter',
            hintStyle: _jakartaSans(fontSize: 15, color: subtitleColor.withOpacity(0.5)),
            filled: true,
            fillColor: inputBgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _primaryOrange, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: IconButton(
              icon: Icon(
                _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: subtitleColor,
              ),
              onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Confirm password field
        Text(
          'Şifre Tekrar',
          style: _jakartaSans(fontSize: 14, fontWeight: FontWeight.w600, color: textColor),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _confirmPasswordController,
          obscureText: _obscureConfirmPassword,
          style: _jakartaSans(fontSize: 16, color: textColor),
          decoration: InputDecoration(
            hintText: 'Şifrenizi tekrar girin',
            hintStyle: _jakartaSans(fontSize: 15, color: subtitleColor.withOpacity(0.5)),
            filled: true,
            fillColor: inputBgColor,
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide(color: inputBorderColor),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: const BorderSide(color: _primaryOrange, width: 1.5),
            ),
            contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
            suffixIcon: IconButton(
              icon: Icon(
                _obscureConfirmPassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                color: subtitleColor,
              ),
              onPressed: () => setState(() => _obscureConfirmPassword = !_obscureConfirmPassword),
            ),
          ),
        ),
        const SizedBox(height: 24),

        // Reset button
        SizedBox(
          width: double.infinity,
          height: 56,
          child: ElevatedButton(
            onPressed: _isLoading ? null : _resetPassword,
            style: ElevatedButton.styleFrom(
              backgroundColor: _primaryOrange,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              elevation: 0,
            ),
            child: _isLoading
                ? const SizedBox(
                    width: 22, height: 22,
                    child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                  )
                : Text('Şifreyi Güncelle', style: _jakartaSans(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.white)),
          ),
        ),
      ],
    );
  }
}
