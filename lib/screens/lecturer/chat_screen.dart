import 'package:flutter/material.dart';

class LecturerChatScreen extends StatelessWidget {
  const LecturerChatScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lecturer Chat'),
      ),
      body: Center(
        child: Text('Lecturer Chat Screen'),
      ),
    );
  }
}