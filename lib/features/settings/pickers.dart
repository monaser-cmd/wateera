import 'package:flutter/material.dart';

import '../../core/brand.dart';
import '../../core/format.dart';
import '../../core/l10n.dart';
import '../../data/cities.dart';
import '../../data/models.dart';
import '../../widgets/common.dart';

Future<City?> showCityPicker(BuildContext context, {required City current}) {
  return showWateeraSheet<City>(
    context: context,
    child: _CityPickerSheet(current: current),
  );
}

class _CityPickerSheet extends StatefulWidget {
  const _CityPickerSheet({required this.current});

  final City current;

  @override
  State<_CityPickerSheet> createState() => _CityPickerSheetState();
}

class _CityPickerSheetState extends State<_CityPickerSheet> {
  String _query = '';

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final String query = _query.trim();
    final List<City> filtered = kCities
        .where((City city) =>
            query.isEmpty ||
            city.nameAr.contains(query) ||
            city.nameEn.toLowerCase().contains(query.toLowerCase()) ||
            city.countryAr.contains(query) ||
            city.countryEn.toLowerCase().contains(query.toLowerCase()))
        .toList(growable: false);

    return SizedBox(
      height: MediaQuery.sizeOf(context).height * 0.82,
      child: Column(
        children: <Widget>[
          SheetTitle(s.city, subtitle: s.onboardingCityBody),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: TextField(
              onChanged: (String value) => setState(() => _query = value),
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(
                hintText: s.isArabic ? 'دوّر على مدينتك' : 'Search for your city',
                hintStyle: Brand.body(size: 14, color: Brand.textMuted),
                prefixIcon: const Icon(Icons.search, color: Brand.textMuted),
                filled: true,
                fillColor: Brand.surface,
                contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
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
          ),
          const SizedBox(height: 8),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              itemCount: filtered.length,
              itemBuilder: (BuildContext context, int index) {
                final City city = filtered[index];
                final bool selected = city.id == widget.current.id;
                return ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  title: Text(city.name(s), style: Brand.body(size: 15, weight: FontWeight.w500)),
                  subtitle: Text(city.country(s), style: Brand.body(size: 12.5, color: Brand.textMuted)),
                  trailing: selected
                      ? const Icon(Icons.check_circle, color: Brand.accent, size: 20)
                      : null,
                  onTap: () => Navigator.of(context).pop(city),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

Future<CalcMethod?> showMethodPicker(BuildContext context, {required CalcMethod current}) {
  return showWateeraSheet<CalcMethod>(
    context: context,
    child: _MethodPickerSheet(current: current),
  );
}

class _MethodPickerSheet extends StatelessWidget {
  const _MethodPickerSheet({required this.current});

  final CalcMethod current;

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SheetTitle(s.method, subtitle: s.onboardingMethodBody),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            children: <Widget>[
              for (final CalcMethod method in CalcMethod.values)
                ListTile(
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  title: Text(method.label(s), style: Brand.body(size: 15, weight: FontWeight.w500)),
                  subtitle: Text(method.angles(s), style: Brand.body(size: 12.5, color: Brand.textMuted)),
                  trailing: method == current
                      ? const Icon(Icons.check_circle, color: Brand.accent, size: 20)
                      : null,
                  onTap: () => Navigator.of(context).pop(method),
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

Future<HighLatitudeChoice?> showHighLatitudePicker(
  BuildContext context, {
  required HighLatitudeChoice current,
}) {
  return showWateeraSheet<HighLatitudeChoice>(
    context: context,
    child: Builder(
      builder: (BuildContext context) {
        final AppStrings s = StringsScope.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetTitle(s.highLatitude),
            for (final HighLatitudeChoice choice in HighLatitudeChoice.values)
              ListTile(
                title: Text(choice.label(s), style: Brand.body(size: 15)),
                trailing: choice == current
                    ? const Icon(Icons.check_circle, color: Brand.accent, size: 20)
                    : null,
                onTap: () => Navigator.of(context).pop(choice),
              ),
            const SizedBox(height: 12),
          ],
        );
      },
    ),
  );
}

Future<Map<String, int>?> showAdjustmentsSheet(
  BuildContext context, {
  required Map<String, int> current,
}) {
  return showWateeraSheet<Map<String, int>>(
    context: context,
    child: _AdjustmentsSheet(current: current),
  );
}

class _AdjustmentsSheet extends StatefulWidget {
  const _AdjustmentsSheet({required this.current});

  final Map<String, int> current;

  @override
  State<_AdjustmentsSheet> createState() => _AdjustmentsSheetState();
}

class _AdjustmentsSheetState extends State<_AdjustmentsSheet> {
  late final Map<String, int> _values = <String, int>{...widget.current};

  @override
  Widget build(BuildContext context) {
    final AppStrings s = StringsScope.of(context);
    final bool eastern = false;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        SheetTitle(s.adjustments, subtitle: s.adjustmentsNote),
        Flexible(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            children: <Widget>[
              for (final PrayerKey key in prayerOrder)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  child: Row(
                    children: <Widget>[
                      Expanded(child: Text(key.label(s), style: Brand.body(size: 15))),
                      _Stepper(
                        value: _values[key.storageKey] ?? 0,
                        eastern: eastern,
                        onChanged: (int next) => setState(() {
                          if (next == 0) {
                            _values.remove(key.storageKey);
                          } else {
                            _values[key.storageKey] = next;
                          }
                        }),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(_values),
            child: Text(s.save),
          ),
        ),
      ],
    );
  }
}

class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged, required this.eastern});

  final int value;
  final ValueChanged<int> onChanged;
  final bool eastern;

  @override
  Widget build(BuildContext context) {
    final AppStrings strings = StringsScope.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Brand.background,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Brand.border),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          IconButton(
            onPressed: () => onChanged((value - 1).clamp(-30, 30)),
            tooltip: strings.decreaseValue,
            icon: const Icon(Icons.remove, size: 18),
            color: Brand.accent,
            visualDensity: VisualDensity.compact,
          ),
          SizedBox(
            width: 44,
            child: Text(
              toDigits(value > 0 ? '+$value' : '$value', eastern: eastern),
              textAlign: TextAlign.center,
              style: Brand.numbers(size: 14),
            ),
          ),
          IconButton(
            onPressed: () => onChanged((value + 1).clamp(-30, 30)),
            tooltip: strings.increaseValue,
            icon: const Icon(Icons.add, size: 18),
            color: Brand.accent,
            visualDensity: VisualDensity.compact,
          ),
        ],
      ),
    );
  }
}

Future<int?> showDurationPicker(BuildContext context, {required int current, required List<int> options}) {
  return showWateeraSheet<int>(
    context: context,
    child: Builder(
      builder: (BuildContext context) {
        final AppStrings s = StringsScope.of(context);
        return Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SheetTitle(s.defaultDuration),
            for (final int minutes in options)
              ListTile(
                title: Text('${toDigits('$minutes', eastern: false)} ${s.minutesShort}',
                    style: Brand.body(size: 15)),
                trailing: minutes == current
                    ? const Icon(Icons.check_circle, color: Brand.accent, size: 20)
                    : null,
                onTap: () => Navigator.of(context).pop(minutes),
              ),
            const SizedBox(height: 12),
          ],
        );
      },
    ),
  );
}
