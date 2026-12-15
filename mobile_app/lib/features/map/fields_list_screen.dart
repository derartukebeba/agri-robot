import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../core/network/api_exception.dart';
import '../../core/providers.dart';
import '../../core/widgets/empty_state.dart';
import '../../core/widgets/error_state.dart';
import 'models/field_model.dart';

class FieldsListScreen extends ConsumerWidget {
  const FieldsListScreen({super.key});

  Future<void> _deleteField(
    BuildContext context,
    WidgetRef ref,
    FieldModel field,
  ) async {
    final confirmed = await showDialog<bool>(
          context: context,
          builder: (ctx) => AlertDialog(
            title: const Text('Delete field?'),
            content: Text(
              'Delete "${field.name}" (${field.areaHectares.toStringAsFixed(2)} ha)?',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              FilledButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Delete'),
              ),
            ],
          ),
        ) ??
        false;
    if (!confirmed || !context.mounted) return;
    try {
      await ref.read(apiProvider).deleteField(field.id);
      ref.invalidate(fieldsProvider);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Deleted "${field.name}"')),
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(ApiException.friendlyMessage(e))),
      );
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fieldsAsync = ref.watch(fieldsProvider);
    final cs = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(title: const Text('Fields')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/fields/edit'),
        icon: const Icon(Icons.add_location_alt_outlined),
        label: const Text('New field'),
      ),
      body: RefreshIndicator(
        onRefresh: () async {
          ref.invalidate(fieldsProvider);
          await ref.read(fieldsProvider.future);
        },
        child: fieldsAsync.when(
          loading: () => const Center(child: CircularProgressIndicator()),
          error: (e, _) => ErrorState(
            message: ApiException.friendlyMessage(e),
            onRetry: () => ref.invalidate(fieldsProvider),
          ),
          data: (fields) {
            if (fields.isEmpty) {
              return ListView(
                children: [
                  const SizedBox(height: 64),
                  EmptyState(
                    icon: Icons.layers_outlined,
                    title: 'No fields mapped yet',
                    subtitle: 'Draw a field boundary on the map to plan missions.',
                    actionLabel: 'Draw field',
                    onAction: () => context.push('/fields/edit'),
                  ),
                ],
              );
            }
            return ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 96),
              itemCount: fields.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder: (context, index) {
                final f = fields[index];
                return Card(
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: cs.secondary,
                      foregroundColor: cs.primary,
                      child: const Icon(Icons.crop_square_outlined),
                    ),
                    title: Text(f.name),
                    subtitle: Text(
                      '${f.areaM2.toStringAsFixed(1)} m² '
                      '(${f.areaHectares.toStringAsFixed(2)} ha) • '
                      '${f.boundary.length} points',
                    ),
                    onTap: () => context.push('/fields/edit/${f.id}'),
                    trailing: IconButton(
                      tooltip: 'Delete field',
                      icon: Icon(Icons.delete_outline, color: cs.error),
                      onPressed: () => _deleteField(context, ref, f),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}
