import 'package:flutter/material.dart';

class AssignmentSubmitScreen extends StatelessWidget {
  const AssignmentSubmitScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Submit Assignment'),
      ),
      body: Center(
        child: Text('Assignment Submission Screen'),
      ),
    );
  }
}