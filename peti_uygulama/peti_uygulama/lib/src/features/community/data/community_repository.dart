import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/forum_models.dart';

class CommunityRepository {
  Future<List<ForumChannel>> getChannels() async {
    await Future.delayed(const Duration(milliseconds: 500));
    return [
      ForumChannel(
        id: '1',
        name: 'General',
        description: 'General discussion about pets',
        iconCodePoint: Icons.chat.codePoint,
      ),
      ForumChannel(
        id: '2',
        name: 'Health',
        description: 'Ask about health issues & vet advice',
        iconCodePoint: Icons.medical_services.codePoint,
      ),
      ForumChannel(
        id: '3',
        name: 'Training',
        description: 'Tips and tricks for training',
        iconCodePoint: Icons.sports_baseball.codePoint,
      ),
      ForumChannel(
        id: '4',
        name: 'Adoption',
        description: 'Find a home for a pet',
        iconCodePoint: Icons.home.codePoint,
      ),
    ];
  }

  Future<List<ForumPost>> getPosts(String channelId) async {
    await Future.delayed(const Duration(milliseconds: 800));
    // Provide some varied mock posts based on channel
    if (channelId == '1') {
      return [
        ForumPost(
          id: '101',
          channelId: '1',
          userId: 'u1',
          authorName: 'DogLover99',
          title: 'Best parks in Istanbul?',
          content: 'Where do you guys take your dogs for a walk on weekends? Looking for a quiet place.',
          createdAt: DateTime.now().subtract(const Duration(hours: 2)),
          upvotes: 12,
          commentCount: 4,
        ),
        ForumPost(
          id: '102',
          channelId: '1',
          userId: 'u2',
          authorName: 'CatMom',
          title: 'My cat sleeps too much',
          content: 'Is it normal for a cat to sleep 20 hours a day? She seems healthy otherwise.',
          createdAt: DateTime.now().subtract(const Duration(days: 1)),
          upvotes: 8,
          commentCount: 2,
        ),
      ];
    } else if (channelId == '2') {
       return [
        ForumPost(
          id: '201',
          channelId: '2',
          userId: 'u3',
          authorName: 'ConcernedOwner',
          title: 'Flea treatment advice',
          content: 'Which brand is best for flea drops? My dog keeps scratching.',
          createdAt: DateTime.now().subtract(const Duration(minutes: 45)),
          upvotes: 5,
          commentCount: 1,
        ),
      ];
    }
    return [];
  }

  Future<void> createPost(ForumPost post) async {
    await Future.delayed(const Duration(seconds: 1));
    // Mock success
  }
}

final communityRepositoryProvider = Provider<CommunityRepository>((ref) {
  return CommunityRepository();
});

final channelsProvider = FutureProvider<List<ForumChannel>>((ref) {
  return ref.watch(communityRepositoryProvider).getChannels();
});

final postsProvider = FutureProvider.family<List<ForumPost>, String>((ref, channelId) {
  return ref.watch(communityRepositoryProvider).getPosts(channelId);
});
