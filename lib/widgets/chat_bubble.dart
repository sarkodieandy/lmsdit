// lib/widgets/chat_bubble.dart
import 'package:flutter/material.dart';
import '../models/message_model.dart';
import '../services/supabase_service.dart';

class ChatBubble extends StatelessWidget {
  final Message message;

  const ChatBubble({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    final isCurrentUser = message.senderId == SupabaseService.currentUser?.id;
    return Align(
      alignment: isCurrentUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 4, horizontal: 8),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color:
              isCurrentUser ? Theme.of(context).primaryColor : Colors.grey[300],
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          crossAxisAlignment:
              isCurrentUser ? CrossAxisAlignment.end : CrossAxisAlignment.start,
          children: [
            Text(
              message.content,
              style: TextStyle(
                color: isCurrentUser ? Colors.white : Colors.black,
              ),
              semanticsLabel: 'Message: ${message.content}',
            ),
            if (message.attachmentUrl != null)
              GestureDetector(
                onTap: () {
                  // Implement file preview (e.g., using syncfusion_flutter_pdfviewer)
                  // Navigator.push(context, MaterialPageRoute(builder: (_) => PdfViewerScreen(url: message.attachmentUrl!)));
                },
                child: Hero(
                  tag: 'attachment_${message.id}',
                  child: const Icon(Icons.picture_as_pdf, size: 24),
                ),
              ),
            Text(
              message.timestamp.toString().substring(11, 16),
              style: Theme.of(context).textTheme.bodySmall,
              semanticsLabel:
                  'Sent at ${message.timestamp.toString().substring(11, 16)}',
            ),
          ],
        ),
      ),
    );
  }
}
