import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../auth/data/auth_repository.dart';
import '../domain/forum_models.dart';

class FirebaseCommunityRepository {
  final FirebaseFirestore _firestore;

  FirebaseCommunityRepository(this._firestore);

  // Channels
  Stream<List<ForumChannel>> watchChannels() {
    return _firestore
        .collection('forum_channels')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ForumChannel.fromMap(doc.data(), doc.id))
            .toList());
  }

  // Posts
  Stream<List<ForumPost>> watchPosts(String channelId) {
    return _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ForumPost.fromMap(doc.data(), doc.id))
            .toList());
  }

  /// Paginated feed query using collectionGroup — fetches posts across all channels
  /// [channelId] filters by tag/channel if provided
  /// [lastDocument] is used for cursor-based pagination
  /// Returns up to [limit] posts (default 20)
  Future<List<ForumPost>> getFeedPosts({
    String? channelId,
    DocumentSnapshot? lastDocument,
    int limit = 20,
  }) async {
    Query query = _firestore
        .collectionGroup('posts')
        .orderBy('createdAt', descending: true);

    if (channelId != null) {
      query = query.where('channelId', isEqualTo: channelId);
    }

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    query = query.limit(limit);

    final snapshot = await query.get();
    return snapshot.docs
        .map((doc) => ForumPost.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .where((post) => post.imageStatus != 'rejected') // Reddedilenleri filtrele
        .toList();
  }

  /// Returns the raw QuerySnapshot for pagination cursor tracking
  Future<QuerySnapshot> getFeedPostsRaw({
    String? channelId,
    DocumentSnapshot? lastDocument,
    int limit = 20,
  }) async {
    Query query = _firestore
        .collectionGroup('posts')
        .orderBy('createdAt', descending: true);

    if (channelId != null) {
      query = query.where('channelId', isEqualTo: channelId);
    }

    if (lastDocument != null) {
      query = query.startAfterDocument(lastDocument);
    }

    query = query.limit(limit);
    return await query.get();
  }


  Stream<ForumPost> watchPost(String channelId, String postId) {
     return _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .snapshots()
        .map((doc) {
          if (!doc.exists) throw Exception('Post not found');
          return ForumPost.fromMap(doc.data()!, doc.id);
        });
  }


  Future<String> createPost(String channelId, ForumPost post) async {
    final docRef = await _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .add(post.toMap());
    return docRef.id;
  }

  /// Uploads image to Firebase Storage pending folder and updates post with imageStatus
  Future<void> uploadPostImage(String channelId, String postId, File imageFile) async {
    final storage = FirebaseStorage.instance;
    final storagePath = 'community/pending/$channelId/$postId/image.jpg';
    final ref = storage.ref().child(storagePath);

    // Upload with metadata
    await ref.putFile(
      imageFile,
      SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'channelId': channelId,
          'postId': postId,
        },
      ),
    );

    // Update post with pending status
    await _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .update({'imageStatus': 'pending'});
  }

  /// Checks if the user is currently banned from posting
  /// Returns the ban end DateTime if banned, null if not banned
  Future<DateTime?> getUserBanStatus(String userId) async {
    try {
      final doc = await _firestore.collection('user_moderation').doc(userId).get();
      if (!doc.exists) return null;

      final data = doc.data()!;
      final bannedUntil = data['bannedUntil'];
      if (bannedUntil == null) return null;

      final banEnd = (bannedUntil as Timestamp).toDate();
      if (banEnd.isAfter(DateTime.now())) {
        return banEnd;
      }
      return null; // Ban süresi dolmuş
    } catch (e) {
      return null; // Hata durumunda engelleme
    }
  }

  /// Gets the current violation count for a user
  Future<int> getUserViolationCount(String userId) async {
    try {
      final doc = await _firestore.collection('user_moderation').doc(userId).get();
      if (!doc.exists) return 0;
      return doc.data()?['violationCount'] ?? 0;
    } catch (e) {
      return 0;
    }
  }

  // Comments
  Stream<List<ForumComment>> watchComments(String channelId, String postId) {
    return _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) => ForumComment.fromMap(doc.data(), doc.id))
            .toList());
  }

  Future<String> addComment(String channelId, String postId, ForumComment comment) async {
    final batch = _firestore.batch();
    
    // Add comment
    final commentRef = _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc();
    batch.set(commentRef, comment.toMap());

    // Increment comment count on post
    final postRef = _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId);
    batch.update(postRef, {'commentCount': FieldValue.increment(1)});

    await batch.commit();

    // Yorum bildirimi gönder (gönderi sahibine, kendi yorumu değilse)
    try {
      final postDoc = await postRef.get();
      final postOwnerId = postDoc.data()?['userId'] as String?;
      if (postOwnerId != null && postOwnerId != comment.userId) {
        await _sendNotification(
          targetUserId: postOwnerId,
          type: 'post_comment',
          title: 'Yeni Yorum',
          message: '${comment.authorName}, gönderinize yorum yaptı.',
          postId: postId,
          channelId: channelId,
          fromUserId: comment.userId,
        );
      }
    } catch (_) {}

    return commentRef.id;
  }

  /// Uploads comment image to Firebase Storage pending folder and updates comment with imageStatus
  Future<void> uploadCommentImage(String channelId, String postId, String commentId, File imageFile) async {
    final storage = FirebaseStorage.instance;
    final storagePath = 'community/pending/$channelId/$postId/comments/$commentId/image.jpg';
    final ref = storage.ref().child(storagePath);

    // Upload with metadata
    await ref.putFile(
      imageFile,
      SettableMetadata(
        contentType: 'image/jpeg',
        customMetadata: {
          'channelId': channelId,
          'postId': postId,
          'commentId': commentId,
          'type': 'comment_image',
        },
      ),
    );

    // Update comment with pending status
    await _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId)
        .update({'imageStatus': 'pending'});
  }

  // ============ Bildirim Gönderme Yardımcısı ============

  /// Kullanıcıya bildirim gönderir
  Future<void> _sendNotification({
    required String targetUserId,
    required String type,
    required String title,
    required String message,
    String? postId,
    String? channelId,
    String? fromUserId,
  }) async {
    await _firestore
        .collection('user_notifications')
        .doc(targetUserId)
        .collection('items')
        .add({
      'type': type,
      'title': title,
      'message': message,
      'postId': postId,
      'channelId': channelId,
      'fromUserId': fromUserId,
      'read': false,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // ============ Gönderi Silme ============

  /// Gönderiyi siler (sadece gönderi sahibi silebilir)
  Future<void> deletePost(String channelId, String postId, String userId) async {
    final postRef = _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId);

    final snapshot = await postRef.get();
    if (!snapshot.exists) throw Exception('Gönderi bulunamadı');

    final data = snapshot.data()!;
    if (data['userId'] != userId) throw Exception('Bu gönderiyi silme yetkiniz yok');

    // Sadece gönderiyi sil (yorumlar alt koleksiyonda kalır ama gönderi olmadığı için görünmez)
    await postRef.delete();
  }

  /// Tek bir gönderiyi getirir. Gönderi bulunamazsa null döner.
  Future<ForumPost?> getPost(String channelId, String postId) async {
    final doc = await _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .get();

    if (!doc.exists) return null;
    return ForumPost.fromMap(doc.data()!, doc.id);
  }

  // Voting on Posts
  Future<void> voteOnPost(String channelId, String postId, String userId, int voteType) async {
    // voteType: 1 = upvote, -1 = downvote, 0 = remove vote
    final postRef = _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(postRef);
      if (!snapshot.exists) throw Exception('Post not found');

      final data = snapshot.data()!;
      final userVotes = Map<String, int>.from(data['userVotes'] ?? {});
      final currentVote = userVotes[userId] ?? 0;

      int upvotes = data['upvotes'] ?? 0;
      int downvotes = data['downvotes'] ?? 0;

      // Remove previous vote
      if (currentVote == 1) upvotes--;
      if (currentVote == -1) downvotes--;

      // Apply new vote
      if (voteType == 1) upvotes++;
      if (voteType == -1) downvotes++;

      // Update userVotes map
      if (voteType == 0) {
        userVotes.remove(userId);
      } else {
        userVotes[userId] = voteType;
      }

      transaction.update(postRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
        'userVotes': userVotes,
      });
    });

    // Beğeni bildirimi gönder (sadece upvote ve kendi gönderisi değilse)
    if (voteType == 1) {
      try {
        final postDoc = await postRef.get();
        final postOwnerId = postDoc.data()?['userId'] as String?;
        if (postOwnerId != null && postOwnerId != userId) {
          await _sendNotification(
            targetUserId: postOwnerId,
            type: 'post_like',
            title: 'Gönderi Beğenisi',
            message: 'Gönderiniz beğeni aldı',
            postId: postId,
            channelId: channelId,
            fromUserId: userId,
          );
        }
      } catch (_) {}
    }
  }

  // Voting on Comments
  Future<void> voteOnComment(String channelId, String postId, String commentId, String userId, int voteType) async {
    // voteType: 1 = upvote, -1 = downvote, 0 = remove vote
    final commentRef = _firestore
        .collection('forum_channels')
        .doc(channelId)
        .collection('posts')
        .doc(postId)
        .collection('comments')
        .doc(commentId);

    await _firestore.runTransaction((transaction) async {
      final snapshot = await transaction.get(commentRef);
      if (!snapshot.exists) throw Exception('Comment not found');

      final data = snapshot.data()!;
      final userVotes = Map<String, int>.from(data['userVotes'] ?? {});
      final currentVote = userVotes[userId] ?? 0;

      int upvotes = data['upvotes'] ?? 0;
      int downvotes = data['downvotes'] ?? 0;

      // Remove previous vote
      if (currentVote == 1) upvotes--;
      if (currentVote == -1) downvotes--;

      // Apply new vote
      if (voteType == 1) upvotes++;
      if (voteType == -1) downvotes++;

      // Update userVotes map
      if (voteType == 0) {
        userVotes.remove(userId);
      } else {
        userVotes[userId] = voteType;
      }

      transaction.update(commentRef, {
        'upvotes': upvotes,
        'downvotes': downvotes,
        'userVotes': userVotes,
      });
    });

    // Yorum beğeni bildirimi gönder (yorum sahibine, kendi beğenisi değilse)
    if (voteType == 1) {
      try {
        final commentDoc = await commentRef.get();
        final commentOwnerId = commentDoc.data()?['userId'] as String?;
        if (commentOwnerId != null && commentOwnerId != userId) {
          // Beğenen kullanıcının adını al
          final voterDoc = await _firestore.collection('users').doc(userId).get();
          final voterName = voterDoc.data()?['username'] ?? 'Birisi';
          await _sendNotification(
            targetUserId: commentOwnerId,
            type: 'comment_like',
            title: 'Yorum Beğenisi',
            message: '$voterName, yorumunuzu beğendi.',
            postId: postId,
            channelId: channelId,
            fromUserId: userId,
          );
        }
      } catch (_) {}
    }
  }

  // Add a nested reply to a comment
  Future<void> addReply(String channelId, String postId, ForumComment reply) async {
    // Same as addComment, but the reply object already has parentCommentId set
    await addComment(channelId, postId, reply);
  }


  // Admin/Dev: Seed default channels
  Future<void> seedChannels() async {
    final snapshot = await _firestore.collection('forum_channels').limit(1).get();
    if (snapshot.docs.isNotEmpty) return; // Already seeded

    final batch = _firestore.batch();
    
    final channels = [
      ForumChannel(id: 'general', name: 'Genel Sohbet', description: 'Evcil hayvanlarla ilgili her şeyi konuşun!', iconCodePoint: 0xe88a), // Icons.home
      ForumChannel(id: 'training', name: 'Eğitim & Davranış', description: 'İpuçları, püf noktaları ve itaat eğitimi.', iconCodePoint: 0xe91d), // Icons.pets
      ForumChannel(id: 'health', name: 'Sağlık & Bakım', description: 'Veteriner tavsiyeleri ve sağlık soruları.', iconCodePoint: 0xe0d1), // Icons.local_hospital
      ForumChannel(id: 'showcase', name: 'Vitrin', description: 'Sevimli evcil hayvan fotoğraflarınızı paylaşın!', iconCodePoint: 0xe412), // Icons.photo_camera
    ];

    for (var channel in channels) {
      final docRef = _firestore.collection('forum_channels').doc(channel.id);
      batch.set(docRef, {
        'name': channel.name,
        'description': channel.description,
        'iconCodePoint': channel.iconCodePoint,
      });
    }

    await batch.commit();
  }

  /// Syncs the hardcoded channels with Firestore.
  /// Creates/updates current channels, deletes old ones not in the config.
  Future<void> syncChannels(List<ForumChannel> channels) async {
    final batch = _firestore.batch();
    final currentIds = channels.map((c) => c.id).toSet();
    
    // Create/update current channels
    for (var channel in channels) {
      final docRef = _firestore.collection('forum_channels').doc(channel.id);
      batch.set(docRef, {
        'name': channel.name,
        'description': channel.description,
        'iconCodePoint': channel.iconCodePoint,
      }, SetOptions(merge: true));
    }

    // Delete old channels not in current config
    try {
      final existingChannels = await _firestore.collection('forum_channels').get();
      for (var doc in existingChannels.docs) {
        if (!currentIds.contains(doc.id)) {
          batch.delete(doc.reference);
        }
      }
    } catch (_) {
      // Ignore errors when listing old channels
    }

    await batch.commit();
  }

  // ============ Bildirimler ============

  /// Kullanıcının son 1 aylık bildirimlerini dinler
  Stream<QuerySnapshot> watchNotifications(String userId) {
    final oneMonthAgo = DateTime.now().subtract(const Duration(days: 30));
    return _firestore
        .collection('user_notifications')
        .doc(userId)
        .collection('items')
        .where('createdAt', isGreaterThan: Timestamp.fromDate(oneMonthAgo))
        .orderBy('createdAt', descending: true)
        .limit(50)
        .snapshots();
  }

  /// Okunmamış bildirim sayısını dinler
  Stream<int> watchUnreadNotificationCount(String userId) {
    return _firestore
        .collection('user_notifications')
        .doc(userId)
        .collection('items')
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snapshot) => snapshot.docs.length);
  }

  /// Bildirimi okundu olarak işaretle
  Future<void> markNotificationRead(String userId, String notifId) async {
    await _firestore
        .collection('user_notifications')
        .doc(userId)
        .collection('items')
        .doc(notifId)
        .update({'read': true});
  }

  /// Bildirimi sil
  Future<void> deleteNotification(String userId, String notifId) async {
    await _firestore
        .collection('user_notifications')
        .doc(userId)
        .collection('items')
        .doc(notifId)
        .delete();
  }

  // ============ Kullanıcı Gönderileri ============

  /// Belirli bir kullanıcının gönderilerini getirir
  Future<List<ForumPost>> getUserPosts(String userId, {int limit = 30}) async {
    final snapshot = await _firestore
        .collectionGroup('posts')
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .limit(limit)
        .get();

    return snapshot.docs
        .map((doc) => ForumPost.fromMap(doc.data(), doc.id))
        .where((post) => post.imageStatus != 'rejected')
        .toList();
  }

  // ============ Takip Sistemi ============

  /// Kullanıcıyı takip et (transaction ile counter güncelleme)
  Future<void> followUser(String currentUid, String targetUid) async {
    if (currentUid == targetUid) return;

    // Zaten takip ediyor mu kontrol et
    final existing = await _firestore
        .collection('follows')
        .where('followerId', isEqualTo: currentUid)
        .where('followingId', isEqualTo: targetUid)
        .limit(1)
        .get();

    if (existing.docs.isNotEmpty) return; // Zaten takip ediyor

    final batch = _firestore.batch();

    // Follow dokümanı oluştur
    final followRef = _firestore.collection('follows').doc();
    batch.set(followRef, {
      'followerId': currentUid,
      'followingId': targetUid,
      'createdAt': FieldValue.serverTimestamp(),
    });

    // Takip eden kişinin followingCount'unu artır
    final currentUserRef = _firestore.collection('users').doc(currentUid);
    batch.update(currentUserRef, {
      'followingCount': FieldValue.increment(1),
    });

    // Takip edilen kişinin followerCount'unu artır
    final targetUserRef = _firestore.collection('users').doc(targetUid);
    batch.update(targetUserRef, {
      'followerCount': FieldValue.increment(1),
    });

    await batch.commit();

    // Takip bildirimi gönder
    try {
      final followerDoc = await _firestore.collection('users').doc(currentUid).get();
      final followerName = followerDoc.data()?['username'] ?? 'Birisi';
      await _sendNotification(
        targetUserId: targetUid,
        type: 'new_follower',
        title: 'Yeni Takipçi',
        message: '$followerName sizi takip etmeye başladı.',
        fromUserId: currentUid,
      );
    } catch (_) {}
  }

  /// Takibi bırak
  Future<void> unfollowUser(String currentUid, String targetUid) async {
    final snapshot = await _firestore
        .collection('follows')
        .where('followerId', isEqualTo: currentUid)
        .where('followingId', isEqualTo: targetUid)
        .limit(1)
        .get();

    if (snapshot.docs.isEmpty) return;

    final batch = _firestore.batch();

    // Follow dokümanını sil
    batch.delete(snapshot.docs.first.reference);

    // Counter'ları azalt
    final currentUserRef = _firestore.collection('users').doc(currentUid);
    batch.update(currentUserRef, {
      'followingCount': FieldValue.increment(-1),
    });

    final targetUserRef = _firestore.collection('users').doc(targetUid);
    batch.update(targetUserRef, {
      'followerCount': FieldValue.increment(-1),
    });

    await batch.commit();
  }

  /// Takip durumunu kontrol et
  Future<bool> isFollowing(String currentUid, String targetUid) async {
    final snapshot = await _firestore
        .collection('follows')
        .where('followerId', isEqualTo: currentUid)
        .where('followingId', isEqualTo: targetUid)
        .limit(1)
        .get();

    return snapshot.docs.isNotEmpty;
  }

  /// Kullanıcının takipçilerini getir (UserProfile listesi)
  Future<List<Map<String, dynamic>>> getFollowers(String userId) async {
    final snapshot = await _firestore
        .collection('follows')
        .where('followingId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    final List<Map<String, dynamic>> followers = [];
    for (final doc in snapshot.docs) {
      final followerId = doc.data()['followerId'] as String;
      final userDoc = await _firestore.collection('users').doc(followerId).get();
      if (userDoc.exists) {
        followers.add({
          'uid': followerId,
          'username': userDoc.data()?['username'] ?? 'Kullanıcı',
          'photoUrl': userDoc.data()?['photoUrl'],
        });
      }
    }
    return followers;
  }

  /// Kullanıcının takip ettiklerini getir
  Future<List<Map<String, dynamic>>> getFollowing(String userId) async {
    final snapshot = await _firestore
        .collection('follows')
        .where('followerId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .get();

    final List<Map<String, dynamic>> following = [];
    for (final doc in snapshot.docs) {
      final followingId = doc.data()['followingId'] as String;
      final userDoc = await _firestore.collection('users').doc(followingId).get();
      if (userDoc.exists) {
        following.add({
          'uid': followingId,
          'username': userDoc.data()?['username'] ?? 'Kullanıcı',
          'photoUrl': userDoc.data()?['photoUrl'],
        });
      }
    }
    return following;
  }

  // ============ Gönderi Kaydetme ============

  /// Gönderiyi kaydet
  Future<void> savePost(String userId, ForumPost post) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .doc(post.id)
        .set({
      'postId': post.id,
      'channelId': post.channelId,
      'title': post.title,
      'content': post.content,
      'authorName': post.displayName,
      'authorId': post.userId,
      'imageUrl': post.imageUrl,
      'imageStatus': post.imageStatus,
      'createdAt': post.createdAt,
      'savedAt': FieldValue.serverTimestamp(),
    });
  }

  /// Kayıttan kaldır
  Future<void> unsavePost(String userId, String postId) async {
    await _firestore
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .doc(postId)
        .delete();
  }

  /// Gönderi kaydedilmiş mi kontrol et
  Future<bool> isPostSaved(String userId, String postId) async {
    final doc = await _firestore
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .doc(postId)
        .get();
    return doc.exists;
  }

  /// Kaydedilen gönderileri getir
  Future<List<Map<String, dynamic>>> getSavedPosts(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('saved_posts')
        .orderBy('savedAt', descending: true)
        .get();

    return snapshot.docs.map((doc) => doc.data()).toList();
  }

  // ============ Kullanıcı Engelleme ============

  /// Kullanıcıyı engelle
  Future<void> blockUser(String currentUid, String targetUid) async {
    if (currentUid == targetUid) return;

    await _firestore
        .collection('users')
        .doc(currentUid)
        .collection('blocked_users')
        .doc(targetUid)
        .set({
      'blockedAt': FieldValue.serverTimestamp(),
    });

    // Engellenen kişiyi takipten çıkar (her iki yön)
    try {
      await unfollowUser(currentUid, targetUid);
    } catch (_) {}
    try {
      await unfollowUser(targetUid, currentUid);
    } catch (_) {}
  }

  /// Engeli kaldır
  Future<void> unblockUser(String currentUid, String targetUid) async {
    await _firestore
        .collection('users')
        .doc(currentUid)
        .collection('blocked_users')
        .doc(targetUid)
        .delete();
  }

  /// Engel durumunu kontrol et
  Future<bool> isBlocked(String currentUid, String targetUid) async {
    final doc = await _firestore
        .collection('users')
        .doc(currentUid)
        .collection('blocked_users')
        .doc(targetUid)
        .get();
    return doc.exists;
  }

  /// Engellenen kullanıcı ID'lerini getir
  Future<List<String>> getBlockedUserIds(String userId) async {
    final snapshot = await _firestore
        .collection('users')
        .doc(userId)
        .collection('blocked_users')
        .get();
    return snapshot.docs.map((doc) => doc.id).toList();
  }
}


final communityRepositoryProvider = Provider<FirebaseCommunityRepository>((ref) {
  return FirebaseCommunityRepository(FirebaseFirestore.instance);
});

final channelsProvider = StreamProvider<List<ForumChannel>>((ref) {
  return ref.watch(communityRepositoryProvider).watchChannels();
});

final postsProvider = StreamProvider.family<List<ForumPost>, String>((ref, channelId) {
  return ref.watch(communityRepositoryProvider).watchPosts(channelId);
});

final postProvider = StreamProvider.family<ForumPost, ({String channelId, String postId})>((ref, args) {
  return ref.watch(communityRepositoryProvider).watchPost(args.channelId, args.postId);
});

final commentsProvider = StreamProvider.family<List<ForumComment>, ({String channelId, String postId})>((ref, args) {
  return ref.watch(communityRepositoryProvider).watchComments(args.channelId, args.postId);
});
