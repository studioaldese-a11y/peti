import 'package:cloud_firestore/cloud_firestore.dart';

class ForumChannel {
  final String id;
  final String name;
  final String description;
  final int iconCodePoint;

  ForumChannel({
    required this.id,
    required this.name,
    required this.description,
    required this.iconCodePoint,
  });

  factory ForumChannel.fromMap(Map<String, dynamic> map, String id) {
    return ForumChannel(
      id: id,
      name: map['name'] ?? '',
      description: map['description'] ?? '',
      iconCodePoint: map['iconCodePoint'] ?? 0xe0b7, // Default icon
    );
  }
}

class ForumPost {
  final String id;
  final String channelId;
  final String userId;
  final String authorName;
  final String? petId;
  final String? petName;
  final String? petImageUrl;
  final String title;
  final String content;
  final DateTime createdAt;
  final int upvotes;
  final int downvotes;
  final Map<String, int> userVotes; // userId -> voteType (1=upvote, -1=downvote, 0=none)
  final int commentCount;
  final String? imageUrl; // URL of the post image (after approval)
  final String? imageStatus; // null, 'pending', 'approved', 'rejected'
  final String? weekTag; // Special week name (for weekly_archive posts)

  ForumPost({
    required this.id,
    required this.channelId,
    required this.userId,
    required this.authorName,
    this.petId,
    this.petName,
    this.petImageUrl,
    required this.title,
    required this.content,
    required this.createdAt,
    this.upvotes = 0,
    this.downvotes = 0,
    this.userVotes = const {},
    this.commentCount = 0,
    this.imageUrl,
    this.imageStatus,
    this.weekTag,
  });

  bool get isDeletedAccount => 
      userId == 'deleted_user' || authorName == 'Silinmiş Hesap' || authorName == 'This account has been deleted' || authorName == '<Bu hesap silinmiş>';

  String get displayAuthorName => isDeletedAccount ? '<Bu hesap silinmiş>' : authorName;

  String get displayName {
    if (isDeletedAccount) return displayAuthorName;
    return petName != null ? '$authorName ($petName)' : authorName;
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'channelId': channelId,
      'userId': userId,
      'authorName': authorName,
      'petId': petId,
      'petName': petName,
      'petImageUrl': petImageUrl,
      'title': title,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'upvotes': upvotes,
      'downvotes': downvotes,
      'userVotes': userVotes,
      'commentCount': commentCount,
    };
    if (imageUrl != null) map['imageUrl'] = imageUrl;
    if (imageStatus != null) map['imageStatus'] = imageStatus;
    if (weekTag != null) map['weekTag'] = weekTag;
    return map;
  }

  factory ForumPost.fromMap(Map<String, dynamic> map, String id) {
    return ForumPost(
      id: id,
      channelId: map['channelId'] ?? '',
      userId: map['userId'] ?? '',
      authorName: map['authorName'] ?? 'Unknown',
      petId: map['petId'],
      petName: map['petName'],
      petImageUrl: map['petImageUrl'],
      title: map['title'] ?? '',
      content: map['content'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      upvotes: map['upvotes'] ?? 0,
      downvotes: map['downvotes'] ?? 0,
      userVotes: Map<String, int>.from(map['userVotes'] ?? {}),
      commentCount: map['commentCount'] ?? 0,
      imageUrl: map['imageUrl'],
      imageStatus: map['imageStatus'],
      weekTag: map['weekTag'],
    );
  }
}

class ForumComment {
  final String id;
  final String postId;
  final String userId;
  final String authorName;
  final String? petId;
  final String? petName;
  final String? petImageUrl;
  final String content;
  final DateTime createdAt;
  final int upvotes;
  final int downvotes;
  final Map<String, int> userVotes; // userId -> voteType (1=upvote, -1=downvote, 0=none)
  final String? parentCommentId; // For nested replies
  final String? replyToAuthorName; // Display name of parent comment author
  final String? imageUrl; // URL of the comment image (after approval)
  final String? imageStatus; // null, 'pending', 'approved', 'rejected'

  ForumComment({
    required this.id,
    required this.postId,
    required this.userId,
    required this.authorName,
    this.petId,
    this.petName,
    this.petImageUrl,
    required this.content,
    required this.createdAt,
    this.upvotes = 0,
    this.downvotes = 0,
    this.userVotes = const {},
    this.parentCommentId,
    this.replyToAuthorName,
    this.imageUrl,
    this.imageStatus,
  });

  bool get isDeletedAccount => 
      userId == 'deleted_user' || authorName == 'Silinmiş Hesap' || authorName == 'This account has been deleted' || authorName == '<Bu hesap silinmiş>';

  String get displayAuthorName => isDeletedAccount ? '<Bu hesap silinmiş>' : authorName;

  String get displayName {
    if (isDeletedAccount) return displayAuthorName;
    return petName != null ? '$authorName ($petName)' : authorName;
  }

  bool get isDeletedReplyAuthor => 
      replyToAuthorName == 'Silinmiş Hesap' || replyToAuthorName == 'This account has been deleted' || replyToAuthorName == '<Bu hesap silinmiş>';

  String? get displayReplyToAuthorName {
    if (replyToAuthorName == null) return null;
    return isDeletedReplyAuthor ? '<Bu hesap silinmiş>' : replyToAuthorName;
  }

  Map<String, dynamic> toMap() {
    final map = <String, dynamic>{
      'postId': postId,
      'userId': userId,
      'authorName': authorName,
      'petId': petId,
      'petName': petName,
      'petImageUrl': petImageUrl,
      'content': content,
      'createdAt': Timestamp.fromDate(createdAt),
      'upvotes': upvotes,
      'downvotes': downvotes,
      'userVotes': userVotes,
      'parentCommentId': parentCommentId,
      'replyToAuthorName': replyToAuthorName,
    };
    if (imageUrl != null) map['imageUrl'] = imageUrl;
    if (imageStatus != null) map['imageStatus'] = imageStatus;
    return map;
  }

  factory ForumComment.fromMap(Map<String, dynamic> map, String id) {
    return ForumComment(
      id: id,
      postId: map['postId'] ?? '',
      userId: map['userId'] ?? '',
      authorName: map['authorName'] ?? 'Unknown',
      petId: map['petId'],
      petName: map['petName'],
      petImageUrl: map['petImageUrl'],
      content: map['content'] ?? '',
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      upvotes: map['upvotes'] ?? 0,
      downvotes: map['downvotes'] ?? 0,
      userVotes: Map<String, int>.from(map['userVotes'] ?? {}),
      parentCommentId: map['parentCommentId'],
      replyToAuthorName: map['replyToAuthorName'],
      imageUrl: map['imageUrl'],
      imageStatus: map['imageStatus'],
    );
  }
}
