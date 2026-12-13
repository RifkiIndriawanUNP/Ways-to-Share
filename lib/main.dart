import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app.dart';
import 'config/constants.dart';
import 'data/repository.dart';
import 'providers/app_state.dart';
import 'services/ai_features.dart';
import 'services/document_service.dart';
import 'services/gemini_service.dart';
import 'services/translation_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final repo = await Repository.load();
  final gemini = GeminiService(
    apiKey: const String.fromEnvironment('GEMINI_API_KEY'),
    model: AppConstants.geminiModel,
  );
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider<Repository>.value(value: repo),
        ChangeNotifierProvider<AppState>(create: (_) => AppState()),
        Provider<GeminiService>.value(value: gemini),
        Provider<TranslationService>(create: (_) => TranslationService(gemini)),
        Provider<AiFeatures>(create: (_) => AiFeatures(gemini)),
        Provider<DocumentService>(create: (_) => DocumentService(gemini)),
      ],
      child: const App(),
    ),
  );
}
