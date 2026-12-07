import '../../domain/entities/expedition.dart';
import '../../domain/entities/rover.dart';
import '../../domain/errors/expedition_failure.dart';

/// Spanish, actionable messages for domain expedition issues. The domain
/// exposes typed issues only; wording is a presentation concern.
String expeditionIssueMessage(ExpeditionIssue issue) {
  return switch (issue.kind) {
    ExpeditionIssueKind.nameEmpty =>
      'Escribe un nombre para la expedición (1 a $expeditionNameMaxLength caracteres).',
    ExpeditionIssueKind.nameTooLong =>
      'Acorta el nombre: admite como máximo $expeditionNameMaxLength caracteres.',
    ExpeditionIssueKind.nameHasControlCharacters =>
      'Quita los saltos de línea o tabulaciones del nombre.',
    ExpeditionIssueKind.tooFewPoints =>
      'Añade al menos $expeditionMinPoints puntos para guardar la ruta.',
    ExpeditionIssueKind.tooManyPoints =>
      'La ruta admite como máximo $expeditionMaxPoints puntos. Quita algunos para guardar.',
    ExpeditionIssueKind.pointOutsideRegion =>
      'El punto ${(issue.pointIndex ?? 0) + 1} está fuera de la región verificada. '
          'Quítalo o muévelo dentro del área del rover.',
    ExpeditionIssueKind.pointLabelInvalid =>
      'Revisa la etiqueta del punto ${(issue.pointIndex ?? 0) + 1}: '
          '1 a $expeditionPointLabelMaxLength caracteres, sin saltos de línea.',
    ExpeditionIssueKind.pointSourceInvalid =>
      'El punto ${(issue.pointIndex ?? 0) + 1} hace referencia a un punto de paso no válido. '
          'Quítalo y vuelve a añadirlo desde el mapa.',
    ExpeditionIssueKind.regionMismatch => 'La ruta no corresponde a la región cargada. Vuelve a abrir la expedición.',
  };
}

String roverRegionLabel(RoverId rover) => switch (rover) {
  RoverId.perseverance => 'Perseverance · Cráter Jezero',
  RoverId.curiosity => 'Curiosity · Cráter Gale–Mount Sharp',
};

String roverShortName(RoverId rover) => switch (rover) {
  RoverId.perseverance => 'Perseverance',
  RoverId.curiosity => 'Curiosity',
};

/// Formats a modeled distance: meters below 1 km, kilometers otherwise.
/// Rounding happens only here, at presentation time.
String formatModeledDistance(double km) {
  if (!km.isFinite) return '—';
  if (km < 1) return '${(km * 1000).round()} m';
  if (km < 100) return '${km.toStringAsFixed(2)} km';
  return '${km.toStringAsFixed(1)} km';
}

/// UTC timestamp shown explicitly as UTC so it never depends on device zone.
String formatUtc(DateTime value) {
  final utc = value.toUtc();
  String two(int n) => n.toString().padLeft(2, '0');
  return '${utc.year}-${two(utc.month)}-${two(utc.day)} '
      '${two(utc.hour)}:${two(utc.minute)} UTC';
}
