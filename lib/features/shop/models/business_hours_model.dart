import 'package:equatable/equatable.dart';
import 'package:flutter/material.dart';

/// Ordered list of weekday keys expected by the backend `businessHours` contract.
const List<String> kBusinessWeekDays = [
  'monday',
  'tuesday',
  'wednesday',
  'thursday',
  'friday',
  'saturday',
  'sunday',
];

/// Human-readable day labels keyed by [kBusinessWeekDays].
const Map<String, String> kBusinessWeekDayLabels = {
  'monday': 'Monday',
  'tuesday': 'Tuesday',
  'wednesday': 'Wednesday',
  'thursday': 'Thursday',
  'friday': 'Friday',
  'saturday': 'Saturday',
  'sunday': 'Sunday',
};

/// Opening and closing schedule for a single weekday.
class DaySchedule extends Equatable {
  const DaySchedule({
    required this.isOpen,
    this.openTime,
    this.closeTime,
  });

  final bool isOpen;
  final String? openTime;
  final String? closeTime;

  factory DaySchedule.fromJson(Map<String, dynamic>? json) {
    if (json == null) {
      return const DaySchedule(isOpen: false);
    }
    final isOpen = json['isOpen'] is bool ? json['isOpen'] as bool : false;
    final rawOpen = json['openTime']?.toString().trim();
    final rawClose = json['closeTime']?.toString().trim();
    return DaySchedule(
      isOpen: isOpen,
      openTime: (rawOpen != null && rawOpen.isNotEmpty) ? rawOpen : null,
      closeTime: (rawClose != null && rawClose.isNotEmpty) ? rawClose : null,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'isOpen': isOpen,
      'openTime': isOpen ? openTime : null,
      'closeTime': isOpen ? closeTime : null,
    };
  }

  DaySchedule copyWith({
    bool? isOpen,
    String? openTime,
    String? closeTime,
    bool clearTimes = false,
  }) {
    return DaySchedule(
      isOpen: isOpen ?? this.isOpen,
      openTime: clearTimes ? null : (openTime ?? this.openTime),
      closeTime: clearTimes ? null : (closeTime ?? this.closeTime),
    );
  }

  TimeOfDay? get openTimeOfDay => parseTimeOfDay(openTime);
  TimeOfDay? get closeTimeOfDay => parseTimeOfDay(closeTime);

  /// Validates this day's schedule and returns a user-facing error or `null`.
  String? validate(String dayLabel) {
    if (!isOpen) return null;
    final openMinutes = _toMinutes(openTime);
    final closeMinutes = _toMinutes(closeTime);
    if (openMinutes == null) {
      return 'Select an opening time for $dayLabel.';
    }
    if (closeMinutes == null) {
      return 'Select a closing time for $dayLabel.';
    }
    if (closeMinutes <= openMinutes) {
      return '$dayLabel closing time must be later than opening time.';
    }
    return null;
  }

  /// Friendly 12-hour summary for display, e.g. `9:00 AM – 9:00 PM` or `Closed`.
  String get displayRange {
    if (!isOpen) return 'Closed';
    final open = format12Hour(openTime);
    final close = format12Hour(closeTime);
    if (open.isEmpty || close.isEmpty) return 'Hours not set';
    return '$open – $close';
  }

  static TimeOfDay? parseTimeOfDay(String? hhmm) {
    final trimmed = hhmm?.trim() ?? '';
    if (trimmed.isEmpty) return null;
    final parts = trimmed.split(':');
    if (parts.length != 2) return null;
    final hour = int.tryParse(parts[0]);
    final minute = int.tryParse(parts[1]);
    if (hour == null ||
        minute == null ||
        hour < 0 ||
        hour > 23 ||
        minute < 0 ||
        minute > 59) {
      return null;
    }
    return TimeOfDay(hour: hour, minute: minute);
  }

  static int? _toMinutes(String? hhmm) {
    final t = parseTimeOfDay(hhmm);
    if (t == null) return null;
    return t.hour * 60 + t.minute;
  }

  static String format24Hour(TimeOfDay time) {
    final h = time.hour.toString().padLeft(2, '0');
    final m = time.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  static String format12Hour(String? hhmm) {
    final t = parseTimeOfDay(hhmm);
    if (t == null) return '';
    final period = t.hour >= 12 ? 'PM' : 'AM';
    final hour12 = t.hourOfPeriod == 0 ? 12 : t.hourOfPeriod;
    final minute = t.minute.toString().padLeft(2, '0');
    return '$hour12:$minute $period';
  }

  @override
  List<Object?> get props => [isOpen, openTime, closeTime];
}

/// Seven-day business hours structure for a VEGHAM DELIVERY shop.
class BusinessHoursModel extends Equatable {
  const BusinessHoursModel({required this.days});

  final Map<String, DaySchedule> days;

  /// Default schedule: Mon–Sat 09:00–21:00, Sunday closed.
  factory BusinessHoursModel.defaults() {
    return BusinessHoursModel(
      days: {
        for (final day in kBusinessWeekDays)
          day: day == 'sunday'
              ? const DaySchedule(isOpen: false)
              : const DaySchedule(
                  isOpen: true,
                  openTime: '09:00',
                  closeTime: '21:00',
                ),
      },
    );
  }

  factory BusinessHoursModel.fromJson(Map<String, dynamic>? json) {
    if (json == null || json.isEmpty) {
      return BusinessHoursModel.defaults();
    }

    final parsed = <String, DaySchedule>{};
    for (final day in kBusinessWeekDays) {
      final raw = json[day];
      parsed[day] = raw is Map<String, dynamic>
          ? DaySchedule.fromJson(raw)
          : const DaySchedule(isOpen: false);
    }
    return BusinessHoursModel(days: parsed);
  }

  Map<String, dynamic> toJson() {
    return {
      for (final day in kBusinessWeekDays) day: this[day].toJson(),
    };
  }

  DaySchedule operator [](String dayKey) {
    return days[dayKey] ?? const DaySchedule(isOpen: false);
  }

  BusinessHoursModel copyWithDay(String dayKey, DaySchedule schedule) {
    return BusinessHoursModel(
      days: {...days, dayKey: schedule},
    );
  }

  /// Validates all 7 days and returns the first validation error or `null`.
  String? validateAll() {
    for (final day in kBusinessWeekDays) {
      final label = kBusinessWeekDayLabels[day] ?? day;
      final error = this[day].validate(label);
      if (error != null) return error;
    }
    return null;
  }

  /// Returns today's schedule based on [DateTime.now()] (or provided [now]).
  DaySchedule todaySchedule([DateTime? now]) {
    final dt = now ?? DateTime.now();
    final key = kBusinessWeekDays[(dt.weekday - 1).clamp(0, 6)];
    return this[key];
  }

  String todayKey([DateTime? now]) {
    final dt = now ?? DateTime.now();
    return kBusinessWeekDays[(dt.weekday - 1).clamp(0, 6)];
  }

  @override
  List<Object?> get props => [
    for (final day in kBusinessWeekDays) days[day],
  ];
}
