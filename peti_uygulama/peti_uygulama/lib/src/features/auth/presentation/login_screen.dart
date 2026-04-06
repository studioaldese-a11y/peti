import 'dart:io' show Platform;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../data/auth_repository.dart';
import '../../../shared/services/fcm_service.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _identifierController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _isLoading = false;
  bool _isSocialLoading = false;
  bool _rememberMe = false;
  bool _obscurePassword = true;

  static const _prefKeyIdentifier = 'remembered_identifier';
  static const _prefKeyRememberMe = 'remember_me';

  // Design colors matching the reference
  static const Color _primaryOrange = Color(0xFFF48C25);
  static const Color _backgroundLight = Color(0xFFF8F7F5);
  @override
  void initState() {
    super.initState();
    _loadRememberedCredentials();
  }

  Future<void> _loadRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    final remembered = prefs.getBool(_prefKeyRememberMe) ?? false;
    final identifier = prefs.getString(_prefKeyIdentifier) ?? '';
    if (remembered && mounted) {
      setState(() {
        _rememberMe = true;
        _identifierController.text = identifier;
      });
    }
  }

  Future<void> _saveRememberedCredentials() async {
    final prefs = await SharedPreferences.getInstance();
    if (_rememberMe) {
      await prefs.setBool(_prefKeyRememberMe, true);
      await prefs.setString(_prefKeyIdentifier, _identifierController.text.trim());
    } else {
      await prefs.remove(_prefKeyRememberMe);
      await prefs.remove(_prefKeyIdentifier);
    }
  }

  Future<void> _signIn() async {
    final identifier = _identifierController.text.trim();
    final password = _passwordController.text.trim();

    if (identifier.isEmpty || password.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Lütfen tüm alanları doldurun.')),
      );
      return;
    }

    setState(() => _isLoading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithIdentifier(identifier, password);
      await _saveRememberedCredentials();
      await FcmService().updateTokenAfterLogin();
      if (mounted) {
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        String msg = 'Giriş başarısız.';
        final err = e.toString();
        if (err.contains('user-not-found')) {
          msg = 'Bu bilgilerle kayıtlı hesap bulunamadı.';
        } else if (err.contains('wrong-password') || err.contains('invalid-credential')) {
          msg = 'E-posta/kullanıcı adı veya şifre hatalı.';
        } else if (err.contains('too-many-requests')) {
          msg = 'Çok fazla deneme. Lütfen daha sonra tekrar deneyin.';
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(msg), backgroundColor: Colors.red.shade600),
        );
      }
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _signInWithGoogle() async {
    if (_isSocialLoading) return;
    setState(() => _isSocialLoading = true);
    try {
      await ref.read(authRepositoryProvider).signInWithGoogle();
      await FcmService().updateTokenAfterLogin();
      if (mounted) {
        context.go('/');
      }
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
      if (mounted) {
        context.go('/');
      }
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

  @override
  void dispose() {
    _identifierController.dispose();
    _passwordController.dispose();
    super.dispose();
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
    final inputBorderColor = const Color(0xFFE2E8F0);
    final inputBgColor = Colors.white;
    final hintColor = const Color(0xFF94A3B8);

    return Scaffold(
      backgroundColor: _backgroundLight,
      body: SafeArea(
        child: Column(
          children: [
            // Top Navigation: Close button + centered title
            Padding(
              padding: const EdgeInsets.only(left: 4, right: 4, top: 4, bottom: 2),
              child: Row(
                children: [
                  // Close button
                  IconButton(
                    onPressed: () => context.pop(),
                    icon: Icon(Icons.close, color: textColor, size: 24),
                    splashRadius: 24,
                    padding: const EdgeInsets.all(12),
                  ),
                  // Centered title
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(right: 48), // offset for close button
                      child: Text(
                        'Giriş',
                        textAlign: TextAlign.center,
                        style: _jakartaSans(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: textColor,
                          letterSpacing: -0.015 * 18,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Scrollable content
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Column(
                  children: [
                    // Logo section
                    const SizedBox(height: 48),
                    // Pets icon in rounded container
                    Container(
                      width: 80,
                      height: 80,
                      decoration: BoxDecoration(
                        color: _primaryOrange.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      child: const Icon(
                        Icons.pets,
                        size: 48,
                        color: _primaryOrange,
                      ),
                    ),
                    const SizedBox(height: 16),
                    // "Peti" heading
                    Text(
                      'Peti',
                      style: _jakartaSans(
                        fontSize: 40,
                        fontWeight: FontWeight.bold,
                        color: textColor,
                        letterSpacing: -0.5,
                      ),
                    ),
                    const SizedBox(height: 8),
                    // Subtitle
                    Text(
                      'Dostlarınız için en iyi bakım',
                      style: _jakartaSans(
                        fontSize: 14,
                        fontWeight: FontWeight.normal,
                        color: subtitleColor,
                      ),
                    ),
                    const SizedBox(height: 32),

                    // Login form
                    ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 480),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // E-posta label
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'E-posta',
                              style: _jakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),
                          // E-posta input
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: inputBgColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: inputBorderColor),
                            ),
                            child: TextField(
                              controller: _identifierController,
                              keyboardType: TextInputType.emailAddress,
                              textInputAction: TextInputAction.next,
                              style: _jakartaSans(
                                fontSize: 16,
                                color: textColor,
                              ),
                              decoration: InputDecoration(
                                hintText: 'e-posta@adresiniz.com',
                                hintStyle: _jakartaSans(
                                  fontSize: 16,
                                  color: hintColor,
                                ),
                                border: InputBorder.none,
                                contentPadding: const EdgeInsets.symmetric(
                                  horizontal: 15,
                                  vertical: 16,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 12),

                          // Şifre label
                          Padding(
                            padding: const EdgeInsets.only(bottom: 8),
                            child: Text(
                              'Şifre',
                              style: _jakartaSans(
                                fontSize: 16,
                                fontWeight: FontWeight.w500,
                                color: textColor,
                              ),
                            ),
                          ),
                          // Şifre input with visibility toggle
                          Container(
                            height: 56,
                            decoration: BoxDecoration(
                              color: inputBgColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: inputBorderColor),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _passwordController,
                                    obscureText: _obscurePassword,
                                    textInputAction: TextInputAction.done,
                                    onSubmitted: (_) => _signIn(),
                                    style: _jakartaSans(
                                      fontSize: 16,
                                      color: textColor,
                                    ),
                                    decoration: InputDecoration(
                                      hintText: '••••••••',
                                      hintStyle: _jakartaSans(
                                        fontSize: 16,
                                        color: hintColor,
                                      ),
                                      border: InputBorder.none,
                                      contentPadding: const EdgeInsets.symmetric(
                                        horizontal: 15,
                                        vertical: 16,
                                      ),
                                    ),
                                  ),
                                ),
                                // Visibility toggle
                                GestureDetector(
                                  onTap: () => setState(() => _obscurePassword = !_obscurePassword),
                                  child: Padding(
                                    padding: const EdgeInsets.only(right: 15),
                                    child: Icon(
                                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                                      color: hintColor,
                                      size: 22,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 8),

                          // Forgot password link
                          Align(
                            alignment: Alignment.centerRight,
                            child: GestureDetector(
                              onTap: () {
                                context.push('/forgot-password');
                              },
                              child: Text(
                                'Şifremi Unuttum',
                                style: _jakartaSans(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: _primaryOrange,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Giriş Yap Button
                          SizedBox(
                            width: double.infinity,
                            height: 56,
                            child: ElevatedButton(
                              onPressed: _isLoading ? null : _signIn,
                              style: ElevatedButton.styleFrom(
                                backgroundColor: _primaryOrange,
                                foregroundColor: Colors.white,
                                disabledBackgroundColor: _primaryOrange.withOpacity(0.6),
                                elevation: 4,
                                shadowColor: _primaryOrange.withOpacity(0.3),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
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
                                  : Text(
                                      'Giriş Yap',
                                      style: _jakartaSans(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: Colors.white,
                                      ),
                                    ),
                            ),
                          ),
                          const SizedBox(height: 24),

                          // Divider: "veya şununla devam et"
                          Row(
                            children: [
                              Expanded(child: Divider(color: inputBorderColor, height: 1)),
                              Padding(
                                padding: const EdgeInsets.symmetric(horizontal: 16),
                                child: Text(
                                  'veya şununla devam et',
                                  style: _jakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                    color: hintColor,
                                  ),
                                ),
                              ),
                              Expanded(child: Divider(color: inputBorderColor, height: 1)),
                            ],
                          ),
                          const SizedBox(height: 16),

                          // Social login buttons
                          _buildSocialButtons(inputBorderColor, inputBgColor),
                          const SizedBox(height: 32),

                          // Footer: Sign up link
                          Center(
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(
                                  'Hesabın yok mu? ',
                                  style: _jakartaSans(
                                    fontSize: 14,
                                    fontWeight: FontWeight.normal,
                                    color: subtitleColor,
                                  ),
                                ),
                                GestureDetector(
                                  onTap: () => context.push('/signup'),
                                  child: Text(
                                    'Kayıt Ol',
                                    style: _jakartaSans(
                                      fontSize: 14,
                                      fontWeight: FontWeight.bold,
                                      color: _primaryOrange,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 48),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButtons(Color borderColor, Color bgColor) {
    final textColor = const Color(0xFF334155);
    final isIOS = Platform.isIOS;

    final buttons = <Widget>[
      // Google button - always visible
      Expanded(
        child: _buildSocialButton(
          onPressed: _isSocialLoading ? null : _signInWithGoogle,
          icon: Text(
            'G',
            style: _jakartaSans(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF4285F4),
            ),
          ),
          label: 'Google',
          borderColor: borderColor,
          bgColor: bgColor,
          textColor: textColor,
        ),
      ),
    ];

    // Apple button - only on iOS
    if (isIOS) {
      buttons.add(const SizedBox(width: 16));
      buttons.add(
        Expanded(
          child: _buildSocialButton(
            onPressed: _isSocialLoading ? null : _signInWithApple,
            icon: Icon(
              Icons.apple,
              size: 22,
              color: const Color(0xFF0F172A),
            ),
            label: 'Apple',
            borderColor: borderColor,
            bgColor: bgColor,
            textColor: textColor,
          ),
        ),
      );
    }

    return _isSocialLoading
        ? const Center(
            child: Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: SizedBox(
                width: 24,
                height: 24,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              ),
            ),
          )
        : Row(children: buttons);
  }

  Widget _buildSocialButton({
    required VoidCallback? onPressed,
    required Widget icon,
    required String label,
    required Color borderColor,
    required Color bgColor,
    required Color textColor,
  }) {
    return OutlinedButton(
      onPressed: onPressed,
      style: OutlinedButton.styleFrom(
        foregroundColor: textColor,
        side: BorderSide(color: borderColor),
        backgroundColor: bgColor,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        minimumSize: const Size(0, 56),
        padding: EdgeInsets.zero,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          icon,
          const SizedBox(width: 8),
          Text(
            label,
            style: _jakartaSans(
              fontSize: 15,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
