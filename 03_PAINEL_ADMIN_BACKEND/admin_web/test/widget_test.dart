import 'package:flutter_test/flutter_test.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';
import 'package:superrap_admin_web/main.dart';

void main() {
  testWidgets('Admin panel renders KPIs and OpenRouter tab', (tester) async {
    GoogleFonts.config.allowRuntimeFetching = false;
    await tester.pumpWidget(const SuperRapAdminApp());
    await tester.pump(const Duration(milliseconds: 200));

    expect(find.text('SuperRap Network Console'), findsOneWidget);

    await tester.tap(find.byIcon(LucideIcons.sparkles));
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.text('Configuração da Inteligência Artificial (OpenRouter)'),
      findsOneWidget,
    );

    await tester.tap(find.byIcon(LucideIcons.images));
    await tester.pump(const Duration(milliseconds: 200));

    expect(
      find.text('Gestor Completo de Banners & Vitrine de Categorias'),
      findsOneWidget,
    );
    expect(find.text('Acesso Inicial'), findsOneWidget);
    expect(find.text('Categorias'), findsOneWidget);
    expect(find.textContaining('1200 × 540 px'), findsAtLeastNWidgets(1));

    await tester.tap(find.text('Categorias'));
    await tester.pump(const Duration(milliseconds: 200));
    expect(find.textContaining('800 × 420 px'), findsAtLeastNWidgets(1));
  });
}
