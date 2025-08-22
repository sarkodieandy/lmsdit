import 'package:flutter/material.dart';

class GradeTile extends StatelessWidget {
  final String subject;
  final String grade;

  const GradeTile({super.key, required this.subject, required this.grade});

  @override
  Widget build(BuildContext context) {
    return ListTile(title: Text(subject), trailing: Text(grade));
  }
}
