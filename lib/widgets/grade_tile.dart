import 'package:flutter/material.dart';

class GradeTile extends StatelessWidget {
  final String subject;
  final String grade;

  const GradeTile({
    Key? key,
    required this.subject,
    required this.grade,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return ListTile(
      title: Text(subject),
      trailing: Text(grade),
    );
  }
}