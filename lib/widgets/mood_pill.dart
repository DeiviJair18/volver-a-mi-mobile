import 'package:material_ui/material_ui.dart';

import '../core/constants.dart';
import '../core/theme.dart';

class MoodPill extends StatelessWidget {
  const MoodPill({
    super.key,
    required this.moodValue,
    this.onTap,
    this.semanticsId = 'btn_mood_pill',
  });

  final String moodValue;
  final VoidCallback? onTap;
  final String semanticsId;

  @override
  Widget build(BuildContext context) {
    final label = AppConstants.moodLabel(moodValue);

    return Semantics(
      identifier: semanticsId,
      label: 'Estado de ánimo actual: $label',
      button: onTap != null,
      child: Material(
        color: AppColors.surfaceLowest,
        borderRadius: BorderRadius.circular(AppRadii.pill),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(AppRadii.pill),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(AppRadii.pill),
              border: Border.all(color: AppColors.outlineVariant),
              boxShadow: const [
                BoxShadow(
                  color: AppColors.softShadow,
                  blurRadius: 10,
                  offset: Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: const BoxDecoration(
                    color: AppColors.accentLime,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    color: AppColors.onSurface,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
