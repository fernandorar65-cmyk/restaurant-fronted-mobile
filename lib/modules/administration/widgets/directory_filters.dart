import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../site_directory_controller.dart';

/// Barra de filtros: categorías en píldora y buscador sin borde.
class DirectoryFilters extends StatelessWidget {
  const DirectoryFilters({super.key, required this.controller});

  final SiteDirectoryController controller;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(color: context.colors.surfaceContainerLowest, borderRadius: BorderRadius.circular(AppRadius.xl)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final (category, label) in [
                  (allSitesFilter, 'Todas las sedes (${controller.siteCount})'),
                  ('fine-dining', 'Alta cocina (${controller.countOf('fine-dining')})'),
                  ('bistro', 'Cava y bistró (${controller.countOf('bistro')})'),
                  ('lab', 'I+D y laboratorio (${controller.countOf('lab')})'),
                ])
                  Padding(
                    padding: const EdgeInsets.only(right: AppSpacing.sm),
                    child: ChoiceChip(
                      label: Text(label),
                      selected: controller.category == category,
                      showCheckmark: false,
                      onSelected: (_) => controller.category = category,
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          _SearchField(controller: controller),
        ],
      ),
    );
  }
}

class _SearchField extends StatefulWidget {
  const _SearchField({required this.controller});

  final SiteDirectoryController controller;

  @override
  State<_SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<_SearchField> {
  late final TextEditingController _text = TextEditingController(text: widget.controller.search);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _clear() {
    _text.clear();
    widget.controller.search = '';
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    OutlineInputBorder border([BorderSide side = BorderSide.none]) =>
        OutlineInputBorder(borderRadius: BorderRadius.circular(AppRadius.pill), borderSide: side);

    return TextField(
      controller: _text,
      onChanged: (value) => widget.controller.search = value,
      textInputAction: TextInputAction.search,
      decoration: InputDecoration(
        hintText: 'Filtrar por nombre, ciudad o código...',
        fillColor: c.surfaceContainer,
        prefixIcon: const Icon(Icons.search_rounded),
        suffixIcon: widget.controller.search.isEmpty
            ? null
            : IconButton(tooltip: 'Limpiar', icon: const Icon(Icons.close_rounded), onPressed: _clear),
        border: border(),
        enabledBorder: border(),
        focusedBorder: border(BorderSide(color: c.primaryInk, width: 2)),
      ),
    );
  }
}
