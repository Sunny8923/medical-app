import 'package:flutter/material.dart';

class EmptySpecialitiesView extends StatelessWidget {
  const EmptySpecialitiesView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("No specialities available"));
  }
}

// Empty state for health concerns
class EmptyHealthConcernsView extends StatelessWidget {
  const EmptyHealthConcernsView({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const Center(child: Text("No concerns available"));
  }
}
