import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});
  @override State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => context.read<AppProvider>().loadNotifications());
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(builder: (context, p, _) {
      return Scaffold(
        backgroundColor: AppColors.background,
        body: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
              child: Row(children: [
                GestureDetector(
                  onTap: () => Navigator.pop(context),
                  child: Container(width: 40, height: 40,
                    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                    child: const Icon(Icons.arrow_back_ios_new_rounded, size: 16, color: AppColors.textPrimary)),
                ),
                const SizedBox(width: 12),
                const Text('Notifications',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.textPrimary)),
                const Spacer(),
                if (p.unreadCount > 0)
                  GestureDetector(
                    onTap: () async {
                      for (final n in p.notifications.where((n) => !n.isRead)) {
                        await p.markNotificationRead(n.id);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                          color: AppColors.primary.withOpacity(.1),
                          borderRadius: BorderRadius.circular(20)),
                      child: const Text('Mark all read',
                          style: TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w600)),
                    ),
                  ),
              ]),
            ),
            if (p.unreadCount > 0)
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 10, 20, 0),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                      color: AppColors.primary, borderRadius: BorderRadius.circular(20)),
                  child: Text('${p.unreadCount} new',
                      style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                ),
              ),
            const SizedBox(height: 16),
            Expanded(
              child: p.notifications.isEmpty
                  ? Center(
                      child: Column(mainAxisSize: MainAxisSize.min, children: [
                        Container(
                          width: 72, height: 72,
                          decoration: BoxDecoration(color: AppColors.progressBackground, borderRadius: BorderRadius.circular(20)),
                          child: const Icon(Icons.notifications_none_rounded, size: 36, color: AppColors.textSecondary),
                        ),
                        const SizedBox(height: 14),
                        const Text('All caught up!',
                            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: AppColors.textPrimary)),
                        const SizedBox(height: 4),
                        const Text('No notifications yet',
                            style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                      ]),
                    )
                  : ListView.separated(
                      padding: const EdgeInsets.symmetric(horizontal: 20),
                      itemCount: p.notifications.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 8),
                      itemBuilder: (_, i) {
                        final n = p.notifications[i];
                        return GestureDetector(
                          onTap: () {
                            if (!n.isRead) p.markNotificationRead(n.id);
                          },
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: n.isRead ? Colors.white : AppColors.primary.withOpacity(.05),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: n.isRead ? Colors.grey.shade100 : AppColors.primary.withOpacity(.25),
                                width: n.isRead ? 0.5 : 1.5,
                              ),
                            ),
                            child: Row(children: [
                              Container(
                                width: 42, height: 42,
                                decoration: BoxDecoration(
                                  color: n.isRead
                                      ? AppColors.progressBackground
                                      : AppColors.primary.withOpacity(.12),
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  _notifIcon(n.message),
                                  color: n.isRead ? AppColors.textSecondary : AppColors.primary,
                                  size: 20,
                                ),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(n.message,
                                    style: TextStyle(
                                      fontWeight: n.isRead ? FontWeight.w400 : FontWeight.w600,
                                      fontSize: 14,
                                      color: AppColors.textPrimary,
                                    )),
                                if (n.createdAt != null) ...[
                                  const SizedBox(height: 4),
                                  Text(n.createdAt!,
                                      style: const TextStyle(color: AppColors.textSecondary, fontSize: 11)),
                                ],
                              ])),
                              if (!n.isRead)
                                Container(
                                  width: 8, height: 8,
                                  decoration: const BoxDecoration(color: AppColors.primary, shape: BoxShape.circle),
                                ),
                            ]),
                          ),
                        );
                      },
                    ),
            ),
          ]),
        ),
      );
    });
  }

  IconData _notifIcon(String msg) {
    final m = msg.toLowerCase();
    if (m.contains('water') || m.contains('drink')) return Icons.water_drop_rounded;
    if (m.contains('sleep') || m.contains('bed')) return Icons.bedtime_rounded;
    if (m.contains('meal') || m.contains('eat') || m.contains('food')) return Icons.restaurant_rounded;
    if (m.contains('workout') || m.contains('exercise')) return Icons.fitness_center_rounded;
    if (m.contains('goal')) return Icons.flag_rounded;
    if (m.contains('weight')) return Icons.monitor_weight_outlined;
    return Icons.notifications_rounded;
  }
}
