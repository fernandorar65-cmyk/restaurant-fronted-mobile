import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../diner_profile_controller.dart';
import 'diner_profile_card.dart';

/// Nombre, correo (solo lectura), teléfono y cumpleaños.
class DinerProfilePersonalData extends StatefulWidget {
  const DinerProfilePersonalData({super.key, required this.controller});

  final DinerProfileController controller;

  @override
  State<DinerProfilePersonalData> createState() => _DinerProfilePersonalDataState();
}

class _DinerProfilePersonalDataState extends State<DinerProfilePersonalData> {
  late Object? _shown = widget.controller.profile;
  late final TextEditingController _name = TextEditingController(text: widget.controller.name);
  late final TextEditingController _phone = TextEditingController(text: widget.controller.phone);

  @override
  void didUpdateWidget(covariant DinerProfilePersonalData oldWidget) {
    super.didUpdateWidget(oldWidget);

    // Al guardar, los campos toman lo que devolvió el servidor.
    final profile = widget.controller.profile;
    if (identical(profile, _shown)) return;
    _shown = profile;
    _name.text = widget.controller.name;
    _phone.text = widget.controller.phone;
  }

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    super.dispose();
  }

  Future<void> _pickBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.tryParse(widget.controller.birthday ?? '') ?? DateTime(1990),
      firstDate: DateTime(1900),
      lastDate: DateTime.now(),
      helpText: 'Cumpleaños',
    );
    if (picked != null && mounted) widget.controller.setBirthday(DateFormat('yyyy-MM-dd').format(picked));
  }

  @override
  Widget build(BuildContext context) {
    final fieldColor = context.colors.surface;
    final email = widget.controller.profile?.email ?? '';

    return DinerProfileCard(
      title: 'Datos personales',
      children: [
        const _FieldLabel('Nombre'),
        TextField(
          controller: _name,
          onChanged: widget.controller.setName,
          autofillHints: const [AutofillHints.name],
          textCapitalization: TextCapitalization.words,
          decoration: InputDecoration(fillColor: fieldColor),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _FieldLabel('Correo'),
        Opacity(
          opacity: 0.7,
          child: TextFormField(
            key: ValueKey(email),
            initialValue: email,
            enabled: false,
            decoration: InputDecoration(fillColor: fieldColor),
          ),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _FieldLabel('Teléfono'),
        TextField(
          controller: _phone,
          onChanged: widget.controller.setPhone,
          keyboardType: TextInputType.phone,
          autofillHints: const [AutofillHints.telephoneNumber],
          decoration: InputDecoration(fillColor: fieldColor, hintText: '+51 999 999 999'),
        ),
        const SizedBox(height: AppSpacing.lg),
        const _FieldLabel('Cumpleaños'),
        _BirthdayField(
          birthday: widget.controller.birthday,
          onPick: _pickBirthday,
          onClear: () => widget.controller.setBirthday(null),
        ),
      ],
    );
  }
}

class _FieldLabel extends StatelessWidget {
  const _FieldLabel(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.xs),
      child: Text(
        text,
        style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w600, color: context.colors.onSurfaceVariant),
      ),
    );
  }
}

class _BirthdayField extends StatelessWidget {
  const _BirthdayField({required this.birthday, required this.onPick, required this.onClear});

  final String? birthday;
  final VoidCallback onPick;
  final VoidCallback onClear;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final value = birthday;

    return InkWell(
      onTap: onPick,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InputDecorator(
        decoration: InputDecoration(
          fillColor: c.surface,
          suffixIcon: value == null
              ? Icon(Icons.calendar_today_outlined, size: 18, color: c.outline)
              : IconButton(
                  tooltip: 'Quitar fecha',
                  icon: Icon(Icons.close_rounded, size: 18, color: c.outline),
                  onPressed: onClear,
                ),
        ),
        child: Text(
          value == null
              ? 'Elegir fecha'
              : DateFormat("d 'de' MMMM 'de' y", 'es').format(DateTime.tryParse(value) ?? DateTime(1990)),
          style: TextStyle(fontSize: AppFonts.sizeMd, color: value == null ? c.outline : c.onSurface),
        ),
      ),
    );
  }
}
