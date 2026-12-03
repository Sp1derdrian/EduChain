import 'package:flutter/material.dart';

import '../../core/localization/app_localizations.dart';

Future<void> showCelebrationDialog(
  BuildContext context, {
  required String title,
  required String message,
  String? detail,
}) {
  return showDialog<void>(
    context: context,
    builder: (_) => CelebrationDialog(
      title: title,
      message: message,
      detail: detail,
    ),
  );
}

class CelebrationDialog extends StatefulWidget {
  const CelebrationDialog({
    required this.title,
    required this.message,
    this.detail,
    super.key,
  });

  final String title;
  final String message;
  final String? detail;

  @override
  State<CelebrationDialog> createState() => _CelebrationDialogState();
}

class _CelebrationDialogState extends State<CelebrationDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _scale;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 720),
    );
    _scale = CurvedAnimation(parent: _controller, curve: Curves.elasticOut);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final strings = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    return Dialog(
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 440),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ScaleTransition(
                scale: _scale,
                child: AnimatedBuilder(
                  animation: _controller,
                  builder: (context, child) => Container(
                    width: 84,
                    height: 84,
                    decoration: BoxDecoration(
                      color: colors.tertiaryContainer,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: colors.tertiary.withValues(
                            alpha: 0.18 + _controller.value * 0.32,
                          ),
                          blurRadius: 10 + _controller.value * 22,
                          spreadRadius: 1 + _controller.value * 4,
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.celebration_rounded,
                      color: colors.onTertiaryContainer,
                      size: 42,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 22),
              Text(
                widget.title,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 10),
              Text(widget.message, textAlign: TextAlign.center),
              if (widget.detail?.isNotEmpty == true) ...[
                const SizedBox(height: 10),
                SelectableText(
                  widget.detail!,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelLarge,
                ),
              ],
              const SizedBox(height: 22),
              FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(strings.text('celebrationContinue')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
