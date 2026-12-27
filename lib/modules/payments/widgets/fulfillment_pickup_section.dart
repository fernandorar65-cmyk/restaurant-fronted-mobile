import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../fulfillment_controller.dart';
import 'checkout_ui.dart';

/// Recojo en el local: comer allí o llevar, y hora de llegada.
class FulfillmentPickupSection extends StatelessWidget {
  const FulfillmentPickupSection({super.key, required this.controller});

  final FulfillmentController controller;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final slots = controller.arrivalSlots;
    final pickup = controller.pickup;

    return CheckoutSection(
      spacing: AppSpacing.lg,
      children: [
        CheckoutSectionTitle(
          '¿A qué hora llegas?',
          subtitle: 'Tu pedido tarda unos ${controller.prepMinutes} min en estar listo.',
        ),
        _EatInSwitch(eatIn: pickup.eatIn, onChanged: controller.setEatIn),
        if (slots.isEmpty)
          Text(
            'Ya no quedan horarios disponibles para hoy.',
            style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant),
          )
        else
          _ArrivalSlots(slots: slots, selected: pickup.arrivalTime, onSelected: controller.setArrivalTime),
        if (pickup.eatIn)
          Text(
            'Al llegar, escanea el QR de tu mesa o dale tu nombre al personal y te sirven.',
            style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant),
          ),
      ],
    );
  }
}

class _EatInSwitch extends StatelessWidget {
  const _EatInSwitch({required this.eatIn, required this.onChanged});

  final bool eatIn;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Dónde comerás',
      container: true,
      child: Container(
        padding: const EdgeInsets.all(AppSpacing.xs),
        decoration: BoxDecoration(
          color: context.colors.surfaceContainer,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          children: [
            for (final (value, label) in const [(true, 'Como en el local'), (false, 'Para llevar')])
              Expanded(child: _EatInOption(label: label, selected: eatIn == value, onTap: () => onChanged(value))),
          ],
        ),
      ),
    );
  }
}

class _EatInOption extends StatelessWidget {
  const _EatInOption({required this.label, required this.selected, required this.onTap});

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? c.surfaceContainerLowest : Colors.transparent,
        elevation: selected ? 1 : 0,
        shadowColor: Colors.black12,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          borderRadius: BorderRadius.circular(AppRadius.sm),
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Center(
              child: Text(
                label,
                style: AppFonts.label(fontSize: AppFonts.sizeMd, color: selected ? c.onSurface : c.onSurfaceVariant),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ArrivalSlots extends StatelessWidget {
  const _ArrivalSlots({required this.slots, required this.selected, required this.onSelected});

  final List<String> slots;
  final String selected;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Hora de llegada',
      container: true,
      child: GridView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: slots.length,
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 4,
          mainAxisSpacing: AppSpacing.sm,
          crossAxisSpacing: AppSpacing.sm,
          mainAxisExtent: 44,
        ),
        itemBuilder: (_, index) =>
            _SlotChip(slot: slots[index], selected: slots[index] == selected, onTap: () => onSelected(slots[index])),
      ),
    );
  }
}

class _SlotChip extends StatelessWidget {
  const _SlotChip({required this.slot, required this.selected, required this.onTap});

  final String slot;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: selected,
      child: Material(
        color: selected ? c.primary : c.surfaceContainer,
        shape: const StadiumBorder(),
        child: InkWell(
          customBorder: const StadiumBorder(),
          onTap: onTap,
          child: Center(
            child: Text(
              slot,
              style: AppFonts.label(fontSize: AppFonts.sizeMd, color: selected ? c.onPrimary : c.onSurface)
                  .copyWith(fontFeatures: const [FontFeature.tabularFigures()]),
            ),
          ),
        ),
      ),
    );
  }
}
