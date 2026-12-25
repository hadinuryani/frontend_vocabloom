import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/models/vocabloom_models.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/tactile_components.dart';
import '../../core/widgets/theme_transition_scope.dart';
import '../../core/widgets/vocabloom_tree.dart';
import '../auth/auth_screen.dart';
import 'leaderboard_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key, required this.controller});

  final VocabloomController controller;

  void _showEditNameDialog(BuildContext context) {
    final current = controller.user?.name.trim() ?? '';
    final nameCtrl = TextEditingController(
      text: (current.isNotEmpty && current != 'Tamu') ? current : '',
    );
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nama Panggilan'),
        content: TextField(
          key: const Key('profile_name_input'),
          controller: nameCtrl,
          autofocus: true,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(
            labelText: 'Nama panggilan',
            hintText: 'Mis. Ahmad',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Batal'),
          ),
          FilledButton(
            key: const Key('profile_name_save_btn'),
            onPressed: () {
              controller.setDisplayName(nameCtrl.text);
              Navigator.pop(ctx);
            },
            child: const Text('Simpan'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = controller.user;
    final tree = controller.treeGrowth;
    final palette = VocabloomPalette.of(context);
    if (user == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      child: ResponsiveCenter(
        maxWidth: 740,
        padding: const EdgeInsets.fromLTRB(20, 18, 20, 36),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Profil',
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.4,
                color: palette.textPrimary,
              ),
            ),
            const SizedBox(height: 14),

            // Profile Identity + Circular Tree Avatar + 5-Level Progress Bar
            _ProfileLevelCard(
              user: user,
              tree: tree,
              isGuest: controller.isGuest,
              onInspectTree: () => showTreeGrowthSheet(context, tree: tree),
            ),
            const SizedBox(height: 16),

            // Peringkat Pembelajar Entry Button
            ElevatedSurface(
              key: const Key('profile_leaderboard_btn'),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
              onTap: () => Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => LeaderboardScreen(controller: controller),
                ),
              ),
              child: ListTile(
                leading: const Icon(
                  Icons.leaderboard_rounded,
                  color: VocabloomColors.primaryBlue,
                ),
                title: const Text(
                  'Peringkat Pembelajar',
                  style: TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                ),
                subtitle: Text(
                  '${user.quizPoints} poin kuis · lihat peringkatmu',
                  style: TextStyle(
                    fontSize: 12.5,
                    color: palette.textSecondary,
                  ),
                ),
                trailing: const Icon(Icons.chevron_right_rounded),
              ),
            ),
            const SizedBox(height: 16),

            // Learning Preferences
            ElevatedSurface(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Target Kata Harian',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: palette.textPrimary,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children:
                        [
                          (5, 'Santai', '3 mnt'),
                          (10, 'Ideal', '5 mnt'),
                          (20, 'Intensif', '10 mnt'),
                        ].map((preset) {
                          final active = user.dailyNewLimit == preset.$1;
                          return Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 4,
                              ),
                              child: InkWell(
                                borderRadius: BorderRadius.circular(14),
                                onTap: () => controller.updateStudyPreferences(
                                  dailyNewLimit: preset.$1,
                                ),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 160),
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 12,
                                  ),
                                  decoration: BoxDecoration(
                                    color: active
                                        ? palette.blueTint
                                        : palette.surfaceSoft,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: active
                                          ? VocabloomColors.primaryBlue
                                          : Colors.transparent,
                                      width: 1.5,
                                    ),
                                  ),
                                  child: Column(
                                    children: [
                                      Text(
                                        '${preset.$1} kata',
                                        style: TextStyle(
                                          fontWeight: FontWeight.w800,
                                          fontSize: 14,
                                          color: active
                                              ? VocabloomColors.primaryBlue
                                              : palette.textPrimary,
                                        ),
                                      ),
                                      Text(
                                        '${preset.$2} · ${preset.$3}',
                                        style: TextStyle(
                                          fontSize: 12,
                                          color: palette.textSecondary,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          );
                        }).toList(),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),

            // Appearance, Nickname & Cloud Server
            ElevatedSurface(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
              child: Column(
                children: [
                  ListTile(
                    key: const Key('profile_edit_name_tile'),
                    leading: const Icon(
                      Icons.badge_outlined,
                      color: VocabloomColors.primaryBlue,
                    ),
                    title: const Text(
                      'Nama Panggilan',
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14.5,
                      ),
                    ),
                    subtitle: Text(
                      controller.displayFirstName,
                      style: const TextStyle(fontSize: 12),
                    ),
                    trailing: const Icon(Icons.chevron_right_rounded),
                    onTap: () => _showEditNameDialog(context),
                  ),
                  Divider(height: 1, color: palette.border),
                  Builder(
                    builder: (switchCtx) => SwitchListTile(
                      secondary: Icon(
                        controller.isDarkMode
                            ? Icons.dark_mode_outlined
                            : Icons.light_mode_outlined,
                        color: VocabloomColors.primaryBlue,
                      ),
                      title: const Text(
                        'Mode Gelap',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: const Text(
                        'Kontras lembut untuk belajar malam',
                        style: TextStyle(fontSize: 12),
                      ),
                      value: controller.isDarkMode,
                      onChanged: (v) => ThemeTransitionScope.toggleFromContext(
                        switchCtx,
                        () => controller.toggleDarkMode(v),
                      ),
                    ),
                  ),
                  Divider(height: 1, color: palette.border),
                  if (controller.isGuest)
                    ListTile(
                      key: const Key('profile_account_sync_tile'),
                      leading: const Icon(
                        Icons.cloud_outlined,
                        color: VocabloomColors.primaryBlue,
                      ),
                      title: const Text(
                        'Masuk atau Daftar Akun',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: const Text(
                        'Simpan poin ke peringkat global & cadangkan data',
                        style: TextStyle(fontSize: 12),
                      ),
                      trailing: const Icon(Icons.chevron_right_rounded),
                      onTap: () => showAccountAuthSheet(
                        context,
                        controller: controller,
                        initialRegister: false,
                      ),
                    )
                  else
                    ListTile(
                      key: const Key('profile_account_sync_tile'),
                      leading: Icon(
                        controller.pendingGuestSyncCount > 0
                            ? Icons.cloud_upload_outlined
                            : Icons.cloud_done_outlined,
                        color: controller.pendingGuestSyncCount > 0
                            ? VocabloomColors.warmAmber
                            : VocabloomColors.bloomGreen,
                      ),
                      title: const Text(
                        'Sinkronisasi Cloud',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          fontSize: 14.5,
                        ),
                      ),
                      subtitle: Text(
                        controller.pendingGuestSyncCount > 0
                            ? '${controller.pendingGuestSyncCount} progres siap diunggah'
                            : 'Tersinkron · ${user.email}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 12),
                      ),
                      trailing: TextButton(
                        onPressed: controller.isSyncing
                            ? null
                            : controller.syncNow,
                        child: Text(
                          controller.isSyncing ? 'Proses...' : 'Sinkronkan',
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                      ),
                      onTap: controller.isSyncing ? null : controller.syncNow,
                    ),
                ],
              ),
            ),

            if (!controller.isGuest) ...[
              const SizedBox(height: 20),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  side: BorderSide(color: palette.border),
                ),
                onPressed: controller.logout,
                icon: const Icon(Icons.logout_rounded),
                label: const Text(
                  'Keluar Akun',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _ProfileLevelCard extends StatelessWidget {
  const _ProfileLevelCard({
    required this.user,
    required this.tree,
    required this.isGuest,
    required this.onInspectTree,
  });

  final VocabUser user;
  final TreeGrowth tree;
  final bool isGuest;
  final VoidCallback onInspectTree;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final toNext = VocabloomTreeStages.wordsUntilNextLevel(tree);
    final progressRatio = (tree.masteryPercent / 100).clamp(0.0, 1.0);

    return ElevatedSurface(
      padding: const EdgeInsets.all(22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Top Avatar + User Summary Row
          Row(
            children: [
              GestureDetector(
                key: const Key('profile_tree_avatar'),
                onTap: onInspectTree,
                child: MouseRegion(
                  cursor: SystemMouseCursors.click,
                  child: Tooltip(
                    message: 'Ketuk untuk lihat 10 tahap pohon',
                    child: VocabloomTreeAvatar(level: tree.level, size: 68),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      (isGuest &&
                              (user.name.trim().isEmpty ||
                                  user.name.trim() == 'Tamu'))
                          ? 'Pembelajar Vocabloom'
                          : user.name,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18.5,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.3,
                        color: palette.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      isGuest ? 'Mode lokal · auto-save aktif' : user.email,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: palette.textSecondary,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${user.quizPoints} poin kuis · ${user.currentStreak} hari streak',
                      key: const Key('profile_quiz_points_summary'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: VocabloomColors.bloomGreen,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),
          Divider(height: 1, color: palette.border),
          const SizedBox(height: 16),

          // Level Progress Bar Header
          Row(
            children: [
              Expanded(
                child: Text(
                  'Level ${tree.level} / ${tree.maxLevel} · ${tree.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '${tree.masteryPercent}%',
                key: const Key('profile_level_percent'),
                style: const TextStyle(
                  fontSize: 14.5,
                  fontWeight: FontWeight.w800,
                  color: VocabloomColors.primaryBlue,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Smooth Gradient Level Progress Bar
          LayoutBuilder(
            builder: (context, constraints) {
              return ClipRRect(
                key: const Key('profile_level_progress_bar'),
                borderRadius: BorderRadius.circular(999),
                child: Container(
                  height: 9,
                  color: palette.surfaceSoft,
                  alignment: Alignment.centerLeft,
                  child: TweenAnimationBuilder<double>(
                    duration: const Duration(milliseconds: 420),
                    curve: Curves.easeOutCubic,
                    tween: Tween(begin: 0, end: progressRatio.clamp(0.03, 1.0)),
                    builder: (context, val, _) {
                      return Container(
                        width: constraints.maxWidth * val,
                        decoration: const BoxDecoration(
                          borderRadius: BorderRadius.all(Radius.circular(999)),
                          gradient: LinearGradient(
                            colors: [
                              VocabloomColors.primaryBlue,
                              VocabloomColors.skyBright,
                              VocabloomColors.sproutGreen,
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 10),

          // 10 Clean Milestone Step Indicators (1 .. 10)
          Row(
            children: VocabloomTreeStages.all.map((stage) {
              final reached = tree.level >= stage.level;
              final isCurrent = tree.level == stage.level;
              return Expanded(
                child: Column(
                  children: [
                    Container(
                      width: isCurrent ? 9 : 6,
                      height: isCurrent ? 9 : 6,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isCurrent
                            ? VocabloomColors.primaryBlue
                            : reached
                            ? VocabloomColors.sproutGreen
                            : palette.border,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${stage.level}',
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isCurrent
                            ? FontWeight.w800
                            : FontWeight.w600,
                        color: isCurrent
                            ? VocabloomColors.primaryBlue
                            : reached
                            ? palette.textPrimary
                            : palette.textSecondary,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 12),

          // Footer: Next Level Hint + Inspect 10 Stages Link
          Row(
            children: [
              Expanded(
                child: Text(
                  tree.level >= VocabloomTreeStages.maxLevel
                      ? '${tree.learnedCount}/${tree.totalCount} kata hafal · Level maksimal tercapai!'
                      : '${tree.learnedCount}/${tree.totalCount} kata hafal · $toNext kata lagi ke Lv. ${tree.level + 1}',
                  style: TextStyle(fontSize: 12, color: palette.textSecondary),
                ),
              ),
              TextButton(
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  minimumSize: const Size(0, 28),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                onPressed: onInspectTree,
                child: const Text(
                  'Detail',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: VocabloomColors.primaryBlue,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
