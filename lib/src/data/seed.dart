import 'models.dart';
import 'repository.dart';

/// A step of an example board: words, a bundled symbol id and an optional
/// timer in minutes.
typedef _Seed = (String label, String symbol, int? minutes);

const _morning = <_Seed>[
  ('Acordar', 'mulberry/wake_up', null),
  ('Banheiro', 'mulberry/toilet', null),
  ('Lavar as mãos', 'mulberry/wash_hands', null),
  ('Vestir a roupa', 'mulberry/get_dressed', null),
  ('Café da manhã', 'mulberry/breakfast', null),
  ('Escovar os dentes', 'mulberry/brush_teeth', 2),
  ('Tênis', 'mulberry/shoes', null),
  ('Mochila', 'mulberry/school_bag', null),
  ('Ônibus da escola', 'mulberry/school_bus', null),
];

const _afterSchool = <_Seed>[
  ('Lanche', 'mulberry/snack', null),
  ('Brincar', 'mulberry/play', 20),
  ('Guardar os brinquedos', 'mulberry/tidy_up', 5),
  ('Jantar', 'mulberry/dinner', null),
];

const _bedtime = <_Seed>[
  ('Banho', 'mulberry/bath', null),
  ('Pijama', 'mulberry/pyjamas', null),
  ('Escovar os dentes', 'mulberry/brush_teeth', 2),
  ('História', 'mulberry/bedtime_story', 10),
  ('Dormir', 'mulberry/sleep', null),
];

const _firstThen = <_Seed>[
  ('Lição de casa', 'mulberry/homework', 15),
  ('Tablet', 'openmoji/tablet', null),
];

/// Creates a few example boards on first launch so the app is useful (and
/// self-explanatory) straight away. Returns the id of the board to show first.
Future<String?> seedExampleBoards(
  DaystepsRepository repo, {
  required bool Function(String symbolId) symbolExists,
}) async {
  List<StepDraft> drafts(List<_Seed> seeds) => [
    for (final (label, symbol, minutes) in seeds)
      StepDraft(
        label: label,
        picture: symbolExists(symbol) ? SymbolPicture(symbol) : null,
        duration: minutes == null ? null : Duration(minutes: minutes),
      ),
  ];

  // Created in reverse: new boards go to the top of the list.
  await repo.createBoard(
    title: 'Lição de casa, depois tablet',
    kind: BoardKind.firstThen,
    steps: drafts(_firstThen),
  );
  await repo.createBoard(
    title: 'Hora de dormir',
    kind: BoardKind.schedule,
    steps: drafts(_bedtime),
  );
  await repo.createBoard(
    title: 'Depois da escola',
    kind: BoardKind.schedule,
    steps: drafts(_afterSchool),
  );
  final morning = await repo.createBoard(
    title: 'Manhã',
    kind: BoardKind.schedule,
    steps: drafts(_morning),
  );
  return morning;
}
