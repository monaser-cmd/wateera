import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n.dart';
import '../../state/app_state.dart';
import '../../widgets/common.dart';

/// نسخة احتياطية: حفظ نسخة على الجهاز، أو استرجاعها من نص.
class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final TextEditingController _controller = TextEditingController();
  bool _busy = false;
  String? _status;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _saveFile() async {
    final AppStrings s = StringsScope.of(context);
    setState(() => _busy = true);
    final String? path = await context.read<AppState>().saveBackup();
    if (!mounted) return;
    setState(() {
      _busy = false;
      _status = path == null ? s.backupUnavailable : '${s.backupSaved}: $path';
    });
  }

  Future<void> _copy() async {
    final AppStrings s = StringsScope.of(context);
    final String data = context.read<AppState>().exportBackup();
    await Clipboard.setData(ClipboardData(text: data));
    if (!mounted) return;
    setState(() => _status = s.backupCopied);
  }

  Future<void> _restore() async {
    final AppStrings s = StringsScope.of(context);
    final String raw = _controller.text.trim();
    if (raw.isEmpty) return;
    // الاسترجاع بيستبدل كل حاجة، فبنسأل الأول.
    final bool? go = await showDialog<bool>(
      context: context,
      builder: (BuildContext dialogContext) => AlertDialog(
        backgroundColor: Brand.surfaceRaised,
        title: Text(s.backupRestore, style: Brand.heading(size: 18)),
        content: Text(s.backupRestoreConfirm, style: Brand.body(size: 14)),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: Text(s.backupRestoreNo),
          ),
          FilledButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: FilledButton.styleFrom(backgroundColor: Brand.accent),
            child: Text(
              s.backupRestoreYes,
              style: Brand.body(size: 14, weight: FontWeight.w600, color: Brand.background),
            ),
          ),
        ],
      ),
    );
    if (go != true || !mounted) return;
    setState(() => _busy = true);
    try {
      final int restored = await context.read<AppState>().importBackup(raw);
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = '${s.backupRestored}: $restored';
      });
    } on Object {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _status = s.backupInvalid;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);

    return Scaffold(
      backgroundColor: Brand.background,
      appBar: AppBar(
        backgroundColor: Brand.background,
        surfaceTintColor: Brand.background,
        elevation: 0,
        title: Text(s.backup, style: Brand.heading(size: 19)),
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: <Widget>[
            Text(s.backupBody, style: Brand.body(size: 13.5, color: Brand.textMuted)),
            const SizedBox(height: 16),
            WateeraCard(
              onTap: _busy ? null : _saveFile,
              child: Row(
                children: <Widget>[
                  const Icon(Icons.save_alt, color: Brand.accent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.backupSave, style: Brand.body(size: 15, weight: FontWeight.w500)),
                  ),
                  if (_busy)
                    const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Brand.accent),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            WateeraCard(
              onTap: _busy ? null : _copy,
              child: Row(
                children: <Widget>[
                  const Icon(Icons.copy_all_outlined, color: Brand.accent, size: 22),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(s.backupCopy, style: Brand.body(size: 15, weight: FontWeight.w500)),
                  ),
                ],
              ),
            ),
            if (_status != null) ...<Widget>[
              const SizedBox(height: 14),
              Text(_status!, style: Brand.body(size: 12.5, color: Brand.accent)),
            ],
            const SizedBox(height: 26),
            SectionTitle(s.backupRestore),
            TextField(
              controller: _controller,
              minLines: 4,
              maxLines: 8,
              textDirection: TextDirection.ltr,
              style: Brand.body(size: 12.5),
              decoration: InputDecoration(
                hintText: s.backupRestoreHint,
                hintStyle: Brand.body(size: 12.5, color: Brand.textMuted),
                filled: true,
                fillColor: Brand.surface,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Brand.border),
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(14),
                  borderSide: const BorderSide(color: Brand.border),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 50,
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Brand.accent,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(25)),
                ),
                onPressed: _busy ? null : _restore,
                child: Text(
                  s.backupRestore,
                  style: Brand.body(size: 15, weight: FontWeight.w600, color: Brand.background),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
