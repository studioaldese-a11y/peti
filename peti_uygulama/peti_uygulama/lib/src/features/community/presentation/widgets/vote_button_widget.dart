import 'package:flutter/material.dart';

class VoteButtonWidget extends StatelessWidget {
  final int upvotes;
  final int downvotes;
  final int? userVote; // 1=upvoted, -1=downvoted, null/0=no vote
  final VoidCallback onUpvote;
  final VoidCallback onDownvote;
  final bool isCompact; // For smaller display in lists

  const VoteButtonWidget({
    super.key,
    required this.upvotes,
    required this.downvotes,
    this.userVote,
    required this.onUpvote,
    required this.onDownvote,
    this.isCompact = false,
  });

  @override
  Widget build(BuildContext context) {
    final netScore = upvotes - downvotes;
    final isUpvoted = userVote == 1;
    final isDownvoted = userVote == -1;

    if (isCompact) {
      // Compact version for list views
      return Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: onUpvote,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.arrow_upward,
                size: 16,
                color: isUpvoted ? Colors.orange : Colors.grey,
              ),
            ),
          ),
          const SizedBox(width: 4),
          Text(
            '$netScore',
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: netScore > 0 ? Colors.orange : (netScore < 0 ? Colors.blue : Colors.grey),
            ),
          ),
          const SizedBox(width: 4),
          InkWell(
            onTap: onDownvote,
            borderRadius: BorderRadius.circular(4),
            child: Padding(
              padding: const EdgeInsets.all(4),
              child: Icon(
                Icons.arrow_downward,
                size: 16,
                color: isDownvoted ? Colors.blue : Colors.grey,
              ),
            ),
          ),
        ],
      );
    }

    // Full version for detail views
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        IconButton(
          onPressed: onUpvote,
          icon: Icon(
            isUpvoted ? Icons.arrow_upward : Icons.arrow_upward_outlined,
            color: isUpvoted ? Colors.orange : Colors.grey,
          ),
          iconSize: 24,
        ),
        Text(
          '$netScore',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: netScore > 0 ? Colors.orange : (netScore < 0 ? Colors.blue : Colors.grey),
          ),
        ),
        IconButton(
          onPressed: onDownvote,
          icon: Icon(
            isDownvoted ? Icons.arrow_downward : Icons.arrow_downward_outlined,
            color: isDownvoted ? Colors.blue : Colors.grey,
          ),
          iconSize: 24,
        ),
      ],
    );
  }
}
