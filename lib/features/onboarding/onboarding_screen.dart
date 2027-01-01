import 'package:material_ui/material_ui.dart';

import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/tactile_components.dart';
import '../../core/widgets/vocabloom_brand.dart';
import '../../core/widgets/vocabloom_tree.dart';

typedef OnboardingCompleteCallback = void Function({
  String? displayName,
  bool skipName,
});

/// First-launch 4-slide Onboarding carousel introducing Vocabloom's structured
/// vocabulary, 4 offline-first study/quiz modes, 10-level tree growth + leaderboard,
/// and optional nickname personalization before entering Home.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key, required this.onComplete});

  final OnboardingCompleteCallback onComplete;

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const int _pageCount = 4;

  final PageController _pageCtrl = PageController();
  final TextEditingController _nameCtrl = TextEditingController();
  int _pageIndex = 0;

  bool get _isLastPage => _pageIndex == _pageCount - 1;

  @override
  void dispose() {
    _pageCtrl.dispose();
    _nameCtrl.dispose();
    super.dispose();
  }

  void _goToPage(int target) {
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;
    if (reduceMotion) {
      _pageCtrl.jumpToPage(target);
      return;
    }
    _pageCtrl.animateToPage(
      target,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOutCubic,
    );
  }

  void _finish({required bool skipName}) {
    final trimmed = _nameCtrl.text.trim();
    widget.onComplete(
      displayName: (!skipName && trimmed.isNotEmpty) ? trimmed : null,
      skipName: skipName || trimmed.isEmpty,
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    final reduceMotion = MediaQuery.maybeDisableAnimationsOf(context) ?? false;

    return Scaffold(
      key: const Key('onboarding_screen'),
      body: SafeArea(
        child: ResponsiveCenter(
          maxWidth: 540,
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Top Brand + Skip Row
              Row(
                children: [
                  const VocabloomIcon(size: 32, showGlow: false),
                  const SizedBox(width: 10),
                  Text(
                    'Vocabloom',
                    style: TextStyle(
                      fontFamily: VocabloomTheme.displayFont,
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: palette.textPrimary,
                    ),
                  ),
                  const Spacer(),
                  if (!_isLastPage)
                    TextButton(
                      key: const Key('onboarding_skip_btn'),
                      onPressed: () => _finish(skipName: true),
                      child: Text(
                        'Lewati',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                          color: palette.textSecondary,
                        ),
                      ),
                    )
                  else
                    const SizedBox(height: 48),
                ],
              ),

              // 4 Interactive Slides
              Expanded(
                child: PageView(
                  controller: _pageCtrl,
                  onPageChanged: (idx) => setState(() => _pageIndex = idx),
                  children: [
                    const _VocabularySlide(),
                    const _PracticeModesSlide(),
                    const _TreeAndRankSlide(),
                    _NicknameSlide(
                      controller: _nameCtrl,
                      onSubmitted: () => _finish(skipName: false),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 12),

              // Smooth Page Indicator Dots
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_pageCount, (i) {
                  final active = i == _pageIndex;
                  return AnimatedContainer(
                    duration: reduceMotion
                        ? Duration.zero
                        : const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active
                          ? VocabloomColors.primaryBlue
                          : palette.border,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),

              // Primary Footer Actions
              if (_isLastPage) ...[
                TactileButton(
                  key: const Key('onboarding_start_btn'),
                  color: VocabloomColors.sproutGreen,
                  ledgeColor: VocabloomColors.bloomGreenShadow,
                  onPressed: () => _finish(skipName: false),
                  child: const Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text('Mulai Belajar'),
                      SizedBox(width: 6),
                      Icon(Icons.arrow_forward_rounded, size: 19),
                    ],
                  ),
                ),
                const SizedBox(height: 6),
                TextButton(
                  key: const Key('onboarding_skip_name_btn'),
                  onPressed: () => _finish(skipName: true),
                  child: Text(
                    'Lewati tanpa nama',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: palette.textSecondary,
                    ),
                  ),
                ),
              ] else
                Row(
                  children: [
                    if (_pageIndex > 0) ...[
                      OutlinedButton(
                        key: const Key('onboarding_back_btn'),
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 15,
                          ),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          side: BorderSide(color: palette.border),
                        ),
                        onPressed: () => _goToPage(_pageIndex - 1),
                        child: Icon(
                          Icons.arrow_back_rounded,
                          size: 20,
                          color: palette.textPrimary,
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: TactileButton(
                        key: const Key('onboarding_next_btn'),
                        color: VocabloomColors.primaryBlue,
                        ledgeColor: VocabloomColors.primaryBlueShadow,
                        onPressed: () => _goToPage(_pageIndex + 1),
                        child: const Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text('Lanjut'),
                            SizedBox(width: 6),
                            Icon(Icons.arrow_forward_rounded, size: 19),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SlideLayout extends StatelessWidget {
  const _SlideLayout({
    super.key,
    required this.visual,
    required this.kicker,
    required this.title,
    required this.subtitle,
    this.extra,
  });

  final Widget visual;
  final String kicker;
  final String title;
  final String subtitle;
  final Widget? extra;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 8),
          visual,
          const SizedBox(height: 26),
          Text(
            kicker,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              letterSpacing: 1.0,
              color: VocabloomColors.primaryBlue,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w800,
              letterSpacing: -0.5,
              height: 1.2,
              color: palette.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: palette.textSecondary,
            ),
          ),
          if (extra != null) ...[const SizedBox(height: 20), extra!],
        ],
      ),
    );
  }
}

class _VocabularySlide extends StatelessWidget {
  const _VocabularySlide();

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return _SlideLayout(
      key: const Key('onboarding_slide_0'),
      kicker: 'KURIKULUM TERSTRUKTUR',
      title: '4.000+ Kosakata Inggris ↔ Indonesia',
      subtitle: 'Belajar rapi dari 5 kelas kata dan 51 topik harian seperti buah, pekerjaan, perjalanan, hingga idiom—lengkap dengan audio pelafalan.',
      visual: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.isDark
                ? const [Color(0xFF132445), Color(0xFF0E2331)]
                : const [Color(0xFFEFF6FF), Color(0xFFECFDF5)],
          ),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            const Wrap(
              spacing: 8,
              runSpacing: 8,
              alignment: WrapAlignment.center,
              children: [
                _TopicPreviewChip(
                  label: 'Verb',
                  color: VocabloomColors.primaryBlue,
                ),
                _TopicPreviewChip(
                  label: 'Noun',
                  color: VocabloomColors.skyBlue,
                ),
                _TopicPreviewChip(
                  label: '51 Topik',
                  color: VocabloomColors.bloomGreen,
                ),
                _TopicPreviewChip(
                  label: 'Idiom',
                  color: VocabloomColors.royalBlue,
                ),
              ],
            ),
            const SizedBox(height: 16),
            ElevatedSurface(
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 16),
              borderRadius: 20,
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'thrive',
                          style: TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.w800,
                            letterSpacing: -0.4,
                            color: palette.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          '/θraɪv/ · verb',
                          style: TextStyle(
                            fontSize: 12,
                            color: palette.textSecondary,
                          ),
                        ),
                        const SizedBox(height: 6),
                        const Text(
                          'berkembang pesat, tumbuh subur',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: VocabloomColors.primaryBlue,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: palette.blueTint,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.volume_up_rounded,
                      color: VocabloomColors.primaryBlue,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TopicPreviewChip extends StatelessWidget {
  const _TopicPreviewChip({required this.label, required this.color});

  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 7,
            height: 7,
            decoration: BoxDecoration(color: color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: palette.textPrimary,
            ),
          ),
        ],
      ),
    );
  }
}

