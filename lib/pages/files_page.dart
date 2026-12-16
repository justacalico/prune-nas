import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../api/models.dart';
import '../generated/l10n/app_localizations.dart';
import '../prune_controller.dart';
import '../theme.dart';
import '../widgets/operation_dialog.dart';
import '../widgets/page_scaffold.dart';

class FilesPage extends StatelessWidget {
  const FilesPage({super.key});

  Future<void> downloadFromUrl(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final values = await showOperationDialog(
      context: context,
      title: l10n.downloadFromUrl,
      fields: [
        OperationField('url', l10n.url),
        OperationField(
          'path',
          l10n.path,
          initialValue: context.read<PruneController>().currentPath,
        ),
      ],
    );
    if (values != null && context.mounted) {
      await context.read<PruneController>().runOperation(
        context,
        'files',
        'download-url',
        values,
      );
    }
  }

  Future<void> createFolder(BuildContext context) async {
    final l10n = AppLocalizations.of(context)!;
    final controller = context.read<PruneController>();
    final values = await showOperationDialog(
      context: context,
      title: l10n.newFolder,
      fields: [OperationField('name', l10n.name)],
    );
    final name = values?['name']?.trim() ?? '';
    if (name.isNotEmpty && context.mounted) {
      await controller.runOperation(context, 'files', 'mkdir', {
        'path': '${controller.currentPath}/$name',
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final state = context.watch<PruneController>();
    return PageScaffold(
      title: l10n.navFiles,
      subtitle: state.currentPath,
      onRefresh: () => state.refreshFiles(),
      actions: [
        OutlinedButton.icon(
          onPressed: state.uploadSelectedFile,
          icon: const Icon(Icons.upload_file_outlined, size: 18),
          label: Text(l10n.uploadFile),
        ),
        const SizedBox(width: 8),
        FilledButton.icon(
          onPressed: () => downloadFromUrl(context),
          icon: const Icon(Icons.link, size: 18),
          label: Text(l10n.downloadFromUrl),
        ),
      ],
      children: [
        Panel(
          padding: EdgeInsets.zero,
          child: Column(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  border: Border(
                    bottom: BorderSide(color: Theme.of(context).dividerColor),
                  ),
                ),
                child: Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        l10n.name,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.size,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        l10n.modified,
                        style: const TextStyle(fontWeight: FontWeight.w700),
                      ),
                    ),
                    if (state.advancedMode)
                      Expanded(
                        child: Text(
                          l10n.permissions,
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    const SizedBox(width: 96),
                  ],
                ),
              ),
              if (state.filesLoading)
                const Padding(
                  padding: EdgeInsets.all(32),
                  child: CircularProgressIndicator(),
                )
              else
                for (final file in state.files)
                  FileRow(file: file, advanced: state.advancedMode),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          children: [
            OutlinedButton.icon(
              onPressed: () => createFolder(context),
              icon: const Icon(Icons.create_new_folder_outlined, size: 18),
              label: Text(l10n.newFolder),
            ),
          ],
        ),
      ],
    );
  }
}

class FileRow extends StatelessWidget {
  final FileEntry file;
  final bool advanced;

  const FileRow({super.key, required this.file, required this.advanced});

  @override
  Widget build(BuildContext context) {
    final state = context.read<PruneController>();
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: file.isDirectory ? () => state.refreshFiles(file.path) : null,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          child: Row(
            children: [
              Icon(
                file.isDirectory
                    ? Icons.folder_outlined
                    : Icons.insert_drive_file_outlined,
                color: file.isDirectory
                    ? PruneTheme.accent
                    : Theme.of(context).colorScheme.onSurface
                          .withValues(alpha: 0.6),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 4,
                child: Text(file.name, overflow: TextOverflow.ellipsis),
              ),
              Expanded(
                child: Text(file.isDirectory ? '-' : formatBytes(file.size)),
              ),
              Expanded(
                child: Text(file.modified, overflow: TextOverflow.ellipsis),
              ),
              if (advanced) Expanded(child: Text(file.permissions)),
              SizedBox(
                width: 96,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    IconButton(
                      onPressed: () => state.downloadFile(file.path),
                      icon: const Icon(Icons.download_outlined, size: 18),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
