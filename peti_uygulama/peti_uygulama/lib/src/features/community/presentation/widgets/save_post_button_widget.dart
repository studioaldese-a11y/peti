import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../auth/data/auth_repository.dart';
import '../../data/firebase_community_repository.dart';
import '../../domain/forum_models.dart';

class SavePostButton extends ConsumerStatefulWidget {
  final ForumPost post;
  final double iconSize;

  const SavePostButton({super.key, required this.post, this.iconSize = 22});

  @override
  ConsumerState<SavePostButton> createState() => _SavePostButtonState();
}

class _SavePostButtonState extends ConsumerState<SavePostButton> {
  bool _isSaved = false;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _checkSavedStatus();
  }

  Future<void> _checkSavedStatus() async {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) {
      setState(() => _isLoading = false);
      return;
    }
    final saved = await ref
        .read(communityRepositoryProvider)
        .isPostSaved(user.uid, widget.post.id);
    if (mounted) {
      setState(() {
        _isSaved = saved;
        _isLoading = false;
      });
    }
  }

  Future<void> _toggleSave() async {
    final user = ref.read(authStateChangesProvider).value;
    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Kaydetmek için giriş yapın')),
      );
      return;
    }

    final repo = ref.read(communityRepositoryProvider);

    setState(() => _isSaved = !_isSaved);

    try {
      if (_isSaved) {
        await repo.savePost(user.uid, widget.post);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gönderi kaydedildi')),
          );
        }
      } else {
        await repo.unsavePost(user.uid, widget.post.id);
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('Gönderi kaydedilenlerden çıkarıldı')),
          );
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() => _isSaved = !_isSaved);
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('İşlem başarısız: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox(
        width: 20,
        height: 20,
        child: CircularProgressIndicator(strokeWidth: 1.5),
      );
    }

    return GestureDetector(
      onTap: _toggleSave,
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 200),
        child: Icon(
          _isSaved ? Icons.bookmark : Icons.bookmark_border,
          key: ValueKey(_isSaved),
          size: widget.iconSize,
          color: _isSaved ? const Color(0xFF7C3AED) : const Color(0xFF475569),
        ),
      ),
    );
  }
}
