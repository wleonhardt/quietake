import 'package:material_ui/material_ui.dart';

import '../keys.dart';
import '../l10n/l10n.dart';
import '../privacy/privacy_controller.dart';
import '../privacy/privacy_scope.dart';
import '../vault/backup_passphrase.dart';
import '../vault/vault.dart';
import 'item.dart';
import 'redact_screen.dart';
import 'share_media.dart';

Future<void> showShareCopies(
  BuildContext context,
  Vault vault,
  List<VaultItem> selected, {
  required Rect origin,
}) => showDialog<void>(
  context: context,
  builder: (_) => _ShareDialog(
    vault: vault,
    items: List.unmodifiable(selected),
    origin: origin,
  ),
);

class _ShareDialog extends StatefulWidget {
  const _ShareDialog({
    required this.vault,
    required this.items,
    required this.origin,
  });
  final Vault vault;
  final List<VaultItem> items;
  final Rect origin;
  @override
  State<_ShareDialog> createState() => _ShareDialogState();
}

class _ShareDialogState extends State<_ShareDialog> {
  bool _busy = false;
  bool _cancelled = false;
  int _prepared = 0;
  bool _stripLocation = true;
  bool _encrypted = false;

  /// Areas to hide per photo, keyed by capture name (decision 024).
  Map<String, List<Rect>> _regions = {};
  String Function(AppLocalizations)? _error;
  PrivacyController? _privacy;

  void _onPrivacy() {
    if (!_privacy!.enabled) _cancelled = true;
  }

  @override
  void dispose() {
    _cancelled = true;
    _privacy?.removeListener(_onPrivacy);
    super.dispose();
  }

  bool get _active =>
      mounted &&
      !_cancelled &&
      TickerMode.valuesOf(context).enabled &&
      ModalRoute.of(context)!.isCurrent &&
      (WidgetsBinding.instance.lifecycleState == null ||
          WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed);

  List<VaultItem> get _photos => [
    for (final item in widget.items)
      if (!item.isVideo) item,
  ];

  bool get _canRedact => _photos.isNotEmpty;

  int get _areaCount =>
      _regions.values.fold(0, (sum, areas) => sum + areas.length);

  /// Opens one editor page per photo, in order. Backing out of a page stops
  /// there and keeps the choices already made.
  Future<void> _redact() async {
    setState(() => _error = null);
    try {
      for (final item in _photos) {
        final bytes = await widget.vault.readAll(item.file);
        if (!mounted) return;
        final chosen = await Navigator.push<List<Rect>>(
          context,
          MaterialPageRoute(
            builder: (_) => RedactScreen(
              bytes: bytes,
              initial: _regions[item.name] ?? const [],
            ),
          ),
        );
        if (chosen == null || !mounted) return;
        setState(() {
          _regions = {..._regions, if (chosen.isNotEmpty) item.name: chosen}
            ..removeWhere((name, _) => name == item.name && chosen.isEmpty);
        });
      }
    } catch (_) {
      if (mounted) setState(() => _error = (l10n) => l10n.shareFailed);
    }
  }

