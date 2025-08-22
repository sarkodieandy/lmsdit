import 'package:flutter/material.dart';

class GradebookScreen extends StatelessWidget {
  const GradebookScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Gradebook')),
      body: const Center(child: Text('Gradebook Screen')),
    );
  }
}
