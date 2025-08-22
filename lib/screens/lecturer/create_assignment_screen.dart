import 'package:flutter/material.dart';

class CreateAssignmentScreen extends StatelessWidget {
  const CreateAssignmentScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Create Assignment'),
      ),
      body: const Center(
        child: Text('Create Assignment Screen'),
      ),
    );
  }
}