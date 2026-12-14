import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/providers/app_state.dart';

/// Declarative RBAC guard widget driven by [AppPermission] codes.
class PermissionGate extends StatelessWidget {
  const PermissionGate({
    super.key,
    required this.permission,
    required this.child,
    this.fallback = const SizedBox.shrink(),
  });

  final String permission;
  final Widget child;
  final Widget fallback;

  @override
  Widget build(BuildContext context) {
    final allowed = context.select<AppState, bool>(
      (s) => s.hasPermission(permission),
    );
    return allowed ? child : fallback;
  }
}
