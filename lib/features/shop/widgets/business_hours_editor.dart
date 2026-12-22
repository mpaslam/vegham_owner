import 'package:flutter/material.dart';

import '../../../core/constants/app_constants.dart';
import '../../../core/theme/app_colors.dart';
import '../models/business_hours_model.dart';

/// Interactive 7-day business hours editor with Open/Closed switches and 12h time pickers.
class BusinessHoursEditor extends StatelessWidget {
  const BusinessHoursEditor({
    super.key,
    required this.businessHours,
    required this.onChanged,
    this.enabled = true,
    this.showValidationErrors = false,
  });

  final BusinessHoursModel businessHours;
  final ValueChanged<BusinessHoursModel> onChanged;
  final bool enabled;
  final bool showValidationErrors;

  Future<void> _pickTime({
    required BuildContext context,
    required String dayKey,
    required DaySchedule current,
    required bool isOpening,
  }) async {
    if (!enabled || !current.isOpen) return;

    final initialTime = isOpening
        ? (current.openTimeOfDay ?? const TimeOfDay(hour: 9, minute: 0))
        : (current.closeTimeOfDay ?? const TimeOfDay(hour: 21, minute: 0));

    final picked = await showTimePicker(
      context: context,
      initialTime: initialTime,
      builder: (pickerContext, child) {
        return Theme(
          data: Theme.of(pickerContext).copyWith(
            colorScheme: Theme.of(pickerContext).colorScheme.copyWith(
              primary: AppColors.primary,
              onPrimary: AppColors.onPrimary,
              surface: AppColors.surface,
              onSurface: AppColors.textPrimary,
            ),
          ),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );

    if (picked == null) return;

    final formatted24 = DaySchedule.format24Hour(picked);
    final updated = isOpening
        ? current.copyWith(openTime: formatted24)
        : current.copyWith(closeTime: formatted24);

    onChanged(businessHours.copyWithDay(dayKey, updated));
  }

  void _toggleDay(String dayKey, DaySchedule current, bool isOpen) {
    if (!enabled) return;
    final updated = isOpen
        ? DaySchedule(
            isOpen: true,
            openTime: current.openTime ?? '09:00',
            closeTime: current.closeTime ?? '21:00',
          )
        : const DaySchedule(isOpen: false);
    onChanged(businessHours.copyWithDay(dayKey, updated));
  }

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Container(
      padding: const EdgeInsets.all(AppConstants.paddingMd),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppConstants.radiusLg),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Icon(
                Icons.schedule_rounded,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: AppConstants.paddingSm),
              Expanded(
                child: Text(
                  'Business Hours',
                  style: textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
              Text(
                '7-Day Schedule',
                style: textTheme.bodySmall?.copyWith(
                  color: AppColors.textMuted,
                  fontSize: 11,
                ),
              ),
            ],
          ),
          const SizedBox(height: AppConstants.paddingSm),
          const Divider(height: 1, color: AppColors.divider),
          const SizedBox(height: AppConstants.paddingSm),
          for (var i = 0; i < kBusinessWeekDays.length; i++) ...[
            _DayScheduleRow(
              dayKey: kBusinessWeekDays[i],
              dayLabel: kBusinessWeekDayLabels[kBusinessWeekDays[i]]!,
              schedule: businessHours[kBusinessWeekDays[i]],
              enabled: enabled,
              showValidationError: showValidationErrors,
              onToggle: (val) => _toggleDay(
                kBusinessWeekDays[i],
                businessHours[kBusinessWeekDays[i]],
                val,
              ),
              onPickOpen: () => _pickTime(
                context: context,
                dayKey: kBusinessWeekDays[i],
                current: businessHours[kBusinessWeekDays[i]],
                isOpening: true,
              ),
              onPickClose: () => _pickTime(
                context: context,
                dayKey: kBusinessWeekDays[i],
                current: businessHours[kBusinessWeekDays[i]],
                isOpening: false,
              ),
            ),
            if (i < kBusinessWeekDays.length - 1)
              const Divider(height: 1, color: AppColors.divider),
          ],
        ],
      ),
    );
  }
}

class _DayScheduleRow extends StatelessWidget {
  const _DayScheduleRow({
    required this.dayKey,
    required this.dayLabel,
    required this.schedule,
    required this.enabled,
    required this.showValidationError,
    required this.onToggle,
    required this.onPickOpen,
    required this.onPickClose,
  });

  final String dayKey;
  final String dayLabel;
  final DaySchedule schedule;
  final bool enabled;
  final bool showValidationError;
  final ValueChanged<bool> onToggle;
  final VoidCallback onPickOpen;
  final VoidCallback onPickClose;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final errorText = showValidationError ? schedule.validate(dayLabel) : null;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  dayLabel,
                  style: textTheme.bodyMedium?.copyWith(
                    color: schedule.isOpen
                        ? AppColors.textPrimary
                        : AppColors.textMuted,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              Text(
                schedule.isOpen ? 'Open' : 'Closed',
                style: textTheme.bodySmall?.copyWith(
                  color: schedule.isOpen
                      ? AppColors.primary
                      : AppColors.textMuted,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(width: 6),
              Switch.adaptive(
                value: schedule.isOpen,
                activeThumbColor: Colors.white,
                activeTrackColor: AppColors.primary,
                onChanged: enabled ? onToggle : null,
              ),
            ],
          ),
          if (schedule.isOpen) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: _TimeSelectorChip(
                    label: 'Opens',
                    value: DaySchedule.format12Hour(schedule.openTime),
                    enabled: enabled,
                    hasError: errorText != null &&
                        (schedule.openTime?.isEmpty ?? true),
                    onTap: onPickOpen,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 8),
                  child: Text(
                    '–',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                Expanded(
                  child: _TimeSelectorChip(
                    label: 'Closes',
                    value: DaySchedule.format12Hour(schedule.closeTime),
                    enabled: enabled,
                    hasError: errorText != null,
                    onTap: onPickClose,
                  ),
                ),
              ],
            ),
          ],
          if (errorText != null) ...[
            const SizedBox(height: 6),
            Text(
              errorText,
              style: textTheme.bodySmall?.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _TimeSelectorChip extends StatelessWidget {
  const _TimeSelectorChip({
    required this.label,
    required this.value,
    required this.enabled,
    required this.hasError,
    required this.onTap,
  });

  final String label;
  final String value;
  final bool enabled;
  final bool hasError;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final displayText = value.isNotEmpty ? value : 'Select time';

    return InkWell(
      onTap: enabled ? onTap : null,
      borderRadius: BorderRadius.circular(AppConstants.radiusMd),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: AppColors.surfaceVariant,
          borderRadius: BorderRadius.circular(AppConstants.radiusMd),
          border: Border.all(
            color: hasError ? AppColors.error : AppColors.border,
          ),
        ),
        child: Row(
          children: [
            Icon(
              Icons.access_time_rounded,
              size: 15,
              color: hasError ? AppColors.error : AppColors.primary,
            ),
            const SizedBox(width: 6),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    style: const TextStyle(
                      color: AppColors.textMuted,
                      fontSize: 10,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  Text(
                    displayText,
                    style: TextStyle(
                      color: value.isNotEmpty
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
