import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../widgets/base/base_button.dart';
import '../../../widgets/feedback/inline_notice.dart';
import '../types.dart';
import 'profile_card.dart';

/// Datos de contacto editables. Arranca con los de [profile]: al recargar el perfil se crea de nuevo.
class StaffContactForm extends StatefulWidget {
  const StaffContactForm({
    super.key,
    required this.profile,
    required this.error,
    required this.isSaving,
    required this.hasChanges,
    required this.onSave,
  });

  final StaffProfile profile;
  final String? error;
  final bool isSaving;
  final bool Function(StaffProfileDraft draft) hasChanges;
  final ValueChanged<StaffProfileDraft> onSave;

  @override
  State<StaffContactForm> createState() => _StaffContactFormState();
}

class _StaffContactFormState extends State<StaffContactForm> {
  late final _name = TextEditingController(text: widget.profile.name);
  late final _phone = TextEditingController(text: widget.profile.phone);
  late final _jobTitle = TextEditingController(text: widget.profile.jobTitle);

  StaffProfileDraft get _draft => StaffProfileDraft(name: _name.text, phone: _phone.text, jobTitle: _jobTitle.text);

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _jobTitle.dispose();
    super.dispose();
  }

  void _save() {
    FocusScope.of(context).unfocus();
    widget.onSave(_draft);
  }

  @override
  Widget build(BuildContext context) {
    return ProfileCard(
      children: [
        const ProfileCardTitle('Datos de contacto'),
        _Field(
          label: 'Nombre',
          child: TextField(
            controller: _name,
            autofillHints: const [AutofillHints.name],
            textCapitalization: TextCapitalization.words,
            textInputAction: TextInputAction.next,
          ),
        ),
        _Field(
          label: 'Cargo',
          child: TextField(
            controller: _jobTitle,
            textInputAction: TextInputAction.next,
            decoration: const InputDecoration(hintText: 'Ej: Fundador y propietario'),
          ),
        ),
        _Field(
          label: 'Teléfono',
          child: TextField(
            controller: _phone,
            keyboardType: TextInputType.phone,
            autofillHints: const [AutofillHints.telephoneNumber],
            textInputAction: TextInputAction.done,
          ),
        ),
        _Field(
          label: 'Correo de acceso',
          child: Opacity(opacity: 0.7, child: TextFormField(initialValue: widget.profile.email, enabled: false)),
        ),
        if (widget.error case final message?) InlineNotice(message: message, radius: AppRadius.md),
        Align(
          alignment: Alignment.centerLeft,
          child: ListenableBuilder(
            listenable: Listenable.merge([_name, _phone, _jobTitle]),
            builder: (context, _) => BaseButton(
              label: 'Guardar cambios',
              variant: 'primary',
              loading: widget.isSaving,
              disabled: !widget.hasChanges(_draft),
              onPressed: _save,
            ),
          ),
        ),
      ],
    );
  }
}

class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: TextStyle(fontSize: AppFonts.sizeSm, fontWeight: FontWeight.w600, color: context.colors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.xs),
        child,
      ],
    );
  }
}
