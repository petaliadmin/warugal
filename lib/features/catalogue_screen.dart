import 'package:flutter/widgets.dart';

import '../core/router/navigation.dart';
import '../core/router/routes.dart';
import '../core/widgets/choice_tile.dart';
import '../core/widgets/pages.dart';

/// Liste de tous les écrans, pour la recette. Absente des versions publiées.
void openCatalogue(BuildContext context) => Navigator.of(context).push(
  PageRouteBuilder<void>(
    pageBuilder: (context, _, _) => DetailPage(
      title: 'Écrans',
      body: [
        for (final route in Routes.all)
          ChoiceTile(route.substring(1), onTap: () => context.push(route)),
      ],
    ),
  ),
);
