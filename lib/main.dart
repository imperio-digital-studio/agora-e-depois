import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'src/app.dart';
import 'src/data/database.dart';
import 'src/data/repository.dart';
import 'src/data/seed.dart';
import 'src/share/board_codec.dart';
import 'src/state/providers.dart';
import 'src/symbols/symbol_catalog.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // Acessibilidade sempre ligada: leitores de tela e testes enxergam os textos.
  SemanticsBinding.instance.ensureSemantics();
  _registerLicenses();

  final repository = DaystepsRepository(AppDatabase.open());
  final catalog = await SymbolCatalog.load();

  var settings = await repository.getSettings();
  if (!settings.seeded) {
    final first = await seedExampleBoards(
      repository,
      symbolExists: catalog.contains,
    );
    settings = settings.copyWith(seeded: true, activeBoardId: first);
    await repository.saveSettings(settings);
  }

  // A board shared as a link: https://…/Daysteps/#import=DS1.…
  String? importLink;
  if (kIsWeb && BoardCodec.looksLikeQr(Uri.base.fragment)) {
    importLink = Uri.base.toString();
    // Tidy the address bar so a reload doesn't import twice.
    unawaited(
      SystemNavigator.routeInformationUpdated(
        uri: Uri(path: '/'),
        replace: true,
      ),
    );
  }

  final activeBoard = settings.activeBoardId;
  final openChild =
      settings.openInChildMode &&
      activeBoard != null &&
      (await repository.getBoard(activeBoard))?.isPlayable == true;

  runApp(
    ProviderScope(
      overrides: [
        repositoryProvider.overrideWithValue(repository),
        symbolCatalogProvider.overrideWithValue(catalog),
      ],
      child: DaystepsApp(
        childBoardId: openChild ? activeBoard : null,
        importLink: importLink,
      ),
    ),
  );
}

void _registerLicenses() {
  LicenseRegistry.addLicense(() async* {
    yield const LicenseEntryWithLineBreaks(
      ['Mulberry Symbols'],
      'Os Mulberry Symbols, de Steve Lee, são licenciados sob a Creative Commons '
      'Attribution-ShareAlike 4.0. Veja https://mulberrysymbols.org para detalhes.\n\n'
      'As cópias incluídas no Rotina Visual: Agora e Depois foram otimizadas e renomeadas (modificadas) e '
      'são compartilhadas sob a mesma licença: https://creativecommons.org/licenses/by-sa/4.0/',
    );
    yield const LicenseEntryWithLineBreaks(
      ['OpenMoji'],
      'Todos os emojis foram desenhados pelo OpenMoji, o projeto de emojis e ícones de código aberto. '
      'Licença: CC BY-SA 4.0 (https://creativecommons.org/licenses/by-sa/4.0/).\n\n'
      'As cópias incluídas no Rotina Visual: Agora e Depois foram otimizadas e renomeadas (modificadas) e '
      'são compartilhadas sob a mesma licença.',
    );
    yield const LicenseEntryWithLineBreaks(
      ['ARASAAC (downloads opcionais)'],
      'Autor dos pictogramas: Sergio Palao. Origem: ARASAAC (https://arasaac.org). '
      'Licença: CC BY-NC-SA 4.0 (https://creativecommons.org/licenses/by-nc-sa/4.0/). '
      'Proprietário: Governo de Aragão (Espanha).\n\n'
      'Os pictogramas do ARASAAC não vêm incluídos no Rotina Visual: Agora e Depois. Eles são baixados apenas '
      'quando um adulto escolhe, e não podem ser usados comercialmente.',
    );
    final ofl = await rootBundle.loadString(
      'assets/fonts/AtkinsonHyperlegible-OFL.txt',
    );
    yield LicenseEntryWithLineBreaks(['Atkinson Hyperlegible'], ofl);
  });
}
