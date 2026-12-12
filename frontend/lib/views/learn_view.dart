import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:image_picker/image_picker.dart' show XFile;
import 'package:provider/provider.dart';

import '../core/formatting.dart';
import '../core/quiz_game.dart';
import '../core/theme.dart';
import '../data/models/prediction_model.dart';
import '../data/repositories/prediction_repository.dart';
import '../data/services/onnx_predictor.dart';
import '../viewmodels/system_status_viewmodel.dart';
import '../widgets/gradcam_comparison.dart';
import '../widgets/section_header.dart';
import '../widgets/system_status_card.dart';

/// Pantalla "Aprender": minijuego educativo que fusiona la antigua pantalla
/// Info (fichas de las 4 clases + diagnostico del despliegue) con practica
/// visual guiada para estudiantes.
///
/// Flujo pedagogico: primero el estudiante mira la MRI y elige una categoria
/// con su propio ojo; recien despues puede revelar que diria la IA (modelo
/// local ONNX, el mismo del modo offline). Es un simulador educativo con
/// imagenes de un dataset publico, no una herramienta diagnostica.
class LearnView extends StatefulWidget {
  const LearnView({super.key});

  @override
  State<LearnView> createState() => _LearnViewState();
}

class _LearnViewState extends State<LearnView> {
  QuizGame _game = QuizGame();
  final OnnxPredictor _predictor = OnnxPredictor();

  PredictionModel? _aiPrediction;
  Uri? _aiGradcamUrl;
  String? _aiGradcamAsset;
  XFile? _aiOriginalImage;
  bool _aiOnline = false;
  bool _aiLoading = false;
  String? _aiError;

  @override
  void initState() {
    super.initState();
    _loadManifest();
  }

  /// Carga los casos precalculados (manifest generado con
  /// `prepare_game_demo.py`): imagen + prediccion + Grad-CAM ya calculados,
  /// para revelar la IA al instante sin computar en caliente. Si el
  /// manifest falta, se juega con las 4 imagenes clasicas de respaldo.
  Future<void> _loadManifest() async {
    try {
      final raw = await rootBundle.loadString('assets/game/manifest.json');
      final items = parseQuizItemsFromManifest(raw);
      if (items.length >= 4 && mounted) {
        setState(() => _game = QuizGame(items: items));
      }
    } catch (_) {
      // Respaldo: se quedan los 4 items por defecto de quiz_game.dart.
    }
  }

