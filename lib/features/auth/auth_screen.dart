import 'package:material_ui/material_ui.dart';

import '../../core/api/vocabloom_controller.dart';
import '../../core/theme/vocabloom_theme.dart';
import '../../core/widgets/tactile_components.dart';

/// Opens the clean Login / Register modal bottom sheet from Profile or after a Study Session
/// without blocking the user's initial entry into the Home screen.
Future<bool> showAccountAuthSheet(
  BuildContext context, {
  required VocabloomController controller,
  bool initialRegister = false,
}) async {
  controller.clearError();
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (ctx) => _AccountAuthSheet(
      controller: controller,
      initialRegister: initialRegister,
      studyDirection: controller.user?.studyDirection ?? 'mixed',
    ),
  );
  return result ?? false;
}

class _AccountAuthSheet extends StatefulWidget {
  const _AccountAuthSheet({
    required this.controller,
    required this.initialRegister,
    required this.studyDirection,
  });

  final VocabloomController controller;
  final bool initialRegister;
  final String studyDirection;

  @override
  State<_AccountAuthSheet> createState() => _AccountAuthSheetState();
}

class _AccountAuthSheetState extends State<_AccountAuthSheet> {
  late bool _isRegister;
  late final TextEditingController _nameCtrl;
  final _emailCtrl = TextEditingController(text: 'demo@vocabloom.app');
  final _passwordCtrl = TextEditingController(text: 'password');
  bool _obscure = true;

  @override
  void initState() {
    super.initState();
    _isRegister = widget.initialRegister;
    final currentName = widget.controller.user?.name.trim() ?? '';
    _nameCtrl = TextEditingController(
      text: (currentName.isNotEmpty && currentName != 'Tamu')
          ? currentName
          : '',
    );
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final ok = _isRegister
        ? await widget.controller.register(
            name: _nameCtrl.text,
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
            studyDirection: widget.studyDirection,
          )
        : await widget.controller.login(
            email: _emailCtrl.text,
            password: _passwordCtrl.text,
          );
    if (ok && mounted) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) {
        final busy = widget.controller.isBusy;
        final err = widget.controller.errorMessage;

        return Padding(
          padding: EdgeInsets.fromLTRB(
            24,
            4,
            24,
            MediaQuery.viewInsetsOf(context).bottom + 28,
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  _isRegister
                      ? 'Simpan Progres Belajarmu'
                      : 'Masuk ke Vocabloom',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                    color: palette.textPrimary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _isRegister
                      ? 'Buat akun gratis agar kebun kosakata & streak tersinkronisasi antar perangkat.'
                      : 'Lanjutkan jadwal hafalan Spaced Repetition dari akunmu.',
                  style: TextStyle(fontSize: 13, color: palette.textSecondary),
                ),
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: palette.surfaceSoft,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: _SheetTab(
                          label: 'Masuk',
                          active: !_isRegister,
                          onTap: () => setState(() => _isRegister = false),
                        ),
                      ),
                      Expanded(
                        child: _SheetTab(
                          label: 'Daftar Baru',
                          active: _isRegister,
                          onTap: () => setState(() => _isRegister = true),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_isRegister) ...[
                  TextField(
                    controller: _nameCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Nama Panggilan',
                      prefixIcon: Icon(Icons.person_outline_rounded),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
                TextField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  decoration: const InputDecoration(
                    labelText: 'Email',
                    prefixIcon: Icon(Icons.mail_outline_rounded),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: _passwordCtrl,
                  obscureText: _obscure,
                  decoration: InputDecoration(
                    labelText: 'Kata Sandi',
                    prefixIcon: const Icon(Icons.lock_outline_rounded),
                    suffixIcon: IconButton(
                      onPressed: () => setState(() => _obscure = !_obscure),
                      icon: Icon(
                        _obscure
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                      ),
                    ),
                  ),
                ),
                if (err != null) ...[
                  const SizedBox(height: 12),
                  Text(
                    err,
                    style: const TextStyle(
                      color: VocabloomColors.deepNavy,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TactileButton(
                  color: VocabloomColors.primaryBlue,
                  ledgeColor: VocabloomColors.primaryBlueShadow,
                  onPressed: busy ? null : _submit,
                  child: Text(
                    busy
                        ? 'Menghubungkan...'
                        : (_isRegister ? 'Buat Akun & Simpan' : 'Masuk'),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _SheetTab extends StatelessWidget {
  const _SheetTab({
    required this.label,
    required this.active,
    required this.onTap,
  });

  final String label;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = VocabloomPalette.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: active ? palette.surface : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: active && !palette.isDark
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 8,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
            color: active ? palette.textPrimary : palette.textSecondary,
          ),
        ),
      ),
    );
  }
}
