import 'package:flutter/material.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_dimens.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/utils/time.dart';
import '../../administration/admin_labels.dart';
import '../../../core/permissions.dart';
import '../types.dart';
import 'profile_card.dart';

/// Ficha de empleado vinculada al usuario.
class StaffEmployeeCard extends StatelessWidget {
  const StaffEmployeeCard({super.key, required this.employee});

  final StaffProfileEmployee employee;

  @override
  Widget build(BuildContext context) {
    final items = [
      _Fact('Área', employeeAreaLabel[employee.area] ?? employee.area),
      _Fact('Estado', employeeStatusLabel[employee.status] ?? employee.status),
      if (employee.restaurantName case final name?) _Fact('Sede', name),
      if (employee.hiredAt case final hiredAt?) _Fact('Ingreso', formatMonthYear(hiredAt)),
    ];

    return ProfileCard(
      children: [
        const ProfileCardTitle('Ficha de empleado'),
        LayoutBuilder(
          builder: (context, constraints) {
            final width = (constraints.maxWidth - AppSpacing.md) / 2;
            return Wrap(
              spacing: AppSpacing.md,
              runSpacing: AppSpacing.md,
              children: [for (final item in items) SizedBox(width: width, child: item)],
            );
          },
        ),
      ],
    );
  }
}

class _Fact extends StatelessWidget {
  const _Fact(this.label, this.value);

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(fontSize: AppFonts.sizeSm, color: c.onSurfaceVariant)),
        Text(value, style: TextStyle(fontSize: AppFonts.sizeMd, fontWeight: FontWeight.w600, color: c.onSurface)),
      ],
    );
  }
}

/// Lo que el rol del usuario le permite hacer, en el orden del catálogo de permisos.
class StaffPermissionsCard extends StatelessWidget {
  const StaffPermissionsCard({super.key, required this.permissions});

  final List<Permission> permissions;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final hintStyle = TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurfaceVariant);
    final granted = permissionsList.where(permissions.contains).toList();

    return ProfileCard(
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const ProfileCardTitle('Qué puedes hacer'),
            Text('Lo define tu rol; lo cambia un administrador.', style: hintStyle),
          ],
        ),
        if (granted.isEmpty)
          Text('Tu rol aún no tiene permisos.', style: hintStyle)
        else
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final permission in granted)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
                  child: Row(
                    children: [
                      Icon(Icons.check_rounded, size: 18, color: c.success),
                      const SizedBox(width: AppSpacing.sm),
                      Expanded(
                        child: Text(
                          permissionLabel[permission] ?? permission,
                          style: TextStyle(fontSize: AppFonts.sizeMd, color: c.onSurface),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
      ],
    );
  }
}
