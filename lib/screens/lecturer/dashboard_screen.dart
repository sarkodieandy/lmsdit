import 'package:flutter/material.dart';

class LecturerDashboardScreen extends StatelessWidget {
  const LecturerDashboardScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Lecturer Dashboard'),
      ),
      body: const Center(
        child: Text('Welcome Lecturer!'),
      ),
    );
  }
}