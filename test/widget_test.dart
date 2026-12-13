import 'package:exchange_campus/app.dart';
import 'package:exchange_campus/config/constants.dart';
import 'package:exchange_campus/data/repository.dart';
import 'package:exchange_campus/providers/app_state.dart';
import 'package:exchange_campus/services/ai_features.dart';
import 'package:exchange_campus/services/gemini_service.dart';
import 'package:exchange_campus/services/translation_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

void main() {
  testWidgets('App loads repository data and renders navigation shell',
      (WidgetTester tester) async {
    final repo = await Repository.load();
    final gemini = GeminiService(
      apiKey: '',
      model: AppConstants.geminiModel,
    );

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<Repository>.value(value: repo),
          ChangeNotifierProvider<AppState>(create: (_) => AppState()),
          Provider<GeminiService>.value(value: gemini),
          Provider<TranslationService>(
            create: (_) => TranslationService(gemini),
          ),
          Provider<AiFeatures>(create: (_) => AiFeatures(gemini)),
        ],
        child: const App(),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Exchange Campus'), findsOneWidget);
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Buddy'), findsOneWidget);
    expect(find.text('Knowledge'), findsOneWidget);
    expect(find.text('Profil'), findsOneWidget);
  });
}