  /// Revela la prediccion de la IA sobre la imagen de practica.
  ///
  /// Si el caso es precalculado, la respuesta (prediccion + Grad-CAM) ya viene
  /// empaquetada y se muestra al instante. Solo para un item sin precalcular
  /// se intenta en linea (POST /predict con Grad-CAM) y, si falla, el ONNX
  /// local sin Grad-CAM.
  Future<void> _revealAi() async {
    if (_aiLoading || _aiPrediction != null) return;
    final item = _game.current;
    if (item.isPrecomputed) {
      setState(() {
        _aiPrediction = PredictionModel(
          label: item.aiLabel!,
          confidence: item.aiConfidence ?? 0,
          probabilities: item.aiProbabilities ?? const {},
          modelVersion: 'mobilenetv3-precalculado',
          inferenceMs: 0,
        );
        _aiGradcamAsset = item.gradcamAssetPath;
        _aiGradcamUrl = null;
        _aiOnline = false;
      });
      return;
    }
    setState(() {
      _aiLoading = true;
      _aiError = null;
    });
    try {
      final bytes = (await rootBundle.load(
        _game.current.assetPath,
      )).buffer.asUint8List();
      final original = XFile.fromData(
        bytes,
        name: 'practica.jpg',
        mimeType: 'image/jpeg',
      );
      PredictionModel prediction;
      Uri? gradcamUrl;
      var online = false;
      final repository = PredictionRepository();
      try {
        prediction = await repository.classify(original);
        online = true;
        final path = prediction.gradcamPath;
        if (path != null) {
          gradcamUrl = repository.resolveStaticPath(path);
        }
      } catch (_) {
        prediction = await _predictor.predict(bytes);
      } finally {
        repository.dispose();
      }
      if (!mounted) return;
      setState(() {
        _aiPrediction = prediction;
        _aiGradcamUrl = gradcamUrl;
        _aiOriginalImage = original;
        _aiOnline = online;
      });
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _aiError =
            'No se pudo ejecutar el modelo (ni en línea ni en local) en este '
            'dispositivo. El juego sigue funcionando sin IA.',
      );
    } finally {
      if (mounted) setState(() => _aiLoading = false);
    }
  }

  void _next() {
    setState(() {
      _game.next();
      _aiPrediction = null;
      _aiGradcamUrl = null;
      _aiGradcamAsset = null;
      _aiOriginalImage = null;
      _aiOnline = false;
      _aiError = null;
      _aiLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final current = _game.current;
    final correctInfo = quizClassByKey(current.classKey);
    final answered = _game.isAnswered;

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.lg),
      children: [
        const SectionHeader(
          icon: Icons.sports_esports_outlined,
          title: 'Practica con el ojo',
          subtitle:
              'Mira la MRI, elige una de las 4 categorías y recién después '
              'mira qué dijo la IA. Aprender a mirar antes que a delegar.',
        ),
        const SizedBox(height: AppSpacing.md),
        _ScoreRow(game: _game),
        const SizedBox(height: AppSpacing.md),
        Card(
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Container(
                height: 230,
                color: Colors.black87,
                child: Image.asset(
                  current.assetPath,
                  fit: BoxFit.contain,
                  semanticLabel: 'Imagen MRI de practica',
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(AppSpacing.lg),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      answered
                          ? 'Resultado de la ronda'
                          : '¿Qué categoría es esta MRI?',
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.md),
                    _OptionsGrid(
                      options: _game.options,
                      selectedKey: _game.selectedKey,
                      correctKey: current.classKey,
                      onSelect: answered
                          ? null
                          : (key) => setState(() => _game.answer(key)),
                    ),
                    if (answered) ...[
                      const SizedBox(height: AppSpacing.md),
                      _FeedbackCard(
                        correct: _game.lastCorrect ?? false,
                        correctInfo: correctInfo,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      _AiReveal(
                        prediction: _aiPrediction,
                        online: _aiOnline,
                        gradcamUrl: _aiGradcamUrl,
                        gradcamAsset: _aiGradcamAsset,
                        originalImage: _aiOriginalImage,
                        precomputed: current.isPrecomputed,
                        loading: _aiLoading,
                        error: _aiError,
                        correctKey: current.classKey,
                        onReveal: _revealAi,
                      ),
                      const SizedBox(height: AppSpacing.md),
                      FilledButton.icon(
                        onPressed: _next,
                        icon: const Icon(Icons.arrow_forward),
                        label: const Text('Siguiente imagen'),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: AppSpacing.xl),
        const SectionHeader(
          icon: Icons.menu_book_outlined,
          title: 'Las cuatro clases',
          subtitle: 'Toca una categoría para ver su ficha (sin ocupar espacio)',
        ),
        const SizedBox(height: AppSpacing.md),
        _ClassChips(onTap: (info) => _showClassInfoSheet(context, info)),
        const _ResponsibleNote(),
        const SizedBox(height: AppSpacing.xl),
        const SectionHeader(
          icon: Icons.cloud_done_outlined,
          title: 'Diagnóstico del despliegue',
          subtitle: 'Comprueba la versión y el estado del backend en Render',
        ),
        const SizedBox(height: AppSpacing.md),
        Consumer<SystemStatusViewModel>(
          builder: (context, viewModel, _) =>
              SystemStatusCard(viewModel: viewModel),
        ),
        const SizedBox(height: AppSpacing.md),
        const Text(
          'Imágenes de práctica: Brain Tumor MRI Dataset (Nickparvar), CC BY 4.0. '
          'Son imágenes públicas de ejemplo, no estudios de pacientes.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 11.5, color: AppTheme.muted, height: 1.4),
        ),
      ],
    );
  }
}

class _ScoreRow extends StatelessWidget {
  const _ScoreRow({required this.game});

  final QuizGame game;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _StatChip(
          icon: Icons.star_outline,
          label: 'Puntos',
          value: '${game.score}',
        ),
        const SizedBox(width: AppSpacing.sm),
        _StatChip(
          icon: Icons.local_fire_department_outlined,
          label: 'Racha',
          value: '${game.streak}',
        ),
        const SizedBox(width: AppSpacing.sm),
        _StatChip(
          icon: Icons.check_circle_outline,
          label: 'Aciertos',
          value: '${game.correctCount}/${game.answered}',
        ),
      ],
    );
  }
}

