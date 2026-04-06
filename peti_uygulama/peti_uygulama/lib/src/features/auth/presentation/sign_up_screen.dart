import 'dart:io' show Platform;
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../data/auth_repository.dart';
import '../../../shared/services/fcm_service.dart';

class SignUpScreen extends ConsumerStatefulWidget {
  const SignUpScreen({super.key});

  @override
  ConsumerState<SignUpScreen> createState() => _SignUpScreenState();
}

class _SignUpScreenState extends ConsumerState<SignUpScreen> {
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _firstNameController = TextEditingController();
  final _lastNameController = TextEditingController();
  final _usernameController = TextEditingController();
  DateTime? _selectedDate;
  bool _isLoading = false;
  bool _isSocialLoading = false;
  bool _obscurePassword = true;

  // Design colors matching the reference
  static const Color _primaryOrange = Color(0xFFF48C25);
  static const Color _backgroundLight = Color(0xFFF8F6F6);
  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _usernameController.dispose();
    super.dispose();
  }

  Future<void> _signUp() async {
    if (_emailController.text.isEmpty ||
        _passwordController.text.isEmpty ||
        _firstNameController.text.isEmpty ||
        _lastNameController.text.isEmpty ||
        _usernameController.text.isEmpty ||
        _selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm alanları doldurun.')),
      );
      return;
    }

    if (_passwordController.text.length < 6) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Şifre en az 6 karakter olmalıdır.')),
      );
      return;
    }

    setState(() => _isLoading = true);

    try {
      await ref.read(authRepositoryProvider).createUserWithEmailAndPassword(
            _emailController.text.trim(),
            _passwordController.text.trim(),
            firstName: _firstNameController.text.trim(),
            lastName: _lastNameController.text.trim(),
            username: _usernameController.text.trim(),
            birthDate: _selectedDate,
          );

      await FcmService().updateTokenAfterLogin();
      if (mounted) {
        context.go('/verify-email');
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isLoading = false);
        String msg = e.toString().replaceAll('Exception: ', '');
        if (msg.contains('email-already-in-use')) {
          msg = 'Bu email adresi zaten kayıtlı.';
        } else if (msg.contains('weak-password')) {
          msg = 'Şifre çok zayıf, daha güçlü bir şifre deneyin.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red.shade600),
        );
      }
    }
  }

  Future<void> _pickDate() async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(now.year - 18),
      firstDate: DateTime(1900),
      lastDate: now,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: Theme.of(context).colorScheme.copyWith(
                  primary: _primaryOrange,
                  onPrimary: Colors.white,
                ),
          ),
          child: child!,
        );
      },
    );
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isSocialLoading) return;
    setState(() => _isSocialLoading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      await FcmService().updateTokenAfterLogin();
      if (mounted) context.go('/');
    } catch (e) {
      if (mounted) {
        final err = e.toString();
        if (!err.contains('sign-in-cancelled')) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('Google ile giriş başarısız: ${_friendlyError(err)}'),
              backgroundColor: Colors.red.shade600,
            ),
          );
        }
      }
    } finally {
      if (mounted) setState(() => _isSocialLoading = false);
    }
  }

  Future<void> _signInWithApple() async {
    if (_isSocialLoading) return;
    setState(() => _isSocialLoading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithApple();
      await FcmService().updateTokenAfterLogin();
      if (mounted) context.go('/');
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Apple ile giriş başarısız: ${_friendlyError(e.toString())}'),
            backgroundColor: Colors.red.shade600,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isSocialLoading = false);
    }
  }

  String _friendlyError(String err) {
    if (err.contains('network-request-failed')) return 'İnternet bağlantınızı kontrol edin.';
    if (err.contains('too-many-requests')) return 'Çok fazla deneme. Lütfen bekleyin.';
    if (err.contains('account-exists-with-different-credential')) {
      return 'Bu e-posta adresiyle farklı bir giriş yöntemi kullanılmış.';
    }
    return 'Bir hata oluştu.';
  }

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

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);    final textColor = const Color(0xFF0F172A);
    final subtitleColor = const Color(0xFF64748B);
    final labelColor = const Color(0xFF475569);
    final inputBorderColor = const Color(0xFFE2E8F0);
    final inputBgColor = Colors.white.withOpacity(0.8);
    final hintColor = const Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: _backgroundLight,
      body: Stack(
        children: [
          // Artistic gradient background
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.topRight,
                  radius: 1.2,
                  colors: [
                    _primaryOrange.withOpacity(0.12),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.bottomLeft,
                  radius: 1.0,
                  colors: [
                    _primaryOrange.withOpacity(0.06),
                    Colors.transparent,
                  ],
                ),
              ),
            ),
          ),

          // Decorative blur circle top-right
          Positioned(
            top: 80,
            right: -40,
            child: Container(
              width: 200,
              height: 200,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: _primaryOrange.withOpacity(0.1),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: const SizedBox(),
              ),
            ),
          ),

          // Decorative blur at bottom
          Positioned(
            bottom: -40,
            left: 0,
            right: 0,
            child: Container(
              height: 120,
              decoration: BoxDecoration(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(100)),
                color: _primaryOrange.withOpacity(0.05),
              ),
              child: BackdropFilter(
                filter: ImageFilter.blur(sigmaX: 40, sigmaY: 40),
                child: const SizedBox(),
              ),
            ),
          ),

          // Main content
          SafeArea(
            child: Column(
              children: [
                // Top bar with back button
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 40,
                          height: 40,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: Colors.white.withOpacity(0.5),
                          ),
                          child: Icon(
                            Icons.arrow_back,
                            size: 20,
                            color: textColor,
                          ),
                        ),
                      ),
                      const Spacer(),
                    ],
                  ),
                ),

                // Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      children: [
                        const SizedBox(height: 8),

                        // Logo with glow
                        _buildLogo(),
                        const SizedBox(height: 16),

                        // Title
                        Text(
                          'Hesap Oluştur',
                          style: _jakartaSans(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: textColor,
                            letterSpacing: -0.5,
                          ),
                        ),
                        const SizedBox(height: 8),

                        // Subtitle
                        Text(
                          'Premium evcil hayvan topluluğumuza katılın.',
                          style: _jakartaSans(
                            fontSize: 15,
                            color: subtitleColor,
                          ),
                        ),
                        const SizedBox(height: 28),

                        // Glass panel form card
                        _buildGlassFormCard(
                          textColor: textColor,
                          labelColor: labelColor,
                          inputBorderColor: inputBorderColor,
                          inputBgColor: inputBgColor,
                          hintColor: hintColor,
                        ),

                        const SizedBox(height: 28),

                        // Already have account link
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              'Zaten hesabın var mı? ',
                              style: _jakartaSans(
                                fontSize: 14,
                                color: subtitleColor,
                              ),
                            ),
                            GestureDetector(
                              onTap: () => context.go('/login'),
                              child: Text(
                                'Giriş Yap',
                                style: _jakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: _primaryOrange,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Divider: "OR CONTINUE WITH"
                        Row(
                          children: [
                            Expanded(
                              child: Container(
                                height: 1,
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.symmetric(horizontal: 16),
                              child: Text(
                                'VEYA ŞUNUNLA DEVAM ET',
                                style: _jakartaSans(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w500,
                                  color: hintColor,
                                  letterSpacing: 1.5,
                                ),
                              ),
                            ),
                            Expanded(
                              child: Container(
                                height: 1,
                                color: const Color(0xFFCBD5E1),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),

                        // Social login buttons
                        _buildSocialButtons(),
                        const SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLogo() {
    return Stack(
      alignment: Alignment.center,
      children: [
        // Glow behind logo
        Container(
          width: 100,
          height: 100,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _primaryOrange.withOpacity(0.2),
          ),
          child: BackdropFilter(
            filter: ImageFilter.blur(sigmaX: 24, sigmaY: 24),
            child: const SizedBox(),
          ),
        ),
        // Logo container
        Container(
          width: 88,
          height: 88,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withOpacity(0.5),
              width: 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: const Icon(
            Icons.pets,
            size: 48,
            color: _primaryOrange,
          ),
        ),
      ],
    );
  }

  Widget _buildGlassFormCard({
    required Color textColor,
    required Color labelColor,
    required Color inputBorderColor,
    required Color inputBgColor,
    required Color hintColor,
  }) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.7),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: Colors.white.withOpacity(0.3),
            ),
            boxShadow: [
              BoxShadow(
                color: _primaryOrange.withOpacity(0.05),
                blurRadius: 20,
                offset: const Offset(0, 8),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // First Name & Surname side by side
              Row(
                children: [
                  Expanded(
                    child: _buildLabeledInput(
                      label: 'Ad',
                      controller: _firstNameController,
                      hintText: 'John',
                      labelColor: labelColor,
                      inputBorderColor: inputBorderColor,
                      inputBgColor: inputBgColor,
                      hintColor: hintColor,
                      textColor: textColor,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildLabeledInput(
                      label: 'Soyad',
                      controller: _lastNameController,
                      hintText: 'Doe',
                      labelColor: labelColor,
                      inputBorderColor: inputBorderColor,
                      inputBgColor: inputBgColor,
                      hintColor: hintColor,
                      textColor: textColor,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Username
              _buildLabeledInput(
                label: 'Kullanıcı Adı',
                controller: _usernameController,
                hintText: 'johndoe_pets',
                prefixIcon: Icons.alternate_email,
                labelColor: labelColor,
                inputBorderColor: inputBorderColor,
                inputBgColor: inputBgColor,
                hintColor: hintColor,
                textColor: textColor,
              ),
              const SizedBox(height: 16),

              // Date of Birth
              _buildDateField(
                labelColor: labelColor,
                inputBorderColor: inputBorderColor,
                inputBgColor: inputBgColor,
                hintColor: hintColor,
                textColor: textColor,
              ),
              const SizedBox(height: 16),

              // Email
              _buildLabeledInput(
                label: 'E-posta Adresi',
                controller: _emailController,
                hintText: 'john@example.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                labelColor: labelColor,
                inputBorderColor: inputBorderColor,
                inputBgColor: inputBgColor,
                hintColor: hintColor,
                textColor: textColor,
              ),
              const SizedBox(height: 16),

              // Password
              _buildPasswordField(
                labelColor: labelColor,
                inputBorderColor: inputBorderColor,
                inputBgColor: inputBgColor,
                hintColor: hintColor,
                textColor: textColor,
              ),
              const SizedBox(height: 20),

              // Sign Up button
              _buildSignUpButton(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabeledInput({
    required String label,
    required TextEditingController controller,
    required String hintText,
    IconData? prefixIcon,
    TextInputType? keyboardType,
    required Color labelColor,
    required Color inputBorderColor,
    required Color inputBgColor,
    required Color hintColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            label,
            style: _jakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
        ),
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: inputBgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: inputBorderColor),
          ),
          child: TextField(
            controller: controller,
            keyboardType: keyboardType,
            textInputAction: TextInputAction.next,
            style: _jakartaSans(
              fontSize: 15,
              color: textColor,
            ),
            decoration: InputDecoration(
              hintText: hintText,
              hintStyle: _jakartaSans(
                fontSize: 15,
                color: hintColor,
              ),
              prefixIcon: prefixIcon != null
                  ? Padding(
                      padding: const EdgeInsets.only(left: 14, right: 8),
                      child: Icon(prefixIcon, size: 20, color: hintColor),
                    )
                  : null,
              prefixIconConstraints: prefixIcon != null
                  ? const BoxConstraints(minWidth: 42, minHeight: 0)
                  : null,
              border: InputBorder.none,
              contentPadding: EdgeInsets.symmetric(
                horizontal: prefixIcon != null ? 0 : 16,
                vertical: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDateField({
    required Color labelColor,
    required Color inputBorderColor,
    required Color inputBgColor,
    required Color hintColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Doğum Tarihi',
            style: _jakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
        ),
        GestureDetector(
          onTap: _pickDate,
          child: Container(
            height: 52,
            decoration: BoxDecoration(
              color: inputBgColor,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: inputBorderColor),
            ),
            child: Row(
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 14, right: 8),
                  child: Icon(Icons.calendar_today, size: 20, color: hintColor),
                ),
                Expanded(
                  child: Text(
                    _selectedDate == null
                        ? 'gg/aa/yyyy'
                        : '${_selectedDate!.day.toString().padLeft(2, '0')}/${_selectedDate!.month.toString().padLeft(2, '0')}/${_selectedDate!.year}',
                    style: _jakartaSans(
                      fontSize: 15,
                      color: _selectedDate == null ? hintColor : textColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPasswordField({
    required Color labelColor,
    required Color inputBorderColor,
    required Color inputBgColor,
    required Color hintColor,
    required Color textColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 6),
          child: Text(
            'Şifre',
            style: _jakartaSans(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: labelColor,
            ),
          ),
        ),
        Container(
          height: 52,
          decoration: BoxDecoration(
            color: inputBgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: inputBorderColor),
          ),
          child: Row(
            children: [
              Padding(
                padding: const EdgeInsets.only(left: 14, right: 8),
                child: Icon(Icons.lock_outline, size: 20, color: hintColor),
              ),
              Expanded(
                child: TextField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  textInputAction: TextInputAction.done,
                  onSubmitted: (_) => _signUp(),
                  style: _jakartaSans(
                    fontSize: 15,
                    color: textColor,
                  ),
                  decoration: InputDecoration(
                    hintText: '••••••••',
                    hintStyle: _jakartaSans(
                      fontSize: 15,
                      color: hintColor,
                    ),
                    border: InputBorder.none,
                    contentPadding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                child: Padding(
                  padding: const EdgeInsets.only(right: 14),
                  child: Icon(
                    _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                    size: 20,
                    color: hintColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSignUpButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _signUp,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryOrange,
          foregroundColor: Colors.white,
          disabledBackgroundColor: _primaryOrange.withOpacity(0.6),
          elevation: 6,
          shadowColor: _primaryOrange.withOpacity(0.3),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    'Kayıt Ol',
                    style: _jakartaSans(
                      fontSize: 17,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  const Icon(Icons.arrow_forward, size: 20, color: Colors.white),
                ],
              ),
      ),
    );
  }

  Widget _buildSocialButtons() {
    final borderColor = const Color(0xFFE2E8F0);
    final bgColor = Colors.white;

    if (_isSocialLoading) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 12),
        child: SizedBox(
          width: 24,
          height: 24,
          child: CircularProgressIndicator(strokeWidth: 2.5),
        ),
      );
    }

    final buttons = <Widget>[
      // Google button
      _buildSocialCircleButton(
        onTap: _signInWithGoogle,
        borderColor: borderColor,
        bgColor: bgColor,
        child: _buildGoogleIcon(),
      ),
    ];

    // Apple button - only on iOS
    try {
      if (Platform.isIOS) {
        buttons.add(const SizedBox(width: 16));
        buttons.add(
          _buildSocialCircleButton(
            onTap: _signInWithApple,
            borderColor: borderColor,
            bgColor: bgColor,
            child: Icon(
              Icons.apple,
              size: 24,
              color: const Color(0xFF0F172A),
            ),
          ),
        );
      }
    } catch (_) {
      // Not on a mobile platform, skip
    }

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: buttons,
    );
  }

  Widget _buildSocialCircleButton({
    required VoidCallback onTap,
    required Color borderColor,
    required Color bgColor,
    required Widget child,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 56,
        height: 56,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bgColor,
          border: Border.all(color: borderColor),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Center(child: child),
      ),
    );
  }

  Widget _buildGoogleIcon() {
    return SizedBox(
      width: 22,
      height: 22,
      child: CustomPaint(
        painter: _GoogleLogoPainter(),
      ),
    );
  }
}

class _GoogleLogoPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final double w = size.width;
    final double h = size.height;

    // Blue arc (top-right)
    final bluePaint = Paint()
      ..color = const Color(0xFF4285F4)
      ..style = PaintingStyle.fill;
    final blueRect = Rect.fromLTWH(0, 0, w, h);
    canvas.drawArc(blueRect, -0.6, 1.8, true, bluePaint);

    // Green arc (bottom-right)
    final greenPaint = Paint()
      ..color = const Color(0xFF34A853)
      ..style = PaintingStyle.fill;
    canvas.drawArc(blueRect, 1.2, 1.2, true, greenPaint);

    // Yellow arc (bottom-left)
    final yellowPaint = Paint()
      ..color = const Color(0xFFFBBC05)
      ..style = PaintingStyle.fill;
    canvas.drawArc(blueRect, 2.4, 1.0, true, yellowPaint);

    // Red arc (top-left)
    final redPaint = Paint()
      ..color = const Color(0xFFEA4335)
      ..style = PaintingStyle.fill;
    canvas.drawArc(blueRect, 3.4, 1.0, true, redPaint);

    // White center circle
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(w / 2, h / 2), w * 0.32, whitePaint);

    // Blue bar on right side
    canvas.drawRect(
      Rect.fromLTWH(w * 0.5, h * 0.35, w * 0.45, h * 0.3),
      bluePaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
