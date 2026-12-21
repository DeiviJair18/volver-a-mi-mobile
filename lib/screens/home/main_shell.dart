import 'dart:async';

import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../core/theme.dart';
import '../../providers/home_provider.dart';
import '../../services/haptics_service.dart';
import '../../services/notification_service.dart';
import '../../widgets/app_gradient_background.dart';

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.navigationShell});

  final StatefulNavigationShell navigationShell;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  StreamSubscription<NotificationTapTarget>? _notificationTapSub;

  @override
  void initState() {
    super.initState();
    _notificationTapSub = NotificationService.instance.onNotificationTap.listen(
      _handleNotificationTap,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final pending = NotificationService.instance.consumePendingTapTarget();
      if (pending != null) {
        _handleNotificationTap(pending);
      }
    });
  }

  @override
  void dispose() {
    _notificationTapSub?.cancel();
    super.dispose();
  }

  Future<void> _handleNotificationTap(NotificationTapTarget target) async {
    if (!mounted) return;
    widget.navigationShell.goBranch(0, initialLocation: true);

    final home = context.read<HomeProvider>();
    if (home.dailyMessage == null && !home.isLoading) {
      await home.loadDashboard();
    } else {
      await home.syncAdminUpdates();
    }

    if (!mounted) return;
    home.requestOpenNotificationTarget(target);
  }

  void _onTap(int index) {
    HapticsService.instance.selectionClick();
    final switchingToHome = index == 0;
    widget.navigationShell.goBranch(
      index,
      initialLocation: index == widget.navigationShell.currentIndex,
    );

    if (switchingToHome) {
      context.read<HomeProvider>().syncAdminUpdates();
    }
  }

  SystemUiOverlayStyle _overlayForBranch(int index) {
    // 0: Inicio (cream -> dark icons)
    // 1: Apoyo IA (lavender gradient header -> light icons)
    // 2: Comunidad (indigo header -> light icons)
    // 3: Perfil (indigo/lavender gradient header -> light icons)
    return index == 0 ? AppTheme.darkStatusBar : AppTheme.lightStatusBar;
  }

  @override
  Widget build(BuildContext context) {
    final currentIndex = widget.navigationShell.currentIndex;
    final overlayStyle = _overlayForBranch(currentIndex);

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: AppGradientBackground(
        showAmbientGlows: false,
        child: Scaffold(
          backgroundColor: Colors.transparent,
          body: widget.navigationShell,
          bottomNavigationBar: Container(
            decoration: BoxDecoration(
              color: AppColors.surfaceLowest.withValues(alpha: 0.94),
              border: const Border(
                top: BorderSide(color: AppColors.outlineVariant),
              ),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.softShadow,
                  blurRadius: 12,
                  offset: Offset(0, -3),
                ),
              ],
            ),
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    _NavItem(
                      label: 'Inicio',
                      icon: Icons.home_outlined,
                      activeIcon: Icons.home_rounded,
                      selected: currentIndex == 0,
                      semanticsId: 'nav_tab_home',
                      onTap: () => _onTap(0),
                    ),
                    _NavItem(
                      label: 'Apoyo IA',
                      icon: Icons.auto_awesome_outlined,
                      activeIcon: Icons.auto_awesome_rounded,
                      selected: currentIndex == 1,
                      semanticsId: 'nav_tab_ai',
                      onTap: () => _onTap(1),
                    ),
                    _NavItem(
                      label: 'Comunidad',
                      icon: Icons.group_outlined,
                      activeIcon: Icons.group_rounded,
                      selected: currentIndex == 2,
                      semanticsId: 'nav_tab_community',
                      onTap: () => _onTap(2),
                    ),
                    _NavItem(
                      label: 'Perfil',
                      icon: Icons.person_outline_rounded,
                      activeIcon: Icons.person_rounded,
                      selected: currentIndex == 3,
                      semanticsId: 'nav_tab_profile',
                      onTap: () => _onTap(3),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  const _NavItem({
    required this.label,
    required this.icon,
    required this.activeIcon,
    required this.selected,
    required this.semanticsId,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final IconData activeIcon;
  final bool selected;
  final String semanticsId;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? AppColors.primary : AppColors.onSurfaceVariant;

    return Expanded(
      child: Semantics(
        identifier: semanticsId,
        label: label,
        selected: selected,
        button: true,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.regular),
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(selected ? activeIcon : icon, color: color, size: 24),
                const SizedBox(height: 4),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: color,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