class _PracticeModesSlide extends StatelessWidget {
  const _PracticeModesSlide();

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    const modes = [
      (
        Icons.style_rounded,
        'Flashcard 3D',
        'Swipe cepat & balik kartu',
        VocabloomColors.primaryBlue,
      ),
      (
        Icons.checklist_rounded,
        'Pilihan Ganda',
        '4 opsi acak + poin kuis',
        VocabloomColors.sproutGreen,
      ),
      (
        Icons.graphic_eq_rounded,
        'Dengan Suara',
        'Latih pendengaran',
        VocabloomColors.skyBlue,
      ),
      (
        Icons.keyboard_alt_outlined,
        'Kuis Isian',
        'Ketik jawaban aktif',
        VocabloomColors.bloomGreen,
      ),
    ];

    return _SlideLayout(
      key: const Key('onboarding_slide_1'),
      kicker: 'LATIHAN CERDAS & CEPAT',
      title: '4 Mode Belajar yang Jalan Tanpa Internet',
      subtitle: 'Uji ingatanmu lewat Flashcard 3D dan 3 mode kuis interaktif. Jadwal ulasan pintar (SRS) bekerja instan di perangkat dan otomatis tersinkron saat online.',
      visual: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.isDark
                ? const [Color(0xFF12233B), Color(0xFF102A24)]
                : const [Color(0xFFEFF6FF), Color(0xFFF0FDF4)],
          ),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            GridView.count(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisCount: 2,
              crossAxisSpacing: 10,
              mainAxisSpacing: 10,
              childAspectRatio: 1.55,
              children: modes.map((m) {
                return Container(
                  padding: const EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(m.$1, size: 22, color: m.$4),
                      const SizedBox(height: 6),
                      Text(
                        m.$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                          color: palette.textPrimary,
                        ),
                      ),
                      Text(
                        m.$3,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11,
                          color: palette.textSecondary,
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: palette.greenTint,
                borderRadius: BorderRadius.circular(999),
              ),
              child: const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.bolt_rounded,
                    size: 15,
                    color: VocabloomColors.bloomGreen,
                  ),
                  SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Respons instan · auto-save lokal',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: VocabloomColors.bloomGreen,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TreeAndRankSlide extends StatelessWidget {
  const _TreeAndRankSlide();

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return _SlideLayout(
      key: const Key('onboarding_slide_2'),
      kicker: 'TUMBUH BERSAMA',
      title: 'Rawat Pohon 10 Level & Kejar Peringkat',
      subtitle: 'Setiap kosakata yang dihafal menumbuhkan pohonmu dari Tunas Awal (Lv. 1) hingga Pohon Agung (Lv. 10), sambil mengumpulkan poin kuis untuk naik peringkat.',
      visual: Container(
        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 22),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(26),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: palette.isDark
                ? const [Color(0xFF102A24), Color(0xFF1B243B)]
                : const [Color(0xFFECFDF5), Color(0xFFFEFCE8)],
          ),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          children: [
            FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const _StageMiniBadge(level: 1, label: 'Lv. 1', size: 52),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                  ),
                  const _StageMiniBadge(level: 5, label: 'Lv. 5', size: 62),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Icon(
                      Icons.arrow_forward_rounded,
                      size: 18,
                      color: palette.textSecondary,
                    ),
                  ),
                  const _StageMiniBadge(level: 10, label: 'Lv. 10', size: 78),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
              decoration: BoxDecoration(
                color: palette.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: palette.border),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(
                    Icons.emoji_events_rounded,
                    size: 18,
                    color: VocabloomColors.warmAmber,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      '+10 poin Pilihan Ganda · +15 poin Isian',
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                        color: palette.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StageMiniBadge extends StatelessWidget {
  const _StageMiniBadge({
    required this.level,
    required this.label,
    required this.size,
  });

  final int level;
  final String label;
  final double size;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);
    return Column(
      children: [
        VocabloomTreeAvatar(level: level, size: size, animate: level == 10),
        const SizedBox(height: 6),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: level == 10 ? FontWeight.w800 : FontWeight.w700,
            color: level == 10
                ? VocabloomColors.bloomGreen
                : palette.textSecondary,
          ),
        ),
      ],
    );
  }
}

