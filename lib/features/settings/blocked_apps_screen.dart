import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/brand.dart';
import '../../core/l10n.dart';
import '../../data/blocked_apps.dart';
import '../../data/models.dart';
import '../../state/app_state.dart';

/// اختيار التطبيقات اللي الهدوء بيقفلها.
/// القائمة بتيجي من أندرويد عبر استعلام اللانشر، من غير QUERY_ALL_PACKAGES.
class BlockedAppsScreen extends StatefulWidget {
  const BlockedAppsScreen({super.key, this.embedded = false});

  /// جوه التطبيق كـtab، مش شاشة مفتوحة.
  final bool embedded;

  @override
  State<BlockedAppsScreen> createState() => _BlockedAppsScreenState();
}

class _BlockedAppsScreenState extends State<BlockedAppsScreen> {
  bool _loading = true;
  bool _fromDevice = false;
  List<InstalledApp> _apps = const <InstalledApp>[];
  late Set<String> _selected;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _selected = context.read<AppState>().settings.blockedPackages.toSet();
    _load();
  }

  Future<void> _load() async {
    final AppState app = context.read<AppState>();
    final List<InstalledApp> apps = await app.installedApps();
    if (!mounted) return;
    setState(() {
      _fromDevice = apps.isNotEmpty;
      _apps = apps;
      // مفيش أي تطبيق بيتعلّم من نفسه: المستخدم هو اللي بيختار.
      _loading = false;
    });
  }

  Future<void> _save() async {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.read<AppState>();
    await app.patchSettings((AppSettings current) => current.copyWith(
          blockedPackages: _selected.toList(growable: false),
          blockedPackagesChosen: true,
        ));
    if (!mounted) return;
    if (widget.embedded) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.blockedAppsSaved)),
      );
      return;
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final AppState app = context.watch<AppState>();
    final String query = _query.trim().toLowerCase();
    final List<InstalledApp> filtered = query.isEmpty
        ? _apps
        : _apps
            .where((InstalledApp item) =>
                item.label.toLowerCase().contains(query) ||
                item.packageName.toLowerCase().contains(query))
            .toList(growable: false);

    final Widget content = SafeArea(
        top: false,
        child: _loading
            ? const Center(child: CircularProgressIndicator(color: Brand.accent))
            : Column(
                children: <Widget>[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          s.blockedAppsBody,
                          style: Brand.body(size: 13, color: Brand.textMuted),
                        ),
                        const SizedBox(height: 12),
                        TextField(
                          onChanged: (String value) => setState(() => _query = value),
                          textInputAction: TextInputAction.search,
                          decoration: InputDecoration(
                            hintText: s.blockedAppsSearch,
                            hintStyle: Brand.body(size: 14, color: Brand.textMuted),
                            prefixIcon: const Icon(Icons.search, color: Brand.textMuted),
                            filled: true,
                            fillColor: Brand.surface,
                            contentPadding:
                                const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
                        if (!_fromDevice) ...<Widget>[
                          const SizedBox(height: 10),
                          Row(
                            children: <Widget>[
                              Expanded(
                                child: Text(
                                  s.blockedAppsNoDevice,
                                  style: Brand.body(size: 11.5, color: Brand.textMuted),
                                ),
                              ),
                              TextButton(
                                onPressed: () {
                                  setState(() => _loading = true);
                                  _load();
                                },
                                child: Text(s.blockedAppsRetry,
                                    style: Brand.body(size: 12.5)),
                              ),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  Expanded(
                    child: filtered.isEmpty
                        ? Center(
                            child: Text(
                              s.blockedAppsEmpty,
                              style: Brand.body(size: 13.5, color: Brand.textMuted),
                            ),
                          )
                        : ListView.separated(
                            padding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
                            itemCount: filtered.length,
                            separatorBuilder: (BuildContext context, int index) =>
                                const Divider(height: 1, color: Brand.border),
                            itemBuilder: (BuildContext context, int index) {
                              final InstalledApp item = filtered[index];
                              final bool checked = _selected.contains(item.packageName);
                              return CheckboxListTile(
                                value: checked,
                                onChanged: (bool? value) {
                                  setState(() {
                                    if (value == true) {
                                      _selected.add(item.packageName);
                                    } else {
                                      _selected.remove(item.packageName);
                                    }
                                  });
                                },
                                activeColor: Brand.accent,
                                controlAffinity: ListTileControlAffinity.trailing,
                                title: Text(item.label, style: Brand.body(size: 14.5)),
                                subtitle: Text(
                                  item.packageName,
                                  style: Brand.body(size: 11, color: Brand.textMuted),
                                ),
                              );
                            },
                          ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 52,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: Brand.accent,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(26),
                          ),
                        ),
                        onPressed: _save,
                        child: Text(
                          '${s.blockedAppsSave} · ${_countLabel(_selected.length, s, app)}',
                          style: Brand.body(
                            size: 15,
                            weight: FontWeight.w600,
                            color: Brand.background,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
      );

    if (widget.embedded) return content;
    return Scaffold(
      backgroundColor: Colors.transparent,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        title: Text(s.blockedAppsTitle, style: Brand.heading(size: 19)),
        centerTitle: false,
      ),
      body: content,
    );
  }

  String _countLabel(int count, AppStrings s, AppState app) {
    if (s.isArabic) {
      if (count == 0) return 'مفيش اختيار';
      if (count == 1) return 'تطبيق واحد';
      if (count == 2) return 'تطبيقين';
      return '$count تطبيقات';
    }
    return count == 1 ? '1 app' : '$count apps';
  }
}
