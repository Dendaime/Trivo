import 'package:material_ui/material_ui.dart';
import '../models/spirit_item.dart';
import '../state/trivo_controller.dart';
import '../theme/trivo_theme.dart';
import '../widgets/chrome_card.dart';

/// Espíritu / Alma (Green/Emerald) screen for intentional leisure without choice paralysis.
/// Divided into 3 shelves: Books, Series/Movies, Video Games (Backlog / En curso / Completado).
class SpiritScreen extends StatefulWidget {
  const SpiritScreen({super.key, required this.controller});

  final TrivoController controller;

  @override
  State<SpiritScreen> createState() => _SpiritScreenState();
}

class _SpiritScreenState extends State<SpiritScreen> {
  SpiritMediaType? _selectedType; // null = Todos
  SpiritStatus? _selectedStatus = SpiritStatus.inProgress; // default to En curso

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final items = widget.controller.spiritItemsBy(
      type: _selectedType,
      status: _selectedStatus,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        Row(
          children: [
            const PillarBadge(
              label: 'Espíritu · Ocio intencional',
              color: TrivoColors.spiritPrimary,
              icon: Icons.auto_awesome_rounded,
            ),
            const Spacer(),
            FilledButton.icon(
              onPressed: () => _openItemSheet(context),
              icon: const Icon(Icons.add_rounded, size: 18),
              label: const Text('Sumar'),
              style: FilledButton.styleFrom(
                backgroundColor: TrivoColors.spiritPrimary,
                foregroundColor: Colors.white,
                visualDensity: VisualDensity.compact,
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),

        // Anti-choice-paralysis helper card
        ChromeCard(
          accentColor: TrivoColors.spiritPrimary,
          child: Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  gradient: TrivoColors.spiritGradient,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.casino_rounded,
                  color: Colors.white,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Anti-parálisis de elección',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      '¿No sabés qué elegir hoy? Dejá que Trivo te proponga uno.',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.onSurface
                            .withValues(alpha: 0.62),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              FilledButton.tonal(
                onPressed: () => _showPickerSuggestion(context),
                style: FilledButton.styleFrom(
                  backgroundColor:
                      TrivoColors.spiritPrimary.withValues(alpha: 0.16),
                  foregroundColor: TrivoColors.spiritPrimary,
                ),
                child: const Text(
                  'Elegir',
                  style: TextStyle(fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),

        // Shelf filter (Todos / Libros / Series / Juegos)
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              ChoiceChip(
                label: const Text('Todos'),
                selected: _selectedType == null,
                onSelected: (_) => setState(() => _selectedType = null),
              ),
              const SizedBox(width: 8),
              ...SpiritMediaType.values.map((t) {
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    avatar: Icon(_iconForMedia(t), size: 16),
                    label: Text(t.label),
                    selected: _selectedType == t,
                    onSelected: (_) => setState(() => _selectedType = t),
                  ),
                );
              }),
            ],
          ),
        ),
        const SizedBox(height: 10),

        // Status filter (En curso / Backlog / Completado / Todos)
        SegmentedButton<SpiritStatus?>(
          segments: const [
            ButtonSegment(
              value: SpiritStatus.inProgress,
              label: Text('En curso'),
            ),
            ButtonSegment(
              value: SpiritStatus.backlog,
              label: Text('Backlog'),
            ),
            ButtonSegment(
              value: SpiritStatus.completed,
              label: Text('Hecho'),
            ),
            ButtonSegment(
              value: null,
              label: Text('Todo'),
            ),
          ],
          selected: {_selectedStatus},
          onSelectionChanged: (values) {
            setState(() => _selectedStatus = values.first);
          },
          showSelectedIcon: false,
        ),
        const SizedBox(height: 14),

        if (items.isEmpty)
          ChromeCard(
            child: Column(
              children: [
                const Icon(
                  Icons.shelves,
                  size: 34,
                  color: TrivoColors.spiritPrimary,
                ),
                const SizedBox(height: 8),
                Text(
                  'Este estante está vacío',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Sumá un libro, serie, película o videojuego para tener tu ocio curado.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.62),
                  ),
                ),
              ],
            ),
          )
        else
          ...items.map((item) => _buildItemCard(context, item)),
      ],
    );
  }

  Widget _buildItemCard(BuildContext context, SpiritItem item) {
    final theme = Theme.of(context);
    final ratio = item.progressRatio;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: ChromeCard(
        accentColor: item.status == SpiritStatus.inProgress
            ? TrivoColors.spiritPrimary
            : null,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: TrivoColors.spiritPrimary.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _iconForMedia(item.mediaType),
                    color: TrivoColors.spiritPrimary,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.title,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        [
                          item.mediaType.label,
                          if (item.subtitle.isNotEmpty) item.subtitle,
                          item.status.label,
                        ].join(' · '),
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: theme.colorScheme.onSurface
                              .withValues(alpha: 0.62),
                        ),
                      ),
                    ],
                  ),
                ),
                PopupMenuButton<String>(
                  onSelected: (action) {
                    if (action == 'edit') {
                      _openItemSheet(context, existing: item);
                    } else if (action == 'backlog') {
                      widget.controller
                          .setSpiritStatus(item.id, SpiritStatus.backlog);
                    } else if (action == 'in_progress') {
                      widget.controller
                          .setSpiritStatus(item.id, SpiritStatus.inProgress);
                    } else if (action == 'completed') {
                      widget.controller
                          .setSpiritStatus(item.id, SpiritStatus.completed);
                    } else if (action == 'delete') {
                      widget.controller.deleteSpiritItem(item.id);
                    }
                  },
                  itemBuilder: (_) => const [
                    PopupMenuItem(value: 'edit', child: Text('Editar')),
                    PopupMenuItem(
                      value: 'in_progress',
                      child: Text('Mover a En curso'),
                    ),
                    PopupMenuItem(
                      value: 'backlog',
                      child: Text('Mover a Backlog'),
                    ),
                    PopupMenuItem(
                      value: 'completed',
                      child: Text('Marcar Completado'),
                    ),
                    PopupMenuDivider(),
                    PopupMenuItem(value: 'delete', child: Text('Eliminar')),
                  ],
                ),
              ],
            ),
            if (ratio != null) ...[
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(999),
                child: LinearProgressIndicator(
                  value: ratio,
                  minHeight: 7,
                  backgroundColor:
                      TrivoColors.spiritPrimary.withValues(alpha: 0.14),
                  valueColor: const AlwaysStoppedAnimation<Color>(
                    TrivoColors.spiritPrimary,
                  ),
                ),
              ),
            ],
            const SizedBox(height: 10),
            Row(
              children: [
                Text(
                  item.progressSummary,
                  style: theme.textTheme.labelMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: TrivoColors.spiritPrimary,
                  ),
                ),
                const Spacer(),
                if (item.status != SpiritStatus.completed)
                  FilledButton.tonal(
                    onPressed: () =>
                        widget.controller.quickAdvanceSpiritItem(item.id),
                    style: FilledButton.styleFrom(
                      backgroundColor:
                          TrivoColors.spiritPrimary.withValues(alpha: 0.16),
                      foregroundColor: TrivoColors.spiritPrimary,
                      visualDensity: VisualDensity.compact,
                    ),
                    child: Text(
                      item.quickIncrementLabel,
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                  ),
              ],
            ),
            if (item.notes.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                item.notes,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _showPickerSuggestion(BuildContext context) {
    final pick = widget.controller.pickIntentionalLeisure(
      preferredType: _selectedType,
    );
    showDialog<void>(
      context: context,
      builder: (ctx) {
        if (pick == null) {
          return AlertDialog(
            title: const Text('Sin opciones disponibles'),
            content: const Text(
              'Agregá al menos un ítem en Backlog o En curso para que Trivo pueda elegir por vos.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(),
                child: const Text('Entendido'),
              ),
            ],
          );
        }
        return AlertDialog(
          title: const Text('Tu plan de ocio ahora'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PillarBadge(
                label: pick.mediaType.label,
                color: TrivoColors.spiritPrimary,
                icon: _iconForMedia(pick.mediaType),
              ),
              const SizedBox(height: 12),
              Text(
                pick.title,
                style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w800,
                    ),
              ),
              const SizedBox(height: 4),
              Text(
                '${pick.progressSummary}${pick.subtitle.isNotEmpty ? ' · ${pick.subtitle}' : ''}',
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: const Text('Cerrar'),
            ),
            FilledButton(
              onPressed: () async {
                await widget.controller
                    .setSpiritStatus(pick.id, SpiritStatus.inProgress);
                if (ctx.mounted) Navigator.of(ctx).pop();
              },
              style: FilledButton.styleFrom(
                backgroundColor: TrivoColors.spiritPrimary,
                foregroundColor: Colors.white,
              ),
              child: const Text('Retomar ahora'),
            ),
          ],
        );
      },
    );
  }

  Future<void> _openItemSheet(
    BuildContext context, {
    SpiritItem? existing,
  }) async {
    var mediaType = existing?.mediaType ?? (_selectedType ?? SpiritMediaType.book);
    var status = existing?.status ?? SpiritStatus.inProgress;
    final titleCtrl = TextEditingController(text: existing?.title ?? '');
    final subtitleCtrl = TextEditingController(text: existing?.subtitle ?? '');
    final currentCtrl = TextEditingController(
      text: existing != null ? '${existing.currentProgress}' : '0',
    );
    final totalCtrl = TextEditingController(
      text: existing?.totalProgress?.toString() ?? '',
    );
    final seasonCtrl = TextEditingController(
      text: existing?.season?.toString() ?? '',
    );
    final notesCtrl = TextEditingController(text: existing?.notes ?? '');

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            final currentLabel = switch (mediaType) {
              SpiritMediaType.book => 'Página actual',
              SpiritMediaType.screen => 'Episodio actual',
              SpiritMediaType.game => 'Horas jugadas',
            };
            final totalLabel = switch (mediaType) {
              SpiritMediaType.book => 'Total páginas',
              SpiritMediaType.screen => 'Total episodios',
              SpiritMediaType.game => 'Horas estimadas',
            };
            final subtitleLabel = switch (mediaType) {
              SpiritMediaType.book => 'Autor (opcional)',
              SpiritMediaType.screen => 'Plataforma (Netflix, Apple TV+...)',
              SpiritMediaType.game => 'Plataforma (PC, PS5, Switch...)',
            };

            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                4,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 24,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null
                          ? 'Nuevo ítem en Espíritu'
                          : 'Editar ítem',
                      style: Theme.of(ctx).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      children: SpiritMediaType.values.map((t) {
                        return ChoiceChip(
                          avatar: Icon(_iconForMedia(t), size: 16),
                          label: Text(t.label),
                          selected: mediaType == t,
                          onSelected: (_) =>
                              setModalState(() => mediaType = t),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 10),
                    SegmentedButton<SpiritStatus>(
                      segments: SpiritStatus.values
                          .map(
                            (s) => ButtonSegment(
                              value: s,
                              label: Text(s.label),
                            ),
                          )
                          .toList(),
                      selected: {status},
                      showSelectedIcon: false,
                      onSelectionChanged: (v) =>
                          setModalState(() => status = v.first),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: titleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(labelText: 'Título'),
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: subtitleCtrl,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(labelText: subtitleLabel),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        if (mediaType == SpiritMediaType.screen) ...[
                          SizedBox(
                            width: 82,
                            child: TextField(
                              controller: seasonCtrl,
                              keyboardType: TextInputType.number,
                              decoration: const InputDecoration(
                                labelText: 'Temp.',
                                hintText: '1',
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                        ],
                        Expanded(
                          child: TextField(
                            controller: currentCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: currentLabel),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: TextField(
                            controller: totalCtrl,
                            keyboardType: TextInputType.number,
                            decoration: InputDecoration(labelText: totalLabel),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    TextField(
                      controller: notesCtrl,
                      maxLines: 2,
                      decoration: const InputDecoration(
                        labelText: 'Notas (opcional)',
                      ),
                    ),
                    const SizedBox(height: 16),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        onPressed: () async {
                          if (titleCtrl.text.trim().isEmpty) return;
                          final cur =
                              int.tryParse(currentCtrl.text.trim()) ?? 0;
                          final tot = int.tryParse(totalCtrl.text.trim());
                          final sea = mediaType == SpiritMediaType.screen
                              ? int.tryParse(seasonCtrl.text.trim())
                              : null;

                          if (existing == null) {
                            await widget.controller.addSpiritItem(
                              title: titleCtrl.text,
                              mediaType: mediaType,
                              status: status,
                              subtitle: subtitleCtrl.text,
                              currentProgress: cur,
                              totalProgress: tot,
                              season: sea,
                              notes: notesCtrl.text,
                            );
                          } else {
                            await widget.controller.updateSpiritItem(
                              existing.copyWith(
                                title: titleCtrl.text.trim(),
                                mediaType: mediaType,
                                status: status,
                                subtitle: subtitleCtrl.text.trim(),
                                currentProgress: cur,
                                totalProgress: tot,
                                clearTotalProgress: tot == null,
                                season: sea,
                                clearSeason: sea == null,
                                notes: notesCtrl.text.trim(),
                              ),
                            );
                          }
                          if (ctx.mounted) Navigator.of(ctx).pop();
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: TrivoColors.spiritPrimary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                        child: Text(
                          existing == null ? 'Guardar en estante' : 'Actualizar',
                          style: const TextStyle(fontWeight: FontWeight.w700),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  IconData _iconForMedia(SpiritMediaType type) {
    switch (type) {
      case SpiritMediaType.book:
        return Icons.menu_book_rounded;
      case SpiritMediaType.screen:
        return Icons.live_tv_rounded;
      case SpiritMediaType.game:
        return Icons.sports_esports_rounded;
    }
  }
}
