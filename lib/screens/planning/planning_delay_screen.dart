import 'package:flutter/material.dart';

import 'planning_screen.dart';

class PlanningDelayScreen extends StatelessWidget {
  final String priority;

  const PlanningDelayScreen({
    super.key,
    this.priority = 'All',
  });

  @override
  Widget build(BuildContext context) {
    return PlanningScreen(
      type: 'delay',
      priority: priority,
    );
  }
}