class _StatChip extends StatelessWidget {
  const _StatChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md,
          vertical: AppSpacing.sm,
        ),
        decoration: BoxDecoration(
          color: AppTheme.soft,
          borderRadius: BorderRadius.circular(AppRadius.md),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 18, color: AppTheme.primary),
            const SizedBox(width: AppSpacing.xs),
            Flexible(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  '$label: $value',
                  maxLines: 1,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _OptionsGrid extends StatelessWidget {
  const _OptionsGrid({
    required this.options,
    required this.selectedKey,
    required this.correctKey,
    required this.onSelect,
  });

  final List<String> options;
  final String? selectedKey;
  final String correctKey;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    return GridView.count(
      crossAxisCount: 2,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisSpacing: AppSpacing.sm,
      mainAxisSpacing: AppSpacing.sm,
      childAspectRatio: 2.4,
      children: [for (final key in options) _optionButton(context, key)],
    );
  }

  Widget _optionButton(BuildContext context, String key) {
    final isCorrect = key == correctKey;
    final isSelected = key == selectedKey;
    final answered = selectedKey != null;
    Color? background;
    Color foreground = AppTheme.classColor(key);
    if (answered && isCorrect) {
      background = AppTheme.successSoft;
      foreground = AppTheme.success;
    } else if (answered && isSelected && !isCorrect) {
      background = AppTheme.errorSoft;
      foreground = AppTheme.error;
    }
    return OutlinedButton(
      onPressed: onSelect == null ? null : () => onSelect!(key),
      style: OutlinedButton.styleFrom(
        backgroundColor: background,
        foregroundColor: foreground,
        side: BorderSide(
          color: foreground,
          width: answered && (isCorrect || isSelected) ? 2 : 1,
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (answered && isCorrect) ...[
            const Icon(Icons.check_circle_outlined, size: 18),
            const SizedBox(width: AppSpacing.xs),
          ],
          if (answered && isSelected && !isCorrect) ...[
            const Icon(Icons.cancel_outlined, size: 18),
            const SizedBox(width: AppSpacing.xs),
          ],
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                className(key),
                maxLines: 1,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _FeedbackCard extends StatelessWidget {
  const _FeedbackCard({required this.correct, required this.correctInfo});

  final bool correct;
  final QuizClassInfo correctInfo;

  @override
  Widget build(BuildContext context) {
    final color = correct ? AppTheme.success : AppTheme.error;
    final background = correct ? AppTheme.successSoft : AppTheme.errorSoft;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                correct ? Icons.emoji_events_outlined : Icons.school_outlined,
                color: color,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  correct
                      ? '¡Correcto! Buen ojo.'
                      : 'No era esa. La correcta es ${correctInfo.title}.',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            correctInfo.body,
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppTheme.onSurface,
            ),
          ),
        ],
      ),
    );
  }
}

class _AiReveal extends StatelessWidget {
  const _AiReveal({
    required this.prediction,
    required this.online,
    required this.gradcamUrl,
    required this.gradcamAsset,
    required this.originalImage,
    required this.precomputed,
    required this.loading,
    required this.error,
    required this.correctKey,
    required this.onReveal,
  });

  final PredictionModel? prediction;

