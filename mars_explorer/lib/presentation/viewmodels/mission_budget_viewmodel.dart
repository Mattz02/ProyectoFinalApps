import 'package:flutter/foundation.dart';

import '../../domain/entities/mission_budget.dart';
import '../../domain/usecases/calculate_mission_budget.dart';

enum BudgetField {
  speed('Velocidad (km/h)', '4', 100),
  duration('Tiempo máximo (h)', '10', 1000),
  reserve('Reserva (%)', '25', 100);

  const BudgetField(this.label, this.defaultText, this.maximum);
  final String label;
  final String defaultText;
  final int maximum;
}

/// Session-only draft shared by the form and the rendered estimate.
class MissionBudgetViewModel extends ChangeNotifier {
  MissionBudgetViewModel(this._calculate);

  static const maxInputLength = 32;

  final CalculateMissionBudget _calculate;
  final Map<BudgetField, String> _inputs = {};

  String text(BudgetField field) => _inputs[field] ?? field.defaultText;

  void setText(BudgetField field, String text) {
    // Preserve an invalid sentinel, never a truncated valid number.
    final bounded = text.length > maxInputLength
        ? text.substring(0, maxInputLength + 1)
        : text;
    if (bounded == this.text(field)) return;
    _inputs[field] = bounded;
    notifyListeners();
  }

  double? _value(BudgetField field) {
    final raw = text(field);
    if (raw.length > maxInputLength) return null;
    final input = raw.trim().replaceAll(',', '.');
    final value = double.tryParse(input);
    if (value == null || !value.isFinite) return null;
    if (field == BudgetField.reserve) {
      return value >= 0 && value < field.maximum ? value : null;
    }
    return value > 0 && value <= field.maximum ? value : null;
  }

  String? error(BudgetField field) {
    if (text(field).length > maxInputLength) {
      return 'Usa hasta $maxInputLength caracteres para este valor.';
    }
    if (_value(field) != null) return null;
    return field == BudgetField.reserve
        ? 'Ingresa 0 o más, y menos de 100.'
        : 'Ingresa más de 0 y hasta ${field.maximum}.';
  }

  MissionBudgetAssumptions? get assumptions {
    final speed = _value(BudgetField.speed);
    final duration = _value(BudgetField.duration);
    final reserve = _value(BudgetField.reserve);
    if (speed == null || duration == null || reserve == null) return null;
    return MissionBudgetAssumptions(
      speedKmH: speed,
      maxTravelHours: duration,
      reservePercent: reserve,
    );
  }

  MissionEstimate? estimate(double distanceKm) {
    final input = assumptions;
    if (input == null) return null;
    try {
      return _calculate(distanceKm, input);
    } on ArgumentError {
      return null;
    }
  }
}
