import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../../models/chat_session.dart';

class SessionTile extends StatelessWidget {
  final ChatSession session;
  final VoidCallback onTap;
  final VoidCallback onDelete;
  const SessionTile({
    super.key,
    required this.session,
    required this.onTap,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    final timeAgo = _formatTime(session.updatedAt);

    return ListTile(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      leading: CircleAvatar(
        backgroundColor: cs.primary.withValues(alpha: 0.12),
        child: Icon(Icons.auto_awesome, color: cs.primary, size: 20),
      ),
      title: Text(
        session.title,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: tt.bodyLarge,
      ),
      subtitle: Text(timeAgo, style: tt.bodySmall),
      trailing: IconButton(
        icon: Icon(Icons.delete_outline, size: 20, color: cs.onSurfaceVariant),
        onPressed: onDelete,
      ),
      onTap: onTap,
    );
  }

  String _formatTime(DateTime dt) {
    final now = DateTime.now();
    final diff = now.difference(dt);
    if (diff.inMinutes < 1) return 'Just now';
    if (diff.inHours < 1) return '${diff.inMinutes}m ago';
    if (diff.inDays < 1) return '${diff.inHours}h ago';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat.MMMd().format(dt);
  }
}
