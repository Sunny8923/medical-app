import 'package:flutter/material.dart';

import '../../topSection/topsection.dart';
import 'empty_speciality_view.dart';
import 'health_concern_widgets.dart';
import 'health_consern_header.dart';
import 'specialities_header.dart';
import 'speciality_list_view.dart';

// Main widget class for specialities content
class SpecialitiesContent extends StatefulWidget {
  final List<Map<String, dynamic>> specialities;
  final bool hasShownHint;
  final Animation<Offset> slideAnimation;
  final Map<String, List<Map<String, dynamic>>> concerns;

  const SpecialitiesContent({
    Key? key,
    required this.specialities,
    required this.hasShownHint,
    required this.slideAnimation,
    required this.concerns,
  }) : super(key: key);

  @override
  State<SpecialitiesContent> createState() => _SpecialitiesContentState();
}

class _SpecialitiesContentState extends State<SpecialitiesContent> {
  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(7.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const TopSection(),
          const SpecialitiesHeader(),
          const SizedBox(height: 5),
          widget.specialities.isEmpty
              ? const EmptySpecialitiesView()
              : SpecialitiesListView(
                  specialities: widget.specialities,
                  hasShownHint: widget.hasShownHint,
                  slideAnimation: widget.slideAnimation,
                ),
          const SizedBox(height: 10),
          const HealthConcernsHeader(),
          const SizedBox(height: 5),
          widget.specialities.isEmpty
              ? const EmptyHealthConcernsView()
              : HealthConcernsList(
                  specialities: widget.specialities,
                  concerns: widget.concerns,
                ),
        ],
      ),
    );
  }
}
