import 'package:flutter/material.dart';

import 'guided_tour_controller.dart';

/// Process-wide active controller so pushed routes (Profile, modules) can
/// still start/replay tours without inheriting the shell [InheritedWidget].
class GuidedTourHost {
  GuidedTourHost._();
  static GuidedTourController? active;
}

class GuidedTourScope extends InheritedNotifier<GuidedTourController> {
  const GuidedTourScope({
    super.key,
    required GuidedTourController controller,
    required super.child,
  }) : super(notifier: controller);

  static GuidedTourController of(BuildContext context) {
    final scope =
        context.dependOnInheritedWidgetOfExactType<GuidedTourScope>();
    assert(scope != null || GuidedTourHost.active != null,
        'GuidedTourScope not found');
    return scope?.notifier ?? GuidedTourHost.active!;
  }

  static GuidedTourController? maybeOf(BuildContext context) {
    return context
            .dependOnInheritedWidgetOfExactType<GuidedTourScope>()
            ?.notifier ??
        GuidedTourHost.active;
  }
}
