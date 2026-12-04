import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../core/theme/app_spacing.dart';
import '../../core/theme/app_text_styles.dart';
import '../../core/theme/colors.dart';
import '../../shared/widgets/widgets.dart';

/// Displays an offline bundled legal document (`assets/legal/*.md`) with an
/// optional "Open online version" button when a non-placeholder URL is set.
class LegalDocumentModal extends StatefulWidget {
  const LegalDocumentModal({
    super.key,
    required this.title,
    required this.assetPath,
    required this.urlConfigKey,
    this.onlineUrlOverride,
  });

  final String title;
  final String assetPath;
  final String urlConfigKey;
  final String? onlineUrlOverride;

  static bool isValidOnlineUrl(String? raw) {
    if (raw == null) return false;
    final trimmed = raw.trim();
    if (trimmed.isEmpty || trimmed.contains('{{') || trimmed.contains('}}')) {
      return false;
    }
    final uri = Uri.tryParse(trimmed);
    return uri != null &&
        (uri.scheme == 'https' || uri.scheme == 'http') &&
        uri.host.isNotEmpty;
  }

  @override
  State<LegalDocumentModal> createState() => _LegalDocumentModalState();
}

class _LegalDocumentModalState extends State<LegalDocumentModal> {
  String? _markdown;
  String? _onlineUrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final md = await rootBundle.loadString(widget.assetPath);
      var url = widget.onlineUrlOverride;
      if (url == null) {
        final cfgRaw = await rootBundle.loadString(
          'assets/legal/legal_config.json',
        );
        final cfg = jsonDecode(cfgRaw) as Map<String, dynamic>;
        url = cfg[widget.urlConfigKey] as String?;
      }
      if (!mounted) return;
      setState(() {
        _markdown = md;
        _onlineUrl = LegalDocumentModal.isValidOnlineUrl(url)
            ? url!.trim()
            : null;
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _markdown = 'Unable to load ${widget.title}.';
        _loading = false;
      });
    }
  }

  Future<void> _openOnline() async {
    final raw = _onlineUrl;
    if (raw == null) return;
    final uri = Uri.tryParse(raw);
    if (uri == null) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final maxH = MediaQuery.sizeOf(context).height * 0.56;

    return ModalContainer(
      onDismiss: () => Navigator.of(context).pop(),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.title,
            style: AppTextStyles.headlineSm.copyWith(color: c.onCard),
          ),
          const SizedBox(height: AppSpacing.sm),
          ConstrainedBox(
            constraints: BoxConstraints(maxHeight: maxH),
            child: _loading
                ? const Center(
                    child: Padding(
                      padding: EdgeInsets.all(AppSpacing.lg),
                      child: CircularProgressIndicator(),
                    ),
                  )
                : SingleChildScrollView(
                    child: _SimpleLegalMarkdown(text: _markdown ?? ''),
                  ),
          ),
          if (_onlineUrl != null) ...[
            const SizedBox(height: AppSpacing.md),
            SecondaryButton(
              label: 'Open online version',
              onPressed: _openOnline,
            ),
          ],
          const SizedBox(height: AppSpacing.sm),
          PrimaryButton(
            label: 'Close',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      ),
    );
  }
}

class _SimpleLegalMarkdown extends StatelessWidget {
  const _SimpleLegalMarkdown({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = context.twistColors;
    final lines = text.replaceAll('\r\n', '\n').split('\n');
    final widgets = <Widget>[];

    for (final raw in lines) {
      final line = raw.trim();
      if (line.isEmpty) {
        widgets.add(const SizedBox(height: 6));
        continue;
      }
      if (line.startsWith('# ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              line.substring(2).trim(),
              style: AppTextStyles.titleMd.copyWith(
                color: c.onCard,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        );
      } else if (line.startsWith('## ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(top: 10, bottom: 4),
            child: Text(
              line.substring(3).trim(),
              style: AppTextStyles.bodyMd.copyWith(
                color: c.primary,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      } else if (line.startsWith('- ')) {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(left: 8, bottom: 4),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '• ',
                  style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                ),
                Expanded(
                  child: Text(
                    _stripFormatting(line.substring(2).trim()),
                    style: AppTextStyles.bodyMd.copyWith(color: c.muted),
                  ),
                ),
              ],
            ),
          ),
        );
      } else {
        widgets.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(
              _stripFormatting(line),
              style: AppTextStyles.bodyMd.copyWith(color: c.muted),
            ),
          ),
        );
      }
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: widgets,
    );
  }

  String _stripFormatting(String input) {
    return input.replaceAll('**', '').replaceAll('`', '');
  }
}