class _NicknameSlide extends StatelessWidget {
  const _NicknameSlide({required this.controller, required this.onSubmitted});

  final TextEditingController controller;
  final VoidCallback onSubmitted;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return _SlideLayout(
      key: const Key('onboarding_slide_3'),
      kicker: 'SIAP MEMULAI',
      title: 'Siapa nama panggilanmu?',
      subtitle: 'Supaya sapaan belajarmu terasa lebih personal. Tidak perlu login—kamu bisa langsung belajar sekarang.',
      visual: Center(
        child: Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: palette.greenTint,
          ),
          child: const VocabloomTreeAvatar(level: 1, size: 84),
        ),
      ),
      extra: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          TextField(
            key: const Key('onboarding_name_input'),
            controller: controller,
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.done,
            onSubmitted: (_) => onSubmitted(),
            decoration: const InputDecoration(
              labelText: 'Nama panggilan (opsional)',
              hintText: 'Mis. Ahmad',
              prefixIcon: Icon(Icons.waving_hand_rounded, size: 20),
            ),
          ),
          const SizedBox(height: 12),
          ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              final trimmed = value.text.trim();
              final first = trimmed.isEmpty
                  ? 'Learner'
                  : trimmed.split(RegExp(r'\s+')).first;
              return Center(
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 7,
                  ),
                  decoration: BoxDecoration(
                    color: palette.blueTint,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'Pratinjau sapaan: Welcome, $first',
                    key: const Key('onboarding_greeting_preview'),
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                      color: VocabloomColors.primaryBlue,
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}