  /// true si la prediccion vino del backend (con Grad-CAM); false si es local.
  final bool online;
  final Uri? gradcamUrl;

  /// Grad-CAM precalculado empaquetado con el caso (sin computar en caliente).
  final String? gradcamAsset;
  final XFile? originalImage;

  /// true si este caso ya trae su analisis empaquetado en el APK.
  final bool precomputed;
  final bool loading;
  final String? error;
  final String correctKey;
  final VoidCallback onReveal;

  @override
  Widget build(BuildContext context) {
    if (prediction == null && error == null) {
      return OutlinedButton.icon(
        onPressed: loading ? null : onReveal,
        icon: loading
            ? const SizedBox(
                width: 18,
                height: 18,
                child: CircularProgressIndicator(strokeWidth: 2),
              )
            : const Icon(Icons.smart_toy_outlined),
        label: Text(
          loading
              ? 'Analizando con IA…'
              : precomputed
              ? 'Ver análisis de la IA (precalculado, al instante)'
              : '¿Qué dijo la IA? (con Grad-CAM si hay conexión)',
        ),
      );
    }
    if (error != null) {
      return Text(
        error!,
        style: const TextStyle(
          color: AppTheme.warning,
          fontSize: 13,
          height: 1.4,
        ),
      );
    }
    final pred = prediction!;
    final matched = pred.label == correctKey;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.infoSoft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(Icons.smart_toy_outlined, color: AppTheme.primary),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Text(
                  'La IA dijo: ${className(pred.label)} · '
                  '${pred.confidencePercent.toStringAsFixed(1)} %',
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    color: AppTheme.primary,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.sm,
                  vertical: AppSpacing.xs,
                ),
                decoration: BoxDecoration(
                  color: AppTheme.primary,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
                child: Text(
                  gradcamAsset != null
                      ? 'Precalculado · Grad-CAM'
                      : online
                      ? 'En línea + Grad-CAM'
                      : 'Local ONNX',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.sm),
          Text(
            matched
                ? 'Coincidió con la categoría real de esta imagen de ejemplo. '
                      'Mira abajo en qué zonas se fijó (Grad-CAM).'
                : 'La IA también se equivocó aquí: por eso primero miras tú '
                      'y la IA solo apoya. Compara su respuesta y su Grad-CAM '
                      'con la categoría correcta.',
            style: const TextStyle(
              fontSize: 13.5,
              height: 1.45,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          _ProbabilityBars(prediction: pred, correctKey: correctKey),
          const SizedBox(height: AppSpacing.md),
          if (gradcamAsset != null)
            Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                ClipRRect(
                  borderRadius: BorderRadius.circular(AppRadius.md),
                  child: Image.asset(
                    gradcamAsset!,
                    height: 240,
                    width: double.infinity,
                    fit: BoxFit.cover,
                    semanticLabel: 'Mapa Grad-CAM precalculado',
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                const Text(
                  'Grad-CAM precalculado al preparar la demo: las zonas '
                  'rojas/amarillas son las que más activaron la predicción. '
                  'No es una certeza de diagnóstico.',
                  style: TextStyle(
                    fontSize: 11.5,
                    color: AppTheme.muted,
                    height: 1.35,
                  ),
                ),
              ],
            )
          else if (online && gradcamUrl != null)
            GradCamComparison(
              gradcamUrl: gradcamUrl!,
              originalImage: originalImage,
              height: 240,
            )
          else if (online)
            const Text(
              'El servidor respondió sin mapa Grad-CAM para esta imagen.',
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.muted,
                height: 1.4,
              ),
            )
          else
            const Text(
              'Sin servidor disponible: predicción local sin mapa Grad-CAM '
              '(en la pestaña Analizar, en línea, sí se genera).',
              style: TextStyle(
                fontSize: 12.5,
                color: AppTheme.muted,
                height: 1.4,
              ),
            ),
        ],
      ),
    );
  }
}

