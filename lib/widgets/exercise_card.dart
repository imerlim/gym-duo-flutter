import 'package:flutter/material.dart';
import 'package:lucide_icons_flutter/lucide_icons.dart';

import '../models/workout_models.dart';
import 'accent_palette.dart';

class ExerciseCard extends StatefulWidget {
  const ExerciseCard({
    required super.key,
    required this.exercise,
    required this.palette,
    required this.onPreviewTap,
    required this.onWeightChanged,
    required this.onToggleCompleted,
    this.reorderIndex,
    this.onEditTap,
    this.onDeleteTap,
  });

  final Exercise exercise;
  final AccentPalette palette;
  final VoidCallback onPreviewTap;
  final ValueChanged<double> onWeightChanged;
  final VoidCallback onToggleCompleted;
  final int? reorderIndex;
  final VoidCallback? onEditTap;
  final VoidCallback? onDeleteTap;

  @override
  State<ExerciseCard> createState() => _ExerciseCardState();
}

class _ExerciseCardState extends State<ExerciseCard> {
  late final TextEditingController _weightController;
  late final FocusNode _weightFocusNode;

  @override
  void initState() {
    super.initState();
    _weightController = TextEditingController(
      text: formatWeight(widget.exercise.weightKg),
    );
    _weightFocusNode = FocusNode();
    _weightFocusNode.addListener(_handleFocusChange);
  }

  void _handleFocusChange() {
    if (!_weightFocusNode.hasFocus && mounted) {
      final formatted = formatWeight(widget.exercise.weightKg);
      if (_weightController.text != formatted) {
        _weightController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  @override
  void didUpdateWidget(covariant ExerciseCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.exercise.id != widget.exercise.id) {
      final formatted = formatWeight(widget.exercise.weightKg);
      if (_weightFocusNode.hasFocus) {
        _weightFocusNode.unfocus();
      }
      _weightController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
      return;
    }

    if (oldWidget.exercise.weightKg != widget.exercise.weightKg &&
        !_weightFocusNode.hasFocus) {
      final formatted = formatWeight(widget.exercise.weightKg);
      if (_weightController.text != formatted) {
        _weightController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
  }

  @override
  void dispose() {
    _weightFocusNode.removeListener(_handleFocusChange);
    _weightFocusNode.dispose();
    _weightController.dispose();
    super.dispose();
  }

  void _onWeightTextChanged(String raw) {
    final normalized = raw.trim().replaceAll(',', '.');
    if (normalized.isEmpty) {
      widget.onWeightChanged(0);
      return;
    }
    final parsed = double.tryParse(normalized);
    if (parsed != null && parsed >= 0) {
      widget.onWeightChanged(parsed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ex = widget.exercise;
    final palette = widget.palette;
    final assetPath = ex.assetGifPath;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: ex.completed ? AppColors.cardSubtle : AppColors.card,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: ex.completed ? palette.softBorder : AppColors.border,
        ),
      ),
      child: Row(
        children: <Widget>[
          if (widget.reorderIndex != null) ...<Widget>[
            ReorderableDragStartListener(
              index: widget.reorderIndex!,
              child: const Padding(
                padding: EdgeInsets.only(right: 6, top: 6, bottom: 6),
                child: Icon(
                  LucideIcons.gripVertical,
                  size: 16,
                  color: AppColors.textMuted,
                ),
              ),
            ),
          ],
          GestureDetector(
            onTap: widget.onPreviewTap,
            child: Container(
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: AppColors.background,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: assetPath != null
                  ? Image.asset(
                      assetPath,
                      fit: BoxFit.cover,
                      gaplessPlayback: true,
                      errorBuilder: (context, error, stackTrace) =>
                          _ThumbPlaceholder(palette: palette),
                    )
                  : _ThumbPlaceholder(palette: palette),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Expanded(
                      child: Text(
                        ex.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14.5,
                          fontWeight: FontWeight.w600,
                          color: ex.completed
                              ? AppColors.textSecondary
                              : AppColors.textPrimary,
                          decoration: ex.completed
                              ? TextDecoration.lineThrough
                              : null,
                          decorationColor: AppColors.textMuted,
                        ),
                      ),
                    ),
                    if (widget.onEditTap != null || widget.onDeleteTap != null)
                      PopupMenuButton<String>(
                        padding: EdgeInsets.zero,
                        iconSize: 16,
                        constraints: const BoxConstraints(
                          minWidth: 28,
                          minHeight: 28,
                        ),
                        style: IconButton.styleFrom(
                          padding: EdgeInsets.zero,
                          minimumSize: const Size(28, 28),
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                        color: AppColors.card,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                          side: const BorderSide(color: AppColors.border),
                        ),
                        icon: const Icon(
                          LucideIcons.ellipsisVertical,
                          size: 16,
                          color: AppColors.textSecondary,
                        ),
                        onSelected: (value) {
                          if (value == 'edit') {
                            widget.onEditTap?.call();
                          } else if (value == 'delete') {
                            widget.onDeleteTap?.call();
                          }
                        },
                        itemBuilder: (context) => <PopupMenuEntry<String>>[
                          if (widget.onEditTap != null)
                            const PopupMenuItem<String>(
                              value: 'edit',
                              height: 40,
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    LucideIcons.pencil,
                                    size: 15,
                                    color: AppColors.textPrimary,
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Editar',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          if (widget.onDeleteTap != null)
                            const PopupMenuItem<String>(
                              value: 'delete',
                              height: 40,
                              child: Row(
                                children: <Widget>[
                                  Icon(
                                    LucideIcons.trash2,
                                    size: 15,
                                    color: Color(0xFFF87171),
                                  ),
                                  SizedBox(width: 8),
                                  Text(
                                    'Excluir',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: Color(0xFFF87171),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                        ],
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(
                  '${ex.muscleGroup} • ${ex.sets}×${ex.reps}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 12,
                    color: AppColors.textSecondary,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: <Widget>[
                    const Text(
                      'Carga',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(width: 8),
                    SizedBox(
                      width: 74,
                      height: 34,
                      child: TextField(
                        controller: _weightController,
                        focusNode: _weightFocusNode,
                        keyboardType: const TextInputType.numberWithOptions(
                          decimal: true,
                        ),
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: AppColors.textPrimary,
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 7,
                          ),
                          filled: true,
                          fillColor: AppColors.background,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: const BorderSide(
                              color: AppColors.border,
                            ),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(10),
                            borderSide: BorderSide(color: palette.primary),
                          ),
                        ),
                        onChanged: _onWeightTextChanged,
                      ),
                    ),
                    const SizedBox(width: 6),
                    const Text(
                      'kg',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          InkWell(
            onTap: widget.onToggleCompleted,
            borderRadius: BorderRadius.circular(16),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 160),
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: ex.completed ? palette.primary : AppColors.background,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: ex.completed
                      ? palette.primary
                      : AppColors.borderStrong,
                  width: 2,
                ),
              ),
              child: Icon(
                LucideIcons.check,
                size: 24,
                color: ex.completed ? palette.onPrimary : Colors.transparent,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ThumbPlaceholder extends StatelessWidget {
  const _ThumbPlaceholder({required this.palette});

  final AccentPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        Icon(LucideIcons.play, size: 18, color: palette.light),
        const SizedBox(height: 2),
        const Text(
          'GIF',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w600,
            color: AppColors.textMuted,
          ),
        ),
      ],
    );
  }
}
