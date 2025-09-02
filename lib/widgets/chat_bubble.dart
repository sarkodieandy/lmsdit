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
            if (message.fileUrl != null)
              GestureDetector(
                onTap: () {
                  _showFilePreview(
                      context, message.fileUrl!, message.messageType);
                },
                child: Hero(
                  tag: 'attachment_${message.id}',
                  child: _buildFileIcon(message.messageType),
                ),
              ),
            Text(
              message.sentAt.toString().substring(11, 16),
              style: Theme.of(context).textTheme.bodySmall,
              semanticsLabel:
                  'Sent at ${message.sentAt.toString().substring(11, 16)}',
            ),
          ],
        ),
      ),
    );
  }

  void _showFilePreview(BuildContext context, String fileUrl, String fileType) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF19232F),
        title: const Text(
          "File Preview",
          style: TextStyle(color: Colors.white),
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _buildFileIcon(fileType),
            const SizedBox(height: 16),
            Text(
              "File Type: ${fileType.toUpperCase()}",
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              "URL: ${fileUrl.substring(0, fileUrl.length > 50 ? 50 : fileUrl.length)}${fileUrl.length > 50 ? '...' : ''}",
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 16),
            _buildFileAction("📱 Open File", "Open in default app"),
            _buildFileAction("📥 Download", "Save to device"),
            _buildFileAction("🔗 Copy Link", "Copy file URL"),
            _buildFileAction("📋 Share", "Share with others"),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(color: Colors.orange)),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _openFile(fileUrl);
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.orange,
              foregroundColor: Colors.white,
            ),
            child: const Text("Open File"),
          ),
        ],
      ),
    );
  }

  Widget _buildFileIcon(String fileType) {
    IconData iconData;
    Color iconColor;

    switch (fileType.toLowerCase()) {
      case 'pdf':
        iconData = Icons.picture_as_pdf;
        iconColor = Colors.red;
        break;
      case 'image':
        iconData = Icons.image;
        iconColor = Colors.green;
        break;
      case 'document':
        iconData = Icons.description;
        iconColor = Colors.blue;
        break;
      case 'file':
        iconData = Icons.insert_drive_file;
        iconColor = Colors.orange;
        break;
      default:
        iconData = Icons.attach_file;
        iconColor = Colors.grey;
    }

    return Icon(
      iconData,
      size: 48,
      color: iconColor,
    );
  }

  Widget _buildFileAction(String title, String description) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF25303F),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  description,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
        ],
      ),
    );
  }

  void _openFile(String fileUrl) {
    // In a real app, this would use url_launcher or open_filex
    // For now, just print the URL
    print("Opening file: $fileUrl");
  }
}
