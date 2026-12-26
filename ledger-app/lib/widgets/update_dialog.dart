import 'package:material_ui/material_ui.dart';

import '../services/update_service.dart';
import '../theme/app_theme.dart';
import '../utils/formatters.dart';

class UpdateDialog extends StatefulWidget {
  const UpdateDialog({
    super.key,
    required this.update,
    required this.updateService,
  });

  final RemoteUpdateInfo update;
  final UpdateService updateService;

  static Future<void> show(
    BuildContext context, {
    required RemoteUpdateInfo update,
    UpdateService? updateService,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (_) => UpdateDialog(
        update: update,
        updateService: updateService ?? UpdateService(),
      ),
    );
  }

  @override
  State<UpdateDialog> createState() => _UpdateDialogState();
}

class _UpdateDialogState extends State<UpdateDialog> {
  bool _downloading = false;
  bool _needsPermission = false;
  int _received = 0;
  int _total = -1;
  String? _downloadedPath;
  String? _error;

  Future<void> _downloadAndInstall() async {
    setState(() {
      _downloading = true;
      _needsPermission = false;
      _error = null;
      _received = 0;
      _total = -1;
    });
    try {
      final path = await widget.updateService.downloadApk(
        widget.update.apkUrl,
        onProgress: (received, total) {
          if (!mounted) return;
          setState(() {
            _received = received;
            _total = total;
          });
        },
      );
      _downloadedPath = path;
      if (!mounted) return;
      setState(() => _downloading = false);
      await _triggerInstall(path);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _downloading = false;
        _error = 'Не удалось загрузить обновление: $e';
      });
    }
  }

  Future<void> _triggerInstall(String path) async {
    try {
      final status = await widget.updateService.installApk(path);
      if (!mounted) return;
      if (status == 'needs_permission') {
        setState(() => _needsPermission = true);
      } else {
        Navigator.of(context).pop();
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'Не удалось запустить установщик: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_total > 0) ? (_received / _total).clamp(0.0, 1.0) : null;
    final progressLabel = _total > 0
        ? 'Загрузка ${formatFileSizeRu(_received)} из ${formatFileSizeRu(_total)}'
        : 'Загрузка ${formatFileSizeRu(_received)}...';

    return AlertDialog(
      title: Row(
        children: [
          const Icon(Icons.system_update_outlined, color: AppColors.brand),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Обновление v${widget.update.versionName}',
              style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.update.changelog.isNotEmpty) ...[
            Text(
              widget.update.changelog,
              style: const TextStyle(fontSize: 13.5, color: AppColors.textPrimary),
            ),
            const SizedBox(height: 12),
          ],
          if (_downloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(4),
              child: LinearProgressIndicator(
                value: progress,
                minHeight: 6,
                color: AppColors.brand,
                backgroundColor: AppColors.brandSoft,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              progressLabel,
              style: tabularStyle(
                const TextStyle(fontSize: 12.5, color: AppColors.textSecondary),
              ),
            ),
          ],
          if (_needsPermission)
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.warningSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Text(
                'Разрешите установку из неизвестных источников для Ledger в открывшемся окне, затем нажмите «Установить» ещё раз.',
                style: TextStyle(fontSize: 12.5, color: Color(0xFF78350F)),
              ),
            ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(fontSize: 12.5, color: AppColors.expense),
            ),
          ],
        ],
      ),
      actions: [
        if (!_downloading)
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Позже'),
          ),
        if (!_downloading)
          FilledButton(
            onPressed: () {
              final existingPath = _downloadedPath;
              if (existingPath != null && _needsPermission) {
                _triggerInstall(existingPath);
              } else {
                _downloadAndInstall();
              }
            },
            child: Text(
              _downloadedPath != null && _needsPermission
                  ? 'Установить'
                  : 'Скачать и установить',
            ),
          ),
      ],
    );
  }
}
