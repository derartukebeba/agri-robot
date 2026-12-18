import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../l10n/l10n_extensions.dart';
import '../network/api_exception.dart';
import '../providers.dart';
import '../theme/app_colors.dart';
import 'app_text_field.dart';

class ServerUrlButton extends ConsumerWidget {
  const ServerUrlButton({super.key});

  Future<void> _openDialog(BuildContext context, WidgetRef ref, String currentUrl) async {
    await showDialog<void>(
      context: context,
      builder: (_) => _ServerUrlDialog(initialUrl: currentUrl),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final serverUrl = ref.watch(serverUrlProvider);
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return TextButton.icon(
      onPressed: () => _openDialog(context, ref, serverUrl),
      icon: const Icon(Icons.dns_outlined, size: 18),
      label: Text(
        l10n.serverUrlButton(serverUrl),
        style: textTheme.bodyMedium?.copyWith(
          fontSize: 12,
          color: colors.primary,
        ),
        overflow: TextOverflow.ellipsis,
      ),
    );
  }
}

class _ServerUrlDialog extends ConsumerStatefulWidget {
  const _ServerUrlDialog({required this.initialUrl});

  final String initialUrl;

  @override
  ConsumerState<_ServerUrlDialog> createState() => _ServerUrlDialogState();
}

class _ServerUrlDialogState extends ConsumerState<_ServerUrlDialog> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _controller;
  bool _testing = false;
  bool? _testOk;
  String? _testMessage;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialUrl);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validateUrl(String? value, BuildContext context) {
    final text = value?.trim() ?? '';
    final uri = Uri.tryParse(text);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https') || uri.host.isEmpty) {
      return context.l10n.serverUrlInvalid;
    }
    return null;
  }

  Future<void> _testConnection() async {
    if (_testing || !(_formKey.currentState?.validate() ?? false)) return;
    final l10n = context.l10n;
    setState(() {
      _testing = true;
      _testOk = null;
      _testMessage = null;
    });
    try {
      final ok = await ref.read(apiProvider).checkHealth(_controller.text.trim());
      if (!mounted) return;
      setState(() {
        _testOk = ok;
        _testMessage = ok ? l10n.serverConnected : l10n.serverUnexpectedResponse;
      });
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _testOk = false;
        _testMessage = e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    await ref.read(serverUrlProvider.notifier).setServerUrl(_controller.text.trim());
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;

    return AlertDialog(
      title: Text(l10n.serverUrlTitle),
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            AppTextField(
              controller: _controller,
              label: l10n.serverUrlLabel,
              icon: Icons.link,
              keyboardType: TextInputType.url,
              textInputAction: TextInputAction.done,
              validator: (v) => _validateUrl(v, context),
            ),
            if (_testMessage != null) ...[
              const SizedBox(height: 12),
              Text(
                _testMessage!,
                style: textTheme.bodyMedium?.copyWith(
                  color: _testOk == true ? colors.success : colors.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ],
        ),
      ),
      actions: [
        OutlinedButton(
          onPressed: _testing ? null : _testConnection,
          child: Text(_testing ? l10n.serverTesting : l10n.serverTest),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(l10n.commonCancel),
        ),
        FilledButton(
          onPressed: _save,
          child: Text(l10n.commonSave),
        ),
      ],
    );
  }
}
