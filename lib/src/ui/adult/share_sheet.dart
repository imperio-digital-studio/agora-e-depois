import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:share_plus/share_plus.dart';

import '../../data/models.dart';
import '../../share/board_codec.dart';
import '../../share/transfer.dart';
import '../../state/providers.dart';
import '../widgets/qr_code_view.dart';
import 'navigation.dart';

/// Share one board with another device: as a file, or as a QR code.
Future<void> showShareSheet(BuildContext context, WidgetRef ref, Board board) {
  return showModalBottomSheet<void>(
    context: context,
    builder: (_) => _ShareSheet(board: board),
  );
}

class _ShareSheet extends ConsumerWidget {
  const _ShareSheet({required this.board});

  final Board board;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
              child: Text(
                'Compartilhar “${board.title}”',
                style: theme.textTheme.titleLarge,
              ),
            ),
            ListTile(
              leading: const Icon(Icons.qr_code_2_rounded),
              title: const Text('Mostrar um código QR'),
              subtitle: const Text(
                'Escaneie com o outro aparelho. As fotos não vão junto.',
              ),
              onTap: () {
                Navigator.pop(context);
                showQrDialog(context, board);
              },
            ),
            ListTile(
              leading: const Icon(Icons.send_rounded),
              title: const Text('Enviar como arquivo'),
              subtitle: const Text(
                'E-mail, mensagens, Drive… Inclui suas fotos.',
              ),
              onTap: () async {
                Navigator.pop(context);
                await shareBoardsAsFile(context, ref, [board.id], board.title);
              },
            ),
            ListTile(
              leading: const Icon(Icons.save_alt_rounded),
              title: const Text('Salvar arquivo neste aparelho'),
              subtitle: const Text(
                'Um arquivo .daysteps para abrir em outro aparelho.',
              ),
              onTap: () async {
                Navigator.pop(context);
                await saveBoardsToFile(context, ref, [board.id], board.title);
              },
            ),
          ],
        ),
      ),
    );
  }
}

Future<Uint8List> _encode(WidgetRef ref, List<String> boardIds) async {
  final package = await ref.read(transferProvider).export(boardIds);
  String? version;
  try {
    version = (await PackageInfo.fromPlatform()).version;
  } catch (_) {}
  return BoardCodec.encodeFile(package, appVersion: version);
}

/// Opens the system share sheet with a `.daysteps` file.
Future<void> shareBoardsAsFile(
  BuildContext context,
  WidgetRef ref,
  List<String> boardIds,
  String name,
) async {
  final bytes = await _encode(ref, boardIds);
  final fileName = BoardCodec.fileNameFor(name);
  try {
    await SharePlus.instance.share(
      ShareParams(
        files: [
          XFile.fromData(bytes, mimeType: BoardCodec.mimeType, name: fileName),
        ],
        fileNameOverrides: [fileName],
        subject: 'Rotina Visual: Agora e Depois: $name',
        downloadFallbackEnabled: true,
      ),
    );
  } catch (e) {
    if (context.mounted) showMessage(context, 'Não foi possível compartilhar o arquivo.');
  }
}

/// Saves a `.daysteps` file with the platform's save dialog (or a download
/// on the web).
Future<void> saveBoardsToFile(
  BuildContext context,
  WidgetRef ref,
  List<String> boardIds,
  String name,
) async {
  final bytes = await _encode(ref, boardIds);
  try {
    final uri = await FilePicker.saveFile(
      fileName: BoardCodec.fileNameFor(name),
      bytes: bytes,
      mimeType: BoardCodec.mimeType,
      dialogTitle: 'Salvar quadro',
    );
    if (uri != null && context.mounted && !kIsWeb) {
      showMessage(context, 'Salvo.');
    }
  } catch (e) {
    if (context.mounted) showMessage(context, 'Não foi possível salvar o arquivo.');
  }
}

/// Shows a board as a QR code (a link to the Daysteps web app, so any phone
/// camera can open it).
Future<void> showQrDialog(BuildContext context, Board board) {
  final link = BoardCodec.encodeLink(BoardTransfer.toShared(board));
  final tooLong = link.length > BoardCodec.maxQrLength;
  final hasPhotos = board.steps.any((s) => s.picture is StoredPicture);
  return showDialog<void>(
    context: context,
    builder: (context) {
      final theme = Theme.of(context);
      return AlertDialog(
        title: Text(board.title),
        content: SizedBox(
          width: 320,
          child: tooLong
              ? const Text(
                  'Este quadro é grande demais para um código QR. Envie como arquivo.',
                )
              : Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    QrCodeView(data: link, size: 280),
                    const SizedBox(height: 12),
                    Text(
                      'No Rotina Visual: Agora e Depois do outro aparelho, toque em Importar → Escanear código QR. '
                      'Ou escaneie com qualquer câmera para abrir no aplicativo da internet.',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium,
                    ),
                    if (hasPhotos)
                      Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Text(
                          'As fotos não cabem no código QR: esses cartões vão mostrar só as palavras. Envie como arquivo para incluir as fotos.',
                          textAlign: TextAlign.center,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.error,
                          ),
                        ),
                      ),
                  ],
                ),
        ),
        actions: [
          if (!tooLong)
            TextButton.icon(
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: link));
                if (context.mounted) showMessage(context, 'Link copiado.');
              },
              icon: const Icon(Icons.link_rounded),
              label: const Text('Copiar link'),
            ),
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Pronto'),
          ),
        ],
      );
    },
  );
}
