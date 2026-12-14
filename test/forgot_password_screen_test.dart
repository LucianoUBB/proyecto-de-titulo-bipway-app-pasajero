import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:frontend/screens/forgot_password_screen.dart';

void main() {
  testWidgets('ForgotPasswordScreen muestra el paso de correo', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));

    expect(find.text('Olvidé mi contraseña'), findsOneWidget);
    expect(find.text('Correo electrónico'), findsOneWidget);
    expect(find.text('Enviar código'), findsOneWidget);
    expect(find.text('¿Olvidaste tu contraseña?'), findsNothing); // ese vive en Login
  });

  testWidgets('Paso1 valida correo vacío', (tester) async {
    await tester.pumpWidget(const MaterialApp(home: ForgotPasswordScreen()));

    await tester.tap(find.text('Enviar código'));
    await tester.pump();

    expect(find.text('Ingresa tu correo'), findsOneWidget);
  });
}
