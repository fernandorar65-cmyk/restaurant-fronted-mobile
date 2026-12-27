import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../diner_profile_controller.dart';
import '../types.dart';
import 'diner_profile_card.dart';

/// Preferencias alimentarias y alergias.
class DinerProfilePreferences extends StatelessWidget {
  const DinerProfilePreferences({super.key, required this.controller});

  final DinerProfileController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return DinerProfileCard(
      title: 'Preferencias alimentarias',
      subtitle: 'Te ayudarán a encontrar platos para ti.',
      children: [
        _OptionChips(
          options: DIETARY_PREFERENCES,
          selected: controller.dietary,
          selectedColor: c.primary,
          selectedTextColor: c.onPrimary,
          onToggle: controller.toggleDietary,
        ),
        const SizedBox(height: 20),
        Text('Alergias', style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
        Text(
          'Avisa al restaurante de lo que no puedes comer.',
          style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.md),
        _OptionChips(
          options: ALLERGEN_OPTIONS,
          selected: controller.allergens,
          selectedColor: c.errorContainer,
          selectedTextColor: c.onErrorContainer,
          onToggle: controller.toggleAllergen,
        ),
      ],
    );
  }
}

class _OptionChips extends StatelessWidget {
  const _OptionChips({
    required this.options,
    required this.selected,
    required this.selectedColor,
    required this.selectedTextColor,
    required this.onToggle,
  });

  final List<String> options;
  final List<String> selected;
  final Color selectedColor;
  final Color selectedTextColor;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [for (final option in options) _chip(context, option, selected.contains(option))],
    );
  }

  Widget _chip(BuildContext context, String option, bool isSelected) {
    final c = context.colors;

    return Semantics(
      selected: isSelected,
      button: true,
      child: Material(
        color: isSelected ? selectedColor : c.surfaceContainer,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: () => onToggle(option),
          child: Container(
            constraints: const BoxConstraints(minHeight: 44),
            padding: const EdgeInsets.symmetric(horizontal: AppSpacing.lg),
            alignment: Alignment.center,
            child: Text(
              option,
              style: AppFonts.label(fontSize: AppFonts.sizeMd, color: isSelected ? selectedTextColor : c.onSurfaceVariant),
            ),
          ),
        ),
      ),
    );
  }
}
