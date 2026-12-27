import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:restaurant_fronted_mobile/core/errors/app_errors.dart';
import 'package:restaurant_fronted_mobile/core/theme/app_theme.dart';
import 'package:restaurant_fronted_mobile/modules/auth/widgets/change_password_form.dart';

void main() {
  Future<void> pumpForm(WidgetTester tester, Future<void> Function(String, String) submit) => tester.pumpWidget(
        MaterialApp(theme: AppTheme.light(), home: Scaffold(body: ChangePasswordForm(submit: submit))),
      );

  Future<void> fillAndSubmit(WidgetTester tester, {required String current, required String next, required String confirm}) async {
    await tester.enterText(find.byType(TextField).at(0), current);
    await tester.enterText(find.byType(TextField).at(1), next);
    await tester.enterText(find.byType(TextField).at(2), confirm);
    await tester.tap(find.text('Cambiar contraseña'));
    await tester.pump();
  }

  testWidgets('no envía si las contraseñas nuevas no coinciden', (tester) async {
    var calls = 0;
    await pumpForm(tester, (_, _) async => calls++);
    await fillAndSubmit(tester, current: 'anterior123', next: 'nuevaClave123', confirm: 'otraClave123');

    expect(calls, 0);
    expect(find.text('Las contraseñas nuevas no coinciden.'), findsOneWidget);
  });

  testWidgets('envía los datos, confirma y limpia los campos', (tester) async {
    (String, String)? sent;
    await pumpForm(tester, (current, next) async => sent = (current, next));
    await fillAndSubmit(tester, current: 'anterior123', next: 'nuevaClave123', confirm: 'nuevaClave123');
    await tester.pumpAndSettle();

    expect(sent, ('anterior123', 'nuevaClave123'));
    expect(find.text('Contraseña actualizada.'), findsOneWidget);
    expect(tester.widget<TextField>(find.byType(TextField).first).controller!.text, isEmpty);
  });

  testWidgets('muestra el error del servidor', (tester) async {
    await pumpForm(tester, (_, _) async => throw BusinessRuleError('Contraseña actual incorrecta'));
    await fillAndSubmit(tester, current: 'anterior123', next: 'nuevaClave123', confirm: 'nuevaClave123');
    await tester.pumpAndSettle();

    expect(find.text('Contraseña actual incorrecta'), findsOneWidget);
  });

  testWidgets('no falla si se cierra la pantalla durante el envío', (tester) async {
    final pending = Completer<void>();
    await pumpForm(tester, (_, _) => pending.future);
    await fillAndSubmit(tester, current: 'anterior123', next: 'nuevaClave123', confirm: 'nuevaClave123');
    await tester.pumpWidget(const SizedBox());
    pending.complete();
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
