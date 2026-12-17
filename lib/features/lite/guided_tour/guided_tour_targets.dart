import 'package:flutter/material.dart';

import '../lite_modules.dart';

/// Stable [GlobalKey] registry for real IRIS Lite UI targets.
class GuidedTourTargets {
  GuidedTourTargets._();

  static final menuButton = GlobalKey(debugLabel: 'tour_menu');
  static final homeGreeting = GlobalKey(debugLabel: 'tour_home_greeting');
  static final homeSummary = GlobalKey(debugLabel: 'tour_home_summary');
  static final homeSites = GlobalKey(debugLabel: 'tour_home_sites');
  static final homeQuickActions = GlobalKey(debugLabel: 'tour_home_quick');
  static final homeNotifications = GlobalKey(debugLabel: 'tour_home_notif');
  static final profileAvatar = GlobalKey(debugLabel: 'tour_profile_avatar');

  static final Map<LiteModule, GlobalKey> _tabs = {
    for (final m in LiteModule.values)
      m: GlobalKey(debugLabel: 'tour_tab_${m.name}'),
  };

  static final Map<LiteModule, GlobalKey> _drawerItems = {
    for (final m in LiteModule.values)
      m: GlobalKey(debugLabel: 'tour_drawer_${m.name}'),
  };

  static final Map<LiteModule, GlobalKey> _screenHeaders = {
    for (final m in LiteModule.values)
      m: GlobalKey(debugLabel: 'tour_header_${m.name}'),
  };

  static final Map<String, GlobalKey> _actions = {};

  static GlobalKey tab(LiteModule module) => _tabs[module]!;

  static GlobalKey drawer(LiteModule module) => _drawerItems[module]!;

  static GlobalKey screenHeader(LiteModule module) => _screenHeaders[module]!;

  static GlobalKey action(String id) =>
      _actions.putIfAbsent(id, () => GlobalKey(debugLabel: 'tour_action_$id'));

  static GlobalKey? byId(String targetId) {
    switch (targetId) {
      case 'menu':
        return menuButton;
      case 'home.greeting':
        return homeGreeting;
      case 'home.summary':
        return homeSummary;
      case 'home.sites':
        return homeSites;
      case 'home.quickActions':
        return homeQuickActions;
      case 'home.notifications':
        return homeNotifications;
      case 'profile.avatar':
        return profileAvatar;
      default:
        if (targetId.startsWith('tab.')) {
          final name = targetId.substring(4);
          final module = LiteModule.values.where((m) => m.name == name);
          return module.isEmpty ? null : tab(module.first);
        }
        if (targetId.startsWith('drawer.')) {
          final name = targetId.substring(7);
          final module = LiteModule.values.where((m) => m.name == name);
          return module.isEmpty ? null : drawer(module.first);
        }
        if (targetId.startsWith('header.')) {
          final name = targetId.substring(7);
          final module = LiteModule.values.where((m) => m.name == name);
          return module.isEmpty ? null : screenHeader(module.first);
        }
        if (targetId.startsWith('action.')) {
          return action(targetId.substring(7));
        }
        return null;
    }
  }
}
