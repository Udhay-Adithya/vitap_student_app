import 'package:flutter/material.dart';

/// Centres a view that does not scroll, such as an empty or error state, and
/// still lets a surrounding [RefreshIndicator] answer a pull.
///
/// The indicator only listens to a scrollable, so an empty history page
/// could not be refreshed by pulling: the one moment a refresh is most
/// likely wanted.
class PullToRefreshFill extends StatelessWidget {
  const PullToRefreshFill({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        return SingleChildScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: constraints.maxHeight),
            child: Center(child: child),
          ),
        );
      },
    );
  }
}
