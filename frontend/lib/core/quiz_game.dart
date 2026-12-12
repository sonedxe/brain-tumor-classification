/// Minijuego educativo "Aprender": practica de identificacion visual.
///
/// Logica pura (sin widgets ni red) para poder probarla sin emulator:
/// recorres imagenes etiquetadas de ejemplo, eliges una de las 4 clases del
/// modelo, recibes feedback inmediato y acumulas puntos/racha. La IA solo
/// se revela si el estudiante lo pide, como apoyo de aprendizaje; esto es
/// un simulador educativo, no un diagnostico.
library;

import 'dart:convert';
import 'dart:math';

import 'package:flutter/material.dart';

/// Ficha educativa de cada clase (fusiona el contenido de la antigua
/// pantalla Info: que significa cada categoria).
class QuizClassInfo {
  const QuizClassInfo({
    required this.key,
    required this.title,
    required this.body,
    required this.icon,
  });

  /// Clave canonica del modelo (`glioma`, `meningioma`, ...).
  final String key;
  final String title;
  final String body;
  final IconData icon;
}

/// Las cuatro clases del modelo con su descripcion breve para aprender.
const List<QuizClassInfo> kQuizClasses = [
  QuizClassInfo(
    key: 'glioma',
    title: 'Glioma',
    body:
        'Tumor del tejido glial. Suele requerir resonancia con contraste y '
        'valoración neuroquirúrgica.',
    icon: Icons.grain,
  ),
  QuizClassInfo(
    key: 'meningioma',
    title: 'Meningioma',
    body:
        'Tumor de las meninges, a menudo benigno. Cefalea y crisis son '
        'motivos frecuentes de consulta.',
    icon: Icons.layers_outlined,
  ),
  QuizClassInfo(
    key: 'pituitario',
    title: 'Tumor pituitario',
    body:
        'Adenoma hipofisario. Puede alterar hormonas; la clínica endocrina '
        'orienta el manejo.',
    icon: Icons.water_drop_outlined,
  ),
  QuizClassInfo(
    key: 'no_tumor',
    title: 'Sin tumor',
    body:
        'Sin hallazgos tumorales en la imagen analizada. Ante síntomas, '
        'acudir a control médico.',
    icon: Icons.verified_outlined,
  ),
];

QuizClassInfo quizClassByKey(String key) =>
    kQuizClasses.firstWhere((info) => info.key == key);

/// Una imagen de practica con su categoria conocida.
///
/// Las imagenes provienen del Brain Tumor MRI Dataset (Nickparvar, CC BY 4.0),
/// las mismas verificadas en el emulador para la demo de Analizar.
class QuizItem {
  const QuizItem({
    required this.assetPath,
    required this.classKey,
    this.gradcamAssetPath,
    this.aiLabel,
    this.aiConfidence,
    this.aiProbabilities,
  });

  final String assetPath;

  /// Clave de la categoria correcta (`glioma`, `meningioma`, ...).
  final String classKey;

  /// Grad-CAM superpuesto ya calculado (asset), si el caso es precalculado.
  final String? gradcamAssetPath;

  /// Prediccion de la IA precalculada al preparar la demo.
  final String? aiLabel;
  final double? aiConfidence;
  final Map<String, double>? aiProbabilities;

  /// Caso con IA + Grad-CAM empaquetados: se revela al instante, sin computar.
  bool get isPrecomputed => gradcamAssetPath != null && aiLabel != null;
}

/// Convierte el manifest generado por `prepare_game_demo.py` en items.
///
/// Formato: lista de objetos con image/classKey y, si es precalculado,
/// gradcam/aiLabel/aiConfidence/probabilities. Entradas invalidas se omiten.
List<QuizItem> parseQuizItemsFromManifest(String jsonText) {
  Object? decoded;
  try {
    decoded = jsonDecode(jsonText);
  } on FormatException {
    return const [];
  }
  if (decoded is! List) return const [];
  final items = <QuizItem>[];
  for (final entry in decoded) {
    if (entry is! Map) continue;
    final image = entry['image'];
    final classKey = entry['classKey'];
    if (image is! String || classKey is! String) continue;
    final gradcam = entry['gradcam'];
    final aiLabel = entry['aiLabel'];
    final aiConfidence = entry['aiConfidence'];
    final rawProbabilities = entry['probabilities'];
    Map<String, double>? probabilities;
    if (rawProbabilities is Map) {
      probabilities = {
        for (final e in rawProbabilities.entries)
          if (e.key is String && e.value is num)
            e.key as String: (e.value as num).toDouble(),
      };
    }
    items.add(
      QuizItem(
        assetPath: image,
        classKey: classKey,
        gradcamAssetPath: gradcam is String ? gradcam : null,
        aiLabel: aiLabel is String ? aiLabel : null,
        aiConfidence: aiConfidence is num ? aiConfidence.toDouble() : null,
        aiProbabilities: probabilities,
      ),
    );
  }
  return items;
}

/// Imagenes de practica: una verificada por clase.
const List<QuizItem> kQuizItems = [
  QuizItem(assetPath: 'assets/game/glioma.jpg', classKey: 'glioma'),
  QuizItem(assetPath: 'assets/game/meningioma.jpg', classKey: 'meningioma'),
  QuizItem(assetPath: 'assets/game/pituitario.jpg', classKey: 'pituitario'),
  QuizItem(assetPath: 'assets/game/no_tumor.jpg', classKey: 'no_tumor'),
];

/// Estado del juego: rondas, puntaje y racha. Sin dependencias de UI.
class QuizGame {
  QuizGame({Random? random, List<QuizItem> items = kQuizItems})
    : _random = random ?? Random(),
      _items = List<QuizItem>.of(items) {
    _queue = List<QuizItem>.of(_items)..shuffle(_random);
    _startRound();
  }

  final Random _random;
  final List<QuizItem> _items;
  late List<QuizItem> _queue;
  int _index = 0;
  List<String> _options = const [];

  int score = 0;
  int streak = 0;
  int bestStreak = 0;
  int answered = 0;
  int correctCount = 0;

  /// Opcion elegida en la ronda actual (null = aun no respondida).
  String? selectedKey;

  /// Resultado de la ultima respuesta (null = sin responder).
  bool? lastCorrect;

  QuizItem get current => _queue[_index];

  /// Las cuatro opciones visibles, en orden mezclado por ronda.
  List<String> get options => List<String>.unmodifiable(_options);

  bool get isAnswered => selectedKey != null;

  double get accuracy => answered == 0 ? 0 : correctCount / answered;

  void _startRound() {
    selectedKey = null;
    lastCorrect = null;
    _options = [for (final info in kQuizClasses) info.key]..shuffle(_random);
  }

  /// Registra una respuesta. Solo la primera cuenta por ronda.
  /// Devuelve si acerto. Acierto: +10 puntos (+5 extra con racha >= 3).
  bool answer(String key) {
    if (isAnswered) {
      return lastCorrect ?? false;
    }
    selectedKey = key;
    lastCorrect = key == current.classKey;
    answered++;
    if (lastCorrect!) {
      correctCount++;
      streak++;
      if (streak > bestStreak) bestStreak = streak;
      score += 10 + (streak >= 3 ? 5 : 0);
    } else {
      streak = 0;
    }
    return lastCorrect!;
  }

  /// Siguiente imagen; al agotar el ciclo vuelve a mezclar el mazo.
  void next() {
    _index++;
    if (_index >= _queue.length) {
      _queue = List<QuizItem>.of(_items)..shuffle(_random);
      _index = 0;
    }
    _startRound();
  }
}
