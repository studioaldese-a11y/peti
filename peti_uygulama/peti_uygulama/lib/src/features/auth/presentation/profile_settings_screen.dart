import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:cloud_functions/cloud_functions.dart';
import '../data/auth_repository.dart';
import '../data/user_repository.dart';

// ─── Design tokens ──────────────────────────────────────────────────────────
const Color _primary = Color(0xFFF48C25);
const Color _bgLight = Color(0xFFF8F7F5);
const Color _surfaceLight = Color(0xFFFFFFFF);

TextStyle _font({
  double fontSize = 14,
  FontWeight fontWeight = FontWeight.w500,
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

// ─── Screen ─────────────────────────────────────────────────────────────────
class ProfileSettingsScreen extends ConsumerStatefulWidget {
  const ProfileSettingsScreen({super.key});

  @override
  ConsumerState<ProfileSettingsScreen> createState() =>
      _ProfileSettingsScreenState();
}

class _ProfileSettingsScreenState extends ConsumerState<ProfileSettingsScreen> {
  final _usernameController = TextEditingController();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isChangingUsername = false;
  bool _isChangingPassword = false;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;
  Color get _bg => _bgLight;
  Color get _surface => _surfaceLight;
  Color get _textMain => const Color(0xFF0F172A);
  Color get _textSec => const Color(0xFF64748B);

  @override
  void dispose() {
    _usernameController.dispose();
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _showError(String msg) {
    setState(() {
      _errorMessage = msg;
      _successMessage = null;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _errorMessage == msg) {
        setState(() => _errorMessage = null);
      }
    });
  }

  void _showSuccess(String msg) {
    setState(() {
      _successMessage = msg;
      _errorMessage = null;
    });
    Future.delayed(const Duration(seconds: 4), () {
      if (mounted && _successMessage == msg) {
        setState(() => _successMessage = null);
      }
    });
  }

  // ─── Actions ──────────────────────────────────────────────────────────────
  Future<void> _changeUsername() async {
    final newUsername = _usernameController.text.trim();
    if (newUsername.isEmpty) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final profile = ref.read(currentUserProfileProvider).asData?.value;
      if (profile == null) throw Exception('Profil bulunamadı.');

      if (!profile.canChangeUsername) {
        throw Exception(
          'Kullanıcı adınızı ${profile.daysUntilUsernameChange} gün sonra değiştirebilirsiniz.',
        );
      }

      await ref.read(userRepositoryProvider).changeUsername(
            profile.uid,
            profile.username ?? '',
            newUsername,
          );

      _showSuccess('Kullanıcı adı başarıyla değiştirildi!');
      setState(() => _isChangingUsername = false);
    } catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _changePassword() async {
    final currentPw = _currentPasswordController.text;
    final newPw = _newPasswordController.text;
    final confirmPw = _confirmPasswordController.text;

    if (currentPw.isEmpty || newPw.isEmpty || confirmPw.isEmpty) {
      _showError('Tüm alanları doldurun.');
      return;
    }

    if (newPw != confirmPw) {
      _showError('Yeni şifreler eşleşmiyor.');
      return;
    }

    if (newPw.length < 6) {
      _showError('Yeni şifre en az 6 karakter olmalı.');
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      await ref.read(authRepositoryProvider).changePassword(currentPw, newPw);

      _showSuccess('Şifre başarıyla değiştirildi!');
      setState(() {
        _isChangingPassword = false;
        _currentPasswordController.clear();
        _newPasswordController.clear();
        _confirmPasswordController.clear();
      });
    } catch (e) {
      String msg = 'Şifre değiştirilemedi.';
      final errorStr = e.toString();
      if (errorStr.contains('wrong-password') ||
          errorStr.contains('invalid-credential')) {
        msg = 'Mevcut şifre yanlış.';
      } else if (errorStr.contains('weak-password')) {
        msg = 'Yeni şifre çok zayıf.';
      }
      _showError(msg);
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteAccount() async {
    final confirmed = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Dialog(
        backgroundColor: _surface,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(16),
                child: Image.asset(
                  'assets/images/delete_account_confirm.jpg',
                  height: 200,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) {
                    return Container(
                      height: 200,
                      width: double.infinity,
                      color: Colors.grey[300],
                      alignment: Alignment.center,
                      child: const Icon(Icons.image_not_supported,
                          size: 50, color: Colors.grey),
                    );
                  },
                ),
              ),
              const SizedBox(height: 20),
              Text(
                'Hesabını Silmek İstediğine Emin Misin?',
                textAlign: TextAlign.center,
                style: _font(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: _textMain),
              ),
              const SizedBox(height: 12),
              Text(
                'Bu işlem geri alınamaz. Tüm verileriniz, evcil hayvanlarınız ve kayıtlı bilgileriniz kalıcı olarak silinecektir.',
                textAlign: TextAlign.center,
                style: _font(
                  fontSize: 14,
                  fontWeight: FontWeight.w400,
                  color: _textSec,
                  height: 1.5,
                ),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(ctx).pop(false),
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        side: BorderSide(color: Colors.grey[300]!),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('Vazgeç',
                          style: _font(
                              fontWeight: FontWeight.w600,
                              color: Colors.grey)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(ctx).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('Evet, Sil',
                          style: _font(
                              fontWeight: FontWeight.w600,
                              color: Colors.white)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );

    if (confirmed != true || !mounted) return;

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final callable =
          FirebaseFunctions.instanceFor(region: 'europe-west1')
              .httpsCallable('deleteUserAccount');
      await callable.call();

      if (mounted) {
        Navigator.of(context).pop();
        await ref.read(authRepositoryProvider).signOut();
        if (mounted) context.go('/login');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        _showError('Hesap silinirken bir hata oluştu: $e');
      }
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD
  // ═══════════════════════════════════════════════════════════════════════════
  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(currentUserProfileProvider);

    return Scaffold(
      backgroundColor: _bg,
      body: SafeArea(
        child: Column(
          children: [
            _buildHeader(),
            Expanded(
              child: profileAsync.when(
                loading: () => const Center(
                    child: CircularProgressIndicator(color: _primary)),
                error: (e, _) => Center(
                    child: Text('Hata: $e',
                        style: _font(color: _textMain))),
                data: (profile) {
                  if (profile == null) {
                    return Center(
                        child: Text('Profil bulunamadı.',
                            style: _font(color: _textMain)));
                  }
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
                    children: [
                      // ── Messages ──────────────────────────────
                      if (_errorMessage != null)
                        _buildMessage(_errorMessage!, Colors.red),
                      if (_successMessage != null)
                        _buildMessage(_successMessage!, Colors.green),

                      // ── Section 1: Kişisel Bilgiler ───────────
                      const SizedBox(height: 16),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 12),
                        child: Text(
                          'Kişisel Bilgiler',
                          style: _font(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _textMain,
                          ),
                        ),
                      ),
                      _buildPersonalInfoCard(profile),

                      // ── Section 2: Hesap İşlemleri ────────────
                      const SizedBox(height: 32),
                      Padding(
                        padding: const EdgeInsets.only(left: 4, bottom: 12),
                        child: Text(
                          'Hesap İşlemleri',
                          style: _font(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: _textMain,
                          ),
                        ),
                      ),
                      _buildUsernameAccordion(profile),
                      const SizedBox(height: 12),
                      _buildPasswordAccordion(),

                      // ── Hesabı Sil ────────────────────────────
                      const SizedBox(height: 32),
                      _buildDeleteButton(),
                      const SizedBox(height: 32),
                    ],
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      decoration: BoxDecoration(
        color: _bg.withValues(alpha: 0.80),
        border: Border(
          bottom: BorderSide(color: _primary.withValues(alpha: 0.10)),
        ),
      ),
      child: ClipRect(
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Row(
            children: [
              IconButton(
                onPressed: () => context.pop(),
                icon: Icon(Icons.arrow_back, color: _textMain),
                style: IconButton.styleFrom(shape: const CircleBorder()),
              ),
              const SizedBox(width: 2),
              Text(
                'Ayarlar',
                style: _font(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: _textMain,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PERSONAL INFO CARD
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPersonalInfoCard(dynamic profile) {
    final items = <_InfoItem>[
      _InfoItem(Icons.person, 'Ad', profile.firstName ?? '-'),
      _InfoItem(Icons.badge_outlined, 'Soyad', profile.lastName ?? '-'),
      _InfoItem(Icons.mail_outlined, 'E-mail', profile.email),
      _InfoItem(
        Icons.cake_outlined,
        'Doğum Tarihi',
        profile.birthDate != null
            ? '${profile.birthDate!.day.toString().padLeft(2, '0')}/${profile.birthDate!.month.toString().padLeft(2, '0')}/${profile.birthDate!.year}'
            : '-',
      ),
      _InfoItem(
        Icons.calendar_today_outlined,
        'Kayıt Tarihi',
        '${profile.createdAt.day.toString().padLeft(2, '0')}/${profile.createdAt.month.toString().padLeft(2, '0')}/${profile.createdAt.year}',
      ),
    ];

    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primary.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: List.generate(items.length, (i) {
          final item = items[i];
          final isLast = i == items.length - 1;
          return Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    // Icon container
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: _primary.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Icon(item.icon, color: _primary, size: 20),
                    ),
                    const SizedBox(width: 16),
                    // Label + value
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.label,
                            style: _font(
                              fontSize: 13,
                              fontWeight: FontWeight.w400,
                              color: _textSec,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            item.value,
                            style: _font(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: _textMain,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              if (!isLast)
                Divider(
                  height: 1,
                  thickness: 1,
                  color: _primary.withValues(alpha: 0.05),
                ),
            ],
          );
        }),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // USERNAME ACCORDION
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildUsernameAccordion(dynamic profile) {
    return _buildAccordionCard(
      icon: Icons.alternate_email,
      title: 'Kullanıcı Adı Değiştir',
      isExpanded: _isChangingUsername,
      onToggle: () => setState(() {
        _isChangingUsername = !_isChangingUsername;
        _errorMessage = null;
        _successMessage = null;
      }),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (!profile.canChangeUsername)
            Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 12),
              decoration: BoxDecoration(
                color: Colors.orange.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.orange.shade200),
              ),
              child: Row(
                children: [
                  Icon(Icons.timer, color: Colors.orange.shade700, size: 20),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      '${profile.daysUntilUsernameChange} gün sonra değiştirebilirsiniz.',
                      style: _font(
                        fontSize: 13,
                        fontWeight: FontWeight.w500,
                        color: Colors.orange.shade800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          // Input
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Yeni Kullanıcı Adı',
                style: _font(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: _textSec,
                ),
              ),
              const SizedBox(height: 8),
              TextField(
                controller: _usernameController,
                enabled: profile.canChangeUsername,
                style: _font(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: _textMain,
                ),
                decoration: InputDecoration(
                  hintText: '@${profile.username ?? 'kullanici_adi'}',
                  hintStyle: _font(
                    fontSize: 15,
                    fontWeight: FontWeight.w400,
                    color: _textSec.withValues(alpha: 0.5),
                  ),
                  filled: true,
                  fillColor: _bg,
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide:
                        BorderSide(color: _primary.withValues(alpha: 0.50), width: 2),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: profile.canChangeUsername && !_isLoading
                  ? _changeUsername
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(
                      'Değiştir',
                      style: _font(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PASSWORD ACCORDION
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildPasswordAccordion() {
    return _buildAccordionCard(
      icon: Icons.lock_outlined,
      title: 'Şifre Değiştir',
      isExpanded: _isChangingPassword,
      onToggle: () => setState(() {
        _isChangingPassword = !_isChangingPassword;
        _errorMessage = null;
        _successMessage = null;
      }),
      child: Column(
        children: [
          _buildPasswordField('Mevcut Şifre', _currentPasswordController),
          const SizedBox(height: 16),
          _buildPasswordField('Yeni Şifre', _newPasswordController),
          const SizedBox(height: 16),
          _buildPasswordField(
              'Yeni Şifre (tekrar)', _confirmPasswordController),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: !_isLoading ? _changePassword : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: _primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 0,
              ),
              child: _isLoading
                  ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : Text(
                      'Şifreyi Güncelle',
                      style: _font(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPasswordField(String label, TextEditingController controller) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: _font(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: _textSec,
          ),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: true,
          style: _font(
            fontSize: 15,
            fontWeight: FontWeight.w500,
            color: _textMain,
          ),
          decoration: InputDecoration(
            filled: true,
            fillColor: _bg,
            contentPadding:
                const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide: BorderSide.none,
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(12),
              borderSide:
                  BorderSide(color: _primary.withValues(alpha: 0.50), width: 2),
            ),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // SHARED ACCORDION CARD
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildAccordionCard({
    required IconData icon,
    required String title,
    required bool isExpanded,
    required VoidCallback onToggle,
    required Widget child,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: _surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _primary.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Header row
          InkWell(
            onTap: onToggle,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _primary.withValues(alpha: 0.10),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: _primary, size: 20),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Text(
                      title,
                      style: _font(
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                        color: _textMain,
                      ),
                    ),
                  ),
                  AnimatedRotation(
                    turns: isExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 200),
                    child: Icon(
                      Icons.expand_more,
                      color: _textSec,
                    ),
                  ),
                ],
              ),
            ),
          ),
          // Expandable content
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
              child: child,
            ),
            crossFadeState: isExpanded
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 250),
            sizeCurve: Curves.easeInOut,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DELETE BUTTON
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildDeleteButton() {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: _deleteAccount,
        icon: const Icon(Icons.delete_forever, color: Colors.white, size: 22),
        label: Text(
          'Hesabı Sil',
          style: _font(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: Colors.white,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFFEF4444),
          padding: const EdgeInsets.symmetric(vertical: 16),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 0,
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MESSAGE BANNER
  // ═══════════════════════════════════════════════════════════════════════════
  Widget _buildMessage(String text, Color color) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.30)),
      ),
      child: Text(text,
          style: _font(fontWeight: FontWeight.w500, color: color)),
    );
  }
}

// ─── Helper class ─────────────────────────────────────────────────────────────
class _InfoItem {
  final IconData icon;
  final String label;
  final String value;
  const _InfoItem(this.icon, this.label, this.value);
}
