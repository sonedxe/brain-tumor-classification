import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart' show XFile;

import '../core/theme.dart';

/// Comparador interactivo entre la MRI original y el mapa Grad-CAM.
///
/// En la prediccion online se conserva la imagen local seleccionada, por lo
/// que se puede mostrar el antes/despues sin subir datos extra al backend.
/// En el historial no hay original disponible y el widget degrada a la vista
/// del Grad-CAM sola.
class GradCamComparison extends StatefulWidget {
  const GradCamComparison({
    super.key,
    required this.gradcamUrl,
    this.originalImage,
    this.height = 300,
  });

  final Uri gradcamUrl;
  final XFile? originalImage;
  final double height;

  @override
  State<GradCamComparison> createState() => _GradCamComparisonState();
}

class _GradCamComparisonState extends State<GradCamComparison> {
  double _position = 0.5;
  Uint8List? _originalBytes;
  bool _loadingOriginal = false;

  @override
  void initState() {
    super.initState();
    _loadOriginal();
  }

  @override
  void didUpdateWidget(covariant GradCamComparison oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.originalImage?.path != widget.originalImage?.path) {
      _loadOriginal();
    }
  }

  Future<void> _loadOriginal() async {
    final image = widget.originalImage;
    if (image == null) {
      setState(() {
        _originalBytes = null;
        _loadingOriginal = false;
      });
      return;
    }
    setState(() => _loadingOriginal = true);
    try {
      final bytes = await image.readAsBytes();
      if (!mounted) return;
      setState(() {
        _originalBytes = bytes;
        _loadingOriginal = false;
      });
    } on Exception {
      if (!mounted) return;
      setState(() {
        _originalBytes = null;
        _loadingOriginal = false;
      });
    }
  }

  void _updateFromLocal(Offset localPosition, double width) {
    setState(() {
      _position = (localPosition.dx / width).clamp(0.02, 0.98);
    });
  }

  @override
  Widget build(BuildContext context) {
    final hasOriginal = _originalBytes != null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          label: 'Comparador de MRI original y mapa Grad-CAM',
          hint: hasOriginal
              ? 'Arrastra horizontalmente para comparar las dos imágenes'
              : 'Visualización del mapa de calor',
          child: ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.md),
            child: SizedBox(
              height: widget.height,
              child: LayoutBuilder(
                builder: (context, constraints) {
                  return GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onHorizontalDragUpdate: hasOriginal
                        ? (details) => _updateFromLocal(
                              details.localPosition,
                              constraints.maxWidth,
                            )
                        : null,
                    onTapDown: hasOriginal
                        ? (details) => _updateFromLocal(
                              details.localPosition,
                              constraints.maxWidth,
                            )
                        : null,
                    child: Stack(
                      fit: StackFit.expand,
                      children: [
                        if (hasOriginal)
                          Image.memory(
                            _originalBytes!,
                            fit: BoxFit.cover,
                            semanticLabel: 'MRI original',
                          )
                        else
                          const ColoredBox(
                            color: Color(0xFF0B1620),
                            child: Center(
                              child: Text(
                                'Original no disponible en este dispositivo',
                                style: TextStyle(color: Colors.white70),
                              ),
                            ),
                          ),
                        if (hasOriginal)
                          ClipRect(
                            clipper: _RightClipper(_position),
                            child: _GradcamImage(url: widget.gradcamUrl),
                          )
                        else
                          _GradcamImage(url: widget.gradcamUrl),
                        if (hasOriginal) ...[
                          _Legend(
                            alignment: Alignment.topLeft,
                            label: 'MRI original',
                            color: Colors.black54,
                          ),
                          _Legend(
                            alignment: Alignment.topRight,
                            label: 'Grad-CAM',
                            color: AppTheme.accent.withValues(alpha: 0.90),
                          ),
                          Positioned(
                            left: constraints.maxWidth * _position - 1,
                            top: 0,
                            bottom: 0,
                            child: Container(
                              width: 2,
                              color: Colors.white.withValues(alpha: 0.92),
                            ),
                          ),
                          Positioned(
                            left: constraints.maxWidth * _position - 20,
                            top: widget.height / 2 - 20,
                            child: Container(
                              width: 40,
                              height: 40,
                              decoration: BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                                boxShadow: [
                                  BoxShadow(
                                    color: Colors.black.withValues(alpha: 0.28),
                                    blurRadius: 10,
                                    offset: const Offset(0, 3),
                                  ),
                                ],
                              ),
                              child: const Icon(
                                Icons.drag_indicator,
                                size: 20,
                                color: AppTheme.primary,
                              ),
                            ),
                          ),
                        ],
                        if (_loadingOriginal && !hasOriginal)
                          const Center(child: CircularProgressIndicator()),
                      ],
                    ),
                  );
                },
              ),
            ),
          ),
        ),
        const SizedBox(height: AppSpacing.sm),
        Text(
          hasOriginal
              ? 'Arrastra la línea para comparar la MRI con la zona que activó el modelo.'
              : 'Visualización Grad-CAM generada por el backend.',
          style: const TextStyle(
            color: AppTheme.muted,
            fontSize: 11.5,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

class _GradcamImage extends StatelessWidget {
  const _GradcamImage({required this.url});

  final Uri url;

  @override
  Widget build(BuildContext context) {
    return Image.network(
      url.toString(),
      fit: BoxFit.cover,
      errorBuilder: (_, _, _) => const ColoredBox(
        color: Color(0xFF0B1620),
        child: Center(
          child: Text(
            'No se pudo cargar el Grad-CAM',
            style: TextStyle(color: Colors.white70),
          ),
        ),
      ),
      loadingBuilder: (context, child, progress) {
        if (progress == null) return child;
        return const ColoredBox(
          color: Color(0xFF0B1620),
          child: Center(child: CircularProgressIndicator()),
        );
      },
    );
  }
}

class _Legend extends StatelessWidget {
  const _Legend({
    required this.alignment,
    required this.label,
    required this.color,
  });

  final Alignment alignment;
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: alignment,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.sm),
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.sm,
            vertical: AppSpacing.xs,
          ),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            label,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ),
    );
  }
}

class _RightClipper extends CustomClipper<Rect> {
  const _RightClipper(this.fraction);

  final double fraction;

  @override
  Rect getClip(Size size) {
    return Rect.fromLTRB(size.width * fraction, 0, size.width, size.height);
  }

  @override
  bool shouldReclip(covariant _RightClipper oldClipper) =>
      oldClipper.fraction != fraction;
}
