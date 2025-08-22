import 'package:flutter/material.dart';
import '../models/message.dart';

class ChatProvider with ChangeNotifier {
  List<Message> _messages = [];

  List<Message> get messages => _messages;

  void fetchMessages() {
    // TODO: Implement fetching messages from a data source (e.g., API, local storage)
    // For now, using dummy data:
    _messages = [
      Message(
        id: 'msg1',
        sender: 'student1',
        recipient: 'lecturer1',
        content: 'Hi Professor, I have a question about the assignment.',
        timestamp: DateTime.now().subtract(Duration(minutes: 5)), senderId: '', recipientId: '',
      ),
      Message(
        id: 'msg2',
        sender: 'lecturer1',
        recipient: 'student1',
        content: 'Hello! What is your question?',
        timestamp: DateTime.now().subtract(Duration(minutes: 3)), senderId: '', recipientId: '',
      ),
    ];
    notifyListeners();
  }

  void sendMessage(Message message) {
    // TODO: Implement sending message to a data source
    _messages.add(message);
    notifyListeners();
  }

  // Add more methods for specific chat functionalities as needed
  // e.g., markMessageAsRead, deleteMessage, etc.
}