/// Barras de probabilidad por clase: ayuda visual para ver que tan segura
/// estaba la IA y entre que categorias dudaba (sin cargar las 4 fichas).
class _ProbabilityBars extends StatelessWidget {
  const _ProbabilityBars({required this.prediction, required this.correctKey});

  final PredictionModel prediction;
  final String correctKey;

  @override
  Widget build(BuildContext context) {
    const order = ['glioma', 'meningioma', 'pituitario', 'no_tumor'];
    return Column(
      children: [
        for (final key in order)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Row(
              children: [
                SizedBox(
                  width: 118,
                  child: Text(
                    className(key),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: prediction.label == key
                          ? FontWeight.w700
                          : FontWeight.w400,
                      color: AppTheme.onSurface,
                    ),
                  ),
                ),
                Expanded(
                  child: LinearProgressIndicator(
                    value: (prediction.probabilities[key] ?? 0).clamp(0.0, 1.0),
                    minHeight: 8,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                    color: AppTheme.classColor(key),
                    backgroundColor: AppTheme.border,
                  ),
                ),
                const SizedBox(width: AppSpacing.sm),
                SizedBox(
                  width: 46,
                  child: Text(
                    '${((prediction.probabilities[key] ?? 0) * 100).toStringAsFixed(1)} %',
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      fontSize: 12.5,
                      color: AppTheme.muted,
                    ),
                  ),
                ),
                if (key == correctKey)
                  const Padding(
                    padding: EdgeInsets.only(left: AppSpacing.xs),
                    child: Icon(
                      Icons.check_circle_outlined,
                      size: 16,
                      color: AppTheme.success,
                    ),
                  ),
              ],
            ),
          ),
      ],
    );
  }
}

/// Fila sutil de accesos a las fichas de las 4 clases: un toque abre el
/// modal con la explicacion, sin ocupar media pantalla como antes.
class _ClassChips extends StatelessWidget {
  const _ClassChips({required this.onTap});

  final ValueChanged<QuizClassInfo> onTap;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.sm,
      runSpacing: AppSpacing.sm,
      children: [
        for (final info in kQuizClasses)
          ActionChip(
            avatar: Icon(
              info.icon,
              size: 18,
              color: AppTheme.classColor(info.key),
            ),
            label: Text(info.title),
            labelStyle: TextStyle(
              fontWeight: FontWeight.w600,
              color: AppTheme.classColor(info.key),
            ),
            side: BorderSide(color: AppTheme.classColor(info.key)),
            onPressed: () => onTap(info),
          ),
      ],
    );
  }
}

/// Modal inferior con la ficha de una clase: aparece con un toque y se
/// cierra volviendo al juego.
void _showClassInfoSheet(BuildContext context, QuizClassInfo info) {
  final color = AppTheme.classColor(info.key);
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    builder: (sheetContext) => Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.xl,
        AppSpacing.sm,
        AppSpacing.xl,
        AppSpacing.xl,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(info.icon, color: color, size: 24),
              ),
              const SizedBox(width: AppSpacing.md),
              Expanded(
                child: Text(
                  info.title,
                  style: Theme.of(sheetContext).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: color,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text(
            info.body,
            style: const TextStyle(
              fontSize: 14,
              height: 1.5,
              color: AppTheme.onSurface,
            ),
          ),
          const SizedBox(height: AppSpacing.lg),
          FilledButton(
            onPressed: () => Navigator.of(sheetContext).pop(),
            child: const Text('Seguir jugando'),
          ),
        ],
      ),
    ),
  );
}

class _ResponsibleNote extends StatelessWidget {
  const _ResponsibleNote();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppTheme.soft,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(Icons.health_and_safety_outlined, color: AppTheme.primary),
          SizedBox(width: AppSpacing.md),
          Expanded(
            child: Text(
              'Esto es práctica con imágenes públicas de ejemplo. Ante '
              'cualquier hallazgo real, acude siempre a un especialista. '
              'Esta app es un apoyo académico, no un diagnóstico.',
              style: TextStyle(
                fontSize: 13,
                color: AppTheme.muted,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