  /// Shows a fresh passphrase once; null when the person backs out.
  Future<String?> _askPassphrase() async {
    final phrase = await BackupPassphrase.generate(widget.vault.crypto.sodium);
    if (!mounted) return null;
    final go = await showDialog<bool>(
      context: context,
      barrierDismissible: false,
      builder: (context) => AlertDialog(
        scrollable: true,
        title: Text(context.l10n.sharePassphraseTitle),
        content: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            SelectableText(
              phrase,
              key: Keys.sharePassphrase,
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Text(context.l10n.sharePassphraseBody),
          ],
        ),
        actions: [
          TextButton(
            key: Keys.sharePassphraseCancel,
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.l10n.cancel),
          ),
          FilledButton(
            key: Keys.sharePassphraseContinue,
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.l10n.sharePassphraseContinue),
          ),
        ],
      ),
    );
    return go == true ? phrase : null;
  }

  Future<void> _share() async {
    String? phrase;
    if (_encrypted) {
      try {
        phrase = await _askPassphrase();
      } catch (_) {
        if (mounted) setState(() => _error = (l10n) => l10n.shareFailed);
        return;
      }
      if (phrase == null) return;
    }
    if (!mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    final privacy = PrivacyScope.maybeOf(context);
    if (privacy?.enabled == true && _privacy == null) {
      _privacy = privacy!..addListener(_onPrivacy);
    }
    try {
      await shareMediaCopies(
        widget.vault,
        widget.items,
        origin: widget.origin,
        stripLocation: _stripLocation,
        passphrase: phrase,
        redactions: _regions,
        isActive: () => _active,
        onProgress: (prepared, _) {
          if (mounted) setState(() => _prepared = prepared);
        },
      );
      if (mounted && ModalRoute.of(context)!.isCurrent) Navigator.pop(context);
    } on SharePreparationException catch (error) {
      if (!_active) return;
      final item = error.item;
      final title = item == null
          ? ''
          : widget.vault.catalog.details(item.name).title;
      setState(
        () => _error = (_) => item == null
            ? error.message
            : '${title.isEmpty ? item.name : title}: ${error.message}',
      );
    } catch (_) {
      if (_active) {
        setState(() => _error = (l10n) => l10n.shareFailed);
      }
    } finally {
      if (_cancelled && mounted && ModalRoute.of(context)!.isCurrent) {
        Navigator.pop(context);
      }
      if (mounted) setState(() => _busy = false);
    }
  }

  String _redactLabel(AppLocalizations l10n) {
    if (_photos.length == 1) {
      return _regions.isEmpty
          ? l10n.shareRedactButton
          : l10n.shareRedactEdit(_areaCount);
    }
    return _regions.isEmpty
        ? l10n.shareRedactButtonMany
        : l10n.shareRedactEditMany(_areaCount, _regions.length);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return AlertDialog(
      key: Keys.shareDialog,
      scrollable: true,
      title: Text(
        widget.items.length == 1
            ? l10n.shareTitleOne
            : l10n.shareTitleMany(widget.items.length),
      ),
      content: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.shareWarning),
          if (_canRedact)
            OutlinedButton(
              key: Keys.shareRedact,
              onPressed: _busy ? null : _redact,
              child: Text(_redactLabel(l10n)),
            ),
          if (_regions.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                _photos.length == 1
                    ? l10n.shareRedactNote
                    : l10n.shareRedactNoteMany,
              ),
            ),
          if (_regions.length < _photos.length || _photos.isEmpty)
            CheckboxListTile(
              key: Keys.shareStripLocation,
              contentPadding: EdgeInsets.zero,
              value: _stripLocation,
              onChanged: _busy
                  ? null
                  : (value) => setState(() => _stripLocation = value ?? true),
              title: Text(l10n.shareStripTitle),
              subtitle: Text(
                _stripLocation ? l10n.shareStripOn : l10n.shareStripOff,
              ),
            ),
          CheckboxListTile(
            key: Keys.shareEncrypted,
            contentPadding: EdgeInsets.zero,
            value: _encrypted,
            onChanged: _busy
                ? null
                : (value) => setState(() => _encrypted = value ?? false),
            title: Text(l10n.shareEncryptedTitle),
            subtitle: Text(l10n.shareEncryptedBody),
          ),
          if (widget.items.length > 1)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                l10n.shareLimits(
                  maxShareItems,
                  maxShareBatchBytes ~/ (1024 * 1024),
                ),
              ),
            ),
          if (_busy) ...[
            const SizedBox(height: 16),
            const LinearProgressIndicator(),
            Text(
              l10n.shareProgress(_prepared, widget.items.length),
              key: Keys.shareProgress,
            ),
          ],
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!(l10n), key: Keys.shareError),
            ),
        ],
      ),
      actions: [
        TextButton(
          key: Keys.shareCancel,
          onPressed: () {
            _cancelled = true;
            Navigator.pop(context);
          },
          child: Text(l10n.cancel),
        ),
        FilledButton(
          key: Keys.shareConfirm,
          onPressed: _busy ? null : _share,
          child: Text(l10n.shareChooseApp),
        ),
      ],
    );
  }
}
