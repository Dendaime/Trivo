import 'package:material_ui/material_ui.dart';

/// Horizontal chip bar for selecting a predefined category when creating/editing
/// a goal in Mente or Espíritu, including an inline `+ Categoría` action.
class CategorySelectorBar extends StatelessWidget {
  const CategorySelectorBar({
    super.key,
    required this.categories,
    required this.selectedCategory,
    required this.accentColor,
    required this.onSelected,
    required this.onCreateCategory,
  });

  final List<String> categories;
  final String selectedCategory;
  final Color accentColor;
  final ValueChanged<String> onSelected;
  final Future<void> Function(String newCategory) onCreateCategory;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = List<String>.from(categories);
    if (selectedCategory.isNotEmpty &&
        !items.any((c) => c.toLowerCase() == selectedCategory.toLowerCase())) {
      items.add(selectedCategory);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Categoría',
          style: theme.textTheme.labelMedium?.copyWith(
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
          ),
        ),
        const SizedBox(height: 8),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ...items.map((cat) {
                final isSelected =
                    cat.toLowerCase() == selectedCategory.toLowerCase();
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: accentColor.withValues(alpha: 0.22),
                    side: BorderSide(
                      color: isSelected
                          ? accentColor
                          : theme.colorScheme.outline.withValues(alpha: 0.6),
                    ),
                    labelStyle: TextStyle(
                      fontWeight:
                          isSelected ? FontWeight.w800 : FontWeight.w600,
                      color: isSelected
                          ? accentColor
                          : theme.colorScheme.onSurface,
                    ),
                    showCheckmark: false,
                    onSelected: (_) => onSelected(cat),
                  ),
                );
              }),
              ActionChip(
                avatar: Icon(Icons.add_rounded, size: 17, color: accentColor),
                label: const Text('Categoría'),
                side: BorderSide(color: accentColor.withValues(alpha: 0.55)),
                labelStyle: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: accentColor,
                ),
                onPressed: () => _showCreateDialog(context),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Future<void> _showCreateDialog(BuildContext context) async {
    final ctrl = TextEditingController();
    final created = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Nueva categoría'),
        content: TextField(
          controller: ctrl,
          autofocus: true,
          textCapitalization: TextCapitalization.sentences,
          decoration: const InputDecoration(
            labelText: 'Nombre de la categoría',
          ),
          onSubmitted: (value) {
            final trimmed = value.trim();
            if (trimmed.isNotEmpty) Navigator.of(ctx).pop(trimmed);
          },
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancelar'),
          ),
          FilledButton(
            onPressed: () {
              final trimmed = ctrl.text.trim();
              if (trimmed.isNotEmpty) Navigator.of(ctx).pop(trimmed);
            },
            style: FilledButton.styleFrom(
              backgroundColor: accentColor,
              foregroundColor: Colors.white,
            ),
            child: const Text('Crear'),
          ),
        ],
      ),
    );
    if (created != null && created.trim().isNotEmpty) {
      final clean = created.trim();
      await onCreateCategory(clean);
      onSelected(clean);
    }
  }
}
