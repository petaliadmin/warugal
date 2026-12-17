import 'package:flutter/widgets.dart';

import '../../core/painting/app_icon.dart';
import '../../core/router/navigation.dart';
import '../../core/router/routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/widgets/app_label.dart';
import '../../core/widgets/big_field.dart';
import '../../core/widgets/headline.dart';
import '../../core/widgets/pages.dart';
import '../../core/widgets/tappable.dart';
import '../../domain/phone/country.dart';
import '../../domain/phone/phone_number.dart';
import '../../state/app_scope.dart';
import 'phone_screen.dart';

/// Choix du pays : les plus courants d'abord, puis tous, avec recherche.
class CountryScreen extends StatefulWidget {
  const CountryScreen({super.key});

  @override
  State<CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState extends State<CountryScreen> {
  String _query = '';

  void _choose(Country country) {
    context.app.account.setCountry(country);
    context.back(fallback: Routes.phone);
  }

  @override
  Widget build(BuildContext context) {
    final s = context.s;
    final app = context.app;
    final found = searchCountries(_query, app.session.language);
    Widget title(String text) => Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 4),
      child: AppLabel.muted(text, weight: FontWeight.w600),
    );
    Widget row(Country country) => _CountryRow(
      country: country,
      name: country.name(app.session.language),
      selected: country == app.account.country,
      onTap: () => _choose(country),
    );
    final rows = <Widget Function()>[
      if (_query.trim().isEmpty) ...[
        () => title(s.oftenChosen),
        for (final country in suggestedCountries) () => row(country),
        () => title(s.allCountriesLabel),
      ],
      if (found.isEmpty)
        () => Padding(
          padding: const EdgeInsets.only(top: 12),
          child: AppLabel.muted(s.noCountryFound, liveRegion: true),
        ),
      for (final country in found) () => row(country),
    ];
    final insets = MediaQuery.paddingOf(context);
    return AppPage(
      child: Padding(
        padding: EdgeInsets.only(
          top: 16 + insets.top,
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.only(left: 12),
              child: Align(
                alignment: Alignment.centerLeft,
                child: BackAction(),
              ),
            ),
            const SizedBox(height: 12),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Headline(s.chooseCountry),
                  const SizedBox(height: 16),
                  BigField(
                    label: s.searchCountry,
                    hint: 'Sénégal, 221…',
                    height: 60,
                    fontSize: 20,
                    onChanged: (text) => setState(() => _query = text),
                  ),
                  const SizedBox(height: 8),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: EdgeInsets.fromLTRB(24, 0, 24, 24 + insets.bottom),
                itemCount: rows.length,
                itemBuilder: (_, index) => rows[index](),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CountryRow extends StatelessWidget {
  const _CountryRow({
    required this.country,
    required this.name,
    required this.selected,
    required this.onTap,
  });

  final Country country;
  final String name;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Tappable(
    onTap: onTap,
    selected: selected,
    child: Container(
      constraints: const BoxConstraints(minHeight: 60),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: selected ? AppColors.saffron : null,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        children: [
          CountryFlag(country),
          const SizedBox(width: 14),
          Expanded(child: AppLabel(name, size: 18, weight: FontWeight.w600)),
          const SizedBox(width: 12),
          AppLabel('+${country.dialCode}', size: 18),
          if (selected) ...[
            const SizedBox(width: 10),
            const AppIcon(WarugalIcons.check, size: 22),
          ],
        ],
      ),
    ),
  );
}
