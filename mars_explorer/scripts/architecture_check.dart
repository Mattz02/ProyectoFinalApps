import 'package:analyzer/dart/analysis/utilities.dart';
import 'package:analyzer/dart/ast/ast.dart';
import 'package:path/path.dart' as p;

const _layers = {'domain', 'data', 'presentation'};
const _domainLibraries = {
  'dart:async',
  'dart:collection',
  'dart:core',
  'dart:math',
  'dart:typed_data',
};

String? _layer(String file) {
  final segments = p.posix.split(file);
  if (segments.length < 3 || segments.first != 'lib') return null;
  final layer = segments[1];
  return _layers.contains(layer) ? layer : null;
}

/// Checks placement and syntactic dependency edges from all Dart files in lib.
/// The Dart analyzer separately checks whether referenced libraries resolve.
List<String> checkArchitecture(
  Map<String, String> files, {
  required String packageName,
}) {
  final issues = <String>[];
  final filenames = files.keys.toList()..sort();
  for (final file in filenames) {
    final layer = _layer(file);
    final isRoot = file == 'lib/main.dart';
    if (!isRoot && layer == null) {
      issues.add('$file: outside the three layers');
      continue;
    }
    final parsed = parseString(
      content: files[file]!,
      path: file,
      throwIfDiagnostics: false,
    );
    for (final directive in parsed.unit.directives) {
      final refs = switch (directive) {
        ImportDirective(:final uri, :final configurations) ||
        ExportDirective(:final uri, :final configurations) => [
          uri,
          for (final configuration in configurations) configuration.uri,
        ],
        PartDirective(:final uri) => [uri],
        PartOfDirective(:final uri?) => [uri],
        _ => <StringLiteral>[],
      };
      final isPart = directive is PartDirective || directive is PartOfDirective;
      if (directive is PartOfDirective && refs.isEmpty) {
        issues.add('$file: part of must use a same-layer URI');
      }
      for (final ref in refs) {
        final location = parsed.lineInfo.getLocation(ref.offset);
        final reason = _checkReference(
          ref.stringValue,
          file,
          layer,
          packageName,
          isPart: isPart,
        );
        if (reason != null) {
          issues.add(
            '$file:${location.lineNumber}: ${ref.toSource()}: $reason',
          );
        }
      }
    }
  }
  return issues;
}

String? _checkReference(
  String? value,
  String file,
  String? layer,
  String packageName, {
  required bool isPart,
}) {
  final uri = value == null ? null : Uri.tryParse(value);
  if (uri == null || uri.hasAuthority || uri.hasQuery || uri.hasFragment) {
    return 'invalid dependency URI';
  }
  if (uri.scheme == 'dart' && !isPart) {
    return layer == 'domain' && !_domainLibraries.contains(value)
        ? 'SDK library is not permitted in domain'
        : null;
  }
  final segments = uri.pathSegments;
  final String target;
  if (uri.scheme == 'package' && segments.length >= 2) {
    if (segments.first != packageName) {
      final dependency = segments.first;
      if (layer == 'presentation' &&
          (dependency == 'sqflite' || dependency.startsWith('sqflite_'))) {
        return 'SQLite package is not permitted in presentation';
      }
      return layer == 'domain' || isPart
          ? 'external package is not permitted here'
          : null;
    }
    target = p.posix.normalize(p.posix.joinAll(['lib', ...segments.skip(1)]));
  } else if (!uri.hasScheme && !uri.path.startsWith('/')) {
    target = p.posix.normalize(
      p.posix.join(p.posix.dirname(file), segments.join('/')),
    );
  } else {
    return 'unsupported dependency URI';
  }

  final targetLayer = _layer(target);
  if (targetLayer == null) return 'dependency must target a layer within lib';
  if (isPart) {
    return layer != null && layer == targetLayer
        ? null
        : 'part crosses a layer boundary';
  }
  return layer == null || layer == targetLayer || targetLayer == 'domain'
      ? null
      : 'forbidden dependency from $layer to $targetLayer';
}
