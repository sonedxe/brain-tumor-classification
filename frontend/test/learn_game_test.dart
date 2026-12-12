import 'dart:math';

import 'package:brain_tumor_classification/core/quiz_game.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('QuizGame (minijuego Aprender)', () {
    test('el ciclo contiene las 4 clases exactamente una vez', () {
      final game = QuizGame(random: Random(7));
      final seen = <String>{};
      for (var i = 0; i < kQuizItems.length; i++) {
        seen.add(game.current.classKey);
        game.next();
      }
      expect(seen, hasLength(4));
      expect(
        seen,
        containsAll(<String>['glioma', 'meningioma', 'pituitario', 'no_tumor']),
      );
    });

    test('las opciones siempre son las 4 clases distintas', () {
      final game = QuizGame(random: Random(11));
      for (var i = 0; i < 5; i++) {
        expect(game.options, hasLength(4));
        expect(game.options.toSet(), hasLength(4));
        game.next();
      }
    });

    test('acierto suma 10 y la segunda respuesta de la ronda se ignora', () {
      final game = QuizGame(random: Random(3));
      final correct = game.current.classKey;
      final wrong = game.options.firstWhere((k) => k != correct);

      expect(game.answer(correct), isTrue);
      expect(game.score, 10);
      expect(game.streak, 1);
      expect(game.correctCount, 1);
      expect(game.accuracy, 1.0);

      expect(
        game.answer(wrong),
        isTrue,
        reason: 'la ronda ya estaba respondida',
      );
      expect(game.score, 10);
      expect(game.answered, 1);
    });

    test('fallo avisa, resetea la racha y no suma', () {
      final game = QuizGame(random: Random(5));
      game.answer(game.current.classKey);
      game.next();

      final wrong = game.options.firstWhere((k) => k != game.current.classKey);
      expect(game.answer(wrong), isFalse);
      expect(game.streak, 0);
      expect(game.correctCount, 1);
      expect(game.answered, 2);
      expect(game.accuracy, 0.5);
    });

    test('parsea el manifest precalculado y omite entradas invalidas', () {
      const manifest = '''
      [
        {"id":"case01","classKey":"glioma","image":"assets/game/cases/case01.jpg",
         "gradcam":"assets/game/cases/case01_gradcam.jpg","aiLabel":"glioma",
         "aiConfidence":0.99,"probabilities":{"glioma":0.99,"no_tumor":0.01}},
        {"classKey":"meningioma"},
        {"image":"assets/game/cases/case06.jpg","classKey":"meningioma",
         "gradcam":"assets/game/cases/case06_gradcam.jpg","aiLabel":"no_tumor",
         "aiConfidence":0.789,"probabilities":{"meningioma":0.15,"no_tumor":0.789}}
      ]
      ''';
      final items = parseQuizItemsFromManifest(manifest);
      expect(items, hasLength(2));
      expect(items[0].isPrecomputed, isTrue);
      expect(items[0].aiConfidence, closeTo(0.99, 1e-9));
      expect(items[1].aiLabel, 'no_tumor');
      expect(parseQuizItemsFromManifest('no-json'), isEmpty);
      expect(parseQuizItemsFromManifest('{}'), isEmpty);
    });

    test('racha de 3 da bono: 10 + 10 + 15 = 35 puntos', () {
      final game = QuizGame(random: Random(9));
      for (var i = 0; i < 3; i++) {
        game.answer(game.current.classKey);
        if (i < 2) game.next();
      }
      expect(game.streak, 3);
      expect(game.bestStreak, 3);
      expect(game.score, 35);
    });
  });
}
