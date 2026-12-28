import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:material_ui/material_ui.dart';

import '../../data/models.dart';
import '../../state/providers.dart';
import '../widgets/qr_code_view.dart';
import '../widgets/visual_timer.dart';
import 'about_screen.dart';
import 'import_flow.dart';
import 'share_sheet.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(currentSettingsProvider);
    final repo = ref.read(repositoryProvider);
    final theme = Theme.of(context);
    Future<void> update(AppSettings Function(AppSettings) change) =>
        repo.updateSettings(change);

    return Scaffold(
      appBar: AppBar(title: const Text('Configurações')),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 720),
          child: ListView(
            padding: const EdgeInsets.only(bottom: 32),
            children: [
              const _Header('Tema'),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Wrap(
                  spacing: 8,
                  children: [
                    for (final (modo, rotulo) in const [
                      (AppThemeMode.automatico, 'Automático'),
                      (AppThemeMode.claro, 'Claro'),
                      (AppThemeMode.escuro, 'Escuro'),
                    ])
                      ChoiceChip(
                        label: Text(rotulo),
                        selected: s.themeMode == modo,
                        onSelected: (_) =>
                            update((x) => x.copyWith(themeMode: modo)),
                      ),
                  ],
                ),
              ),
              const _Header('Tela da criança'),
              SwitchListTile(
                secondary: const Icon(Icons.record_voice_over_outlined),
                title: const Text('Falar as palavras em voz alta'),
                subtitle: const Text(
                  'Usa a voz do próprio aparelho. Toque em um cartão para ouvir.',
                ),
                value: s.speechEnabled,
                onChanged: (v) => update((x) => x.copyWith(speechEnabled: v)),
              ),
              ListTile(
                leading: const Icon(Icons.speed_rounded),
                title: const Text('Velocidade da voz'),
                subtitle: Slider(
                  value: s.speechRate,
                  min: 0.1,
                  max: 1.0,
                  divisions: 18,
                  label: s.speechRate < 0.4
                      ? 'Lenta'
                      : (s.speechRate > 0.6 ? 'Rápida' : 'Normal'),
                  onChanged: s.speechEnabled
                      ? (v) => update((x) => x.copyWith(speechRate: v))
                      : null,
                ),
                trailing: IconButton(
                  tooltip: 'Testar a voz',
                  icon: const Icon(Icons.play_circle_outline_rounded),
                  onPressed: () => ref
                      .read(speakerProvider)
                      .preview('Primeiro escovar os dentes, depois a história.'),
                ),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.text_fields_rounded),
                title: const Text('Mostrar as palavras embaixo das figuras'),
                value: s.showLabels,
                onChanged: (v) => update((x) => x.copyWith(showLabels: v)),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.motion_photos_off_outlined),
                title: const Text('Movimento calmo'),
                subtitle: const Text(
                  'Transições suaves em vez de comemorações agitadas.',
                ),
                value: s.calmMotion,
                onChanged: (v) => update((x) => x.copyWith(calmMotion: v)),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.wb_twilight_rounded),
                title: const Text('Recomeçar toda manhã'),
                subtitle: const Text(
                  'Os quadros voltam ao primeiro passo em um novo dia.',
                ),
                value: s.resetDaily,
                onChanged: (v) => update((x) => x.copyWith(resetDaily: v)),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.child_care_rounded),
                title: const Text('Abrir direto na tela da criança'),
                subtitle: const Text(
                  'Para um aparelho que é da sua criança: abre no último quadro que você mostrou. '
                  'Segure o cadeado no canto para voltar para cá.',
                ),
                value: s.openInChildMode,
                onChanged: (v) => update((x) => x.copyWith(openInChildMode: v)),
              ),
              const _Header('Temporizador visual'),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Row(
                  children: [
                    for (final style in TimerStyle.values)
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 4),
                          child: _TimerStyleOption(
                            style: style,
                            color: Color(s.timerColor),
                            selected: s.timerStyle == style,
                            onTap: () =>
                                update((x) => x.copyWith(timerStyle: style)),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                child: Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final c in timerColorChoices)
                      Semantics(
                        button: true,
                        selected: s.timerColor == c,
                        label: 'Cor do temporizador',
                        child: InkWell(
                          customBorder: const CircleBorder(),
                          onTap: () => update((x) => x.copyWith(timerColor: c)),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Color(c),
                              shape: BoxShape.circle,
                              border: Border.all(
                                color: s.timerColor == c
                                    ? theme.colorScheme.onSurface
                                    : Colors.transparent,
                                width: 3,
                              ),
                            ),
                            child: s.timerColor == c
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                  )
                                : null,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              SwitchListTile(
                secondary: const Icon(Icons.pin_outlined),
                title: const Text('Mostrar os minutos restantes em números'),
                subtitle: const Text(
                  'Desligado por padrão — o disco que encolhe é mais fácil de ler.',
                ),
                value: s.showTimeLeft,
                onChanged: (v) => update((x) => x.copyWith(showTimeLeft: v)),
              ),
              const _Header('Seus quadros'),
              ListTile(
                leading: const Icon(Icons.backup_outlined),
                title: const Text('Fazer backup de todos os quadros'),
                subtitle: const Text(
                  'Salva um arquivo .daysteps com todos os quadros e fotos.',
                ),
                onTap: () async {
                  final boards = await repo.getBoards();
                  if (!context.mounted) return;
                  await saveBoardsToFile(
                    context,
                    ref,
                    [for (final b in boards) b.id],
                    'agora-e-depois-backup-${DateTime.now().toIso8601String().substring(0, 10)}',
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.download_rounded),
                title: const Text('Importar ou restaurar'),
                subtitle: const Text('De um arquivo, código QR ou link.'),
                onTap: () => showImportSheet(context, ref),
              ),
              const _Header('Apoiar'),
              ListTile(
                leading: const Text('❤️', style: TextStyle(fontSize: 24)),
                title: const Text('Apoiar o app ❤️'),
                subtitle: const Text(
                  'Doe R\$ 5, R\$ 10, R\$ 15 ou outro valor na campanha única '
                  'da Império Digital para manter os apps grátis '
                  'para todas as famílias. Império Digital 👑',
                ),
                trailing: const Icon(Icons.open_in_new_rounded),
                onTap: () => launchUrl(
                  Uri.parse('https://www.doativa.com/ajude-a-manter-o-orcamento-rapido-gratis-para-autonomos'),
                  mode: LaunchMode.externalApplication,
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                child: Row(
                  children: [
                    QrCodeView(
                      data:
                          'https://www.doativa.com/ajude-a-manter-o-orcamento-rapido-gratis-para-autonomos',
                      size: 112,
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'Aponte a câmera de outro celular para este '
                        'código QR e doe R\$ 5, R\$ 10, R\$ 15 ou '
                        'outro valor. Doar nunca trava nenhuma função, '
                        'e nada de doação aparece na tela da criança.',
                      ),
                    ),
                  ],
                ),
              ),
              const _Header('Sobre'),
              ListTile(
                leading: const Icon(Icons.info_outline_rounded),
                title: const Text('Sobre o Rotina Visual: Agora e Depois'),
                subtitle: const Text(
                  'Versão, privacidade, créditos das figuras e licenças',
                ),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(builder: (_) => const AboutScreen()),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
      child: Text(
        text,
        style: theme.textTheme.titleSmall?.copyWith(
          color: theme.colorScheme.primary,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

class _TimerStyleOption extends StatelessWidget {
  const _TimerStyleOption({
    required this.style,
    required this.color,
    required this.selected,
    required this.onTap,
  });

  final TimerStyle style;
  final Color color;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Semantics(
      button: true,
      selected: selected,
      child: Material(
        color: selected ? scheme.primaryContainer : scheme.surfaceContainerLow,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                SizedBox.square(
                  dimension: 72,
                  child: CustomPaint(
                    painter: TimerDiscPainter(
                      fraction: 0.6,
                      color: color,
                      style: style,
                    ),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  style == TimerStyle.pie ? 'Disco que gira' : 'Disco que encolhe',
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
