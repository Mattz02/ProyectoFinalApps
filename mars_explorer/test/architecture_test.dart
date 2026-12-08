import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../scripts/architecture_check.dart';

void main() {
  const packageName = 'explorador_marte';

  group('checkArchitecture valid structures', () {
    test(
      'allows valid intra-layer imports, inward domain imports, and main',
      () {
        final files = <String, String>{
          'lib/domain/entities/geo_coordinate.dart': '''
import 'dart:math' as math;

class GeoCoordinate {
  const GeoCoordinate(this.latitude, this.longitude);
  final double latitude;
  final double longitude;
}
''',
          'lib/domain/services/geometry/distance.dart': '''
import 'dart:math';
import '../../entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart' as gc;
''',
          'lib/data/datasources/rover_asset_datasource.dart': '''
import 'dart:convert';
import 'package:flutter/services.dart';
''',
          'lib/data/repositories/rover_repository_impl.dart': '''
import '../datasources/rover_asset_datasource.dart';
import '../../domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/services/geometry/distance.dart';
''',
          'lib/presentation/viewmodels/explorer_viewmodel.dart': '''
import 'package:flutter/foundation.dart';
import '../../domain/entities/geo_coordinate.dart';
import 'package:explorador_marte/domain/services/geometry/distance.dart';
''',
          'lib/presentation/pages/explorer_page.dart': '''
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../viewmodels/explorer_viewmodel.dart';
import 'package:explorador_marte/domain/entities/geo_coordinate.dart';
''',
          'lib/main.dart': '''
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/datasources/rover_asset_datasource.dart';
import 'data/repositories/rover_repository_impl.dart';
import 'domain/entities/geo_coordinate.dart';
import 'presentation/pages/explorer_page.dart';
import 'package:explorador_marte/presentation/viewmodels/explorer_viewmodel.dart';
''',
        };

        expect(checkArchitecture(files, packageName: packageName), isEmpty);
      },
    );

    test('allows same-layer parts and valid conditional imports', () {
      final files = <String, String>{
        'lib/domain/entities/expedition.dart': '''
part 'expedition_helpers.dart';
''',
        'lib/domain/entities/expedition_helpers.dart': '''
part of 'expedition.dart';
''',
        'lib/data/database/app_database.dart': '''
import 'stub_factory.dart'
    if (dart.library.io) 'io_factory.dart';
''',
        'lib/data/database/stub_factory.dart': '',
        'lib/data/database/io_factory.dart': "import 'dart:io';",
      };

      expect(checkArchitecture(files, packageName: packageName), isEmpty);
    });

    test('ignores import/export/part lookalikes in comments and strings', () {
      final files = <String, String>{
        'lib/domain/entities/notes.dart': r'''
// import 'dart:io';
// import 'package:explorador_marte/data/repositories/rover_repository_impl.dart';
/// export '../presentation/pages/explorer_page.dart';
/*
import 'package:flutter/material.dart';
part '../data/evil.dart';
*/
const singleQuoted = "import 'package:sqflite/sqflite.dart';";
const rawString = r"import '../../presentation/app.dart';";
const multiLine = """
import 'package:provider/provider.dart';
export 'package:explorador_marte/data/bad.dart';
""";
''',
      };

      expect(checkArchitecture(files, packageName: packageName), isEmpty);
    });
  });

  group('checkArchitecture forbidden cross-layer imports and exports', () {
    test('rejects domain importing data or presentation (relative & package)', () {
      final cases = <Map<String, String>>[
        {
          'lib/domain/usecases/a.dart':
              "import '../../data/models/rover_model.dart';",
        },
        {
          'lib/domain/usecases/b.dart':
              "import 'package:explorador_marte/data/models/rover_model.dart';",
        },
        {'lib/domain/usecases/c.dart': "import '../../presentation/app.dart';"},
        {
          'lib/domain/usecases/d.dart':
              "import 'package:explorador_marte/presentation/app.dart';",
        },
        {
          'lib/domain/usecases/e.dart':
              "export 'package:explorador_marte/data/models/rover_model.dart';",
        },
        {
          'lib/domain/usecases/f.dart':
              "export '../../presentation/pages/explorer_page.dart';",
        },
      ];

      for (final files in cases) {
        expect(checkArchitecture(files, packageName: packageName), isNotEmpty);
      }
    });

    test('keeps SQLite packages outside presentation', () {
      final rejected = [
        "import 'package:sqflite/sqflite.dart';",
        "export 'package:sqflite_common/sqlite_api.dart';",
        "import 'package:provider/provider.dart' "
            "if (dart.library.io) 'package:sqflite_android/sqflite_android.dart';",
      ];
      for (final directive in rejected) {
        final issues = checkArchitecture({
          'lib/presentation/pages/page.dart': directive,
        }, packageName: packageName);
        expect(issues, hasLength(1), reason: directive);
      }

      final allowed = checkArchitecture({
        'lib/presentation/pages/page.dart':
            "import 'package:provider/provider.dart';",
        'lib/data/database/app_database.dart':
            "import 'package:sqflite/sqflite.dart';",
        'lib/main.dart': "import 'package:sqflite/sqflite.dart';",
      }, packageName: packageName);
      expect(allowed, isEmpty);
    });

    test('rejects presentation importing or exporting data', () {
      final cases = <Map<String, String>>[
        {
          'lib/presentation/pages/a.dart':
              "import '../../data/database/app_database.dart';",
        },
        {
          'lib/presentation/pages/b.dart': "import 'package:explorador_marte/data/database/app_database.dart';",
        },
        {
          'lib/presentation/pages/c.dart':
              "export '../../data/models/expedition_model.dart';",
        },
        {
          'lib/presentation/pages/d.dart': "export 'package:explorador_marte/data/models/expedition_model.dart';",
        },
      ];

      for (final files in cases) {
        expect(checkArchitecture(files, packageName: packageName), isNotEmpty);
      }
    });

    test('rejects data importing or exporting presentation', () {
      final cases = <Map<String, String>>[
        {
          'lib/data/repositories/a.dart':
              "import '../../presentation/viewmodels/explorer_viewmodel.dart';",
        },
        {
          'lib/data/repositories/b.dart':
              "import 'package:explorador_marte/presentation/app.dart';",
        },
        {
          'lib/data/repositories/c.dart':
              "export '../../presentation/pages/explorer_page.dart';",
        },
        {
          'lib/data/repositories/d.dart':
              "export 'package:explorador_marte/presentation/app.dart';",
        },
      ];

      for (final files in cases) {
        expect(checkArchitecture(files, packageName: packageName), isNotEmpty);
      }
    });

    test('detects multiline and conditional cross-layer imports/exports', () {
      final multilineImport = <String, String>{
        'lib/presentation/viewmodels/vm.dart': '''
import
    'package:explorador_marte/data/repositories/rover_repository_impl.dart'
    show RoverRepositoryImpl;
''',
      };
      final multilineExport = <String, String>{
        'lib/data/mappers/m.dart': '''
export
    '../../presentation/state/ui_state.dart'
    hide UiState;
''',
      };
      final conditionalImport = <String, String>{
        'lib/presentation/widgets/map_widget.dart': '''
import '../state/stub_state.dart'
    if (dart.library.io) 'package:explorador_marte/data/datasources/io_ds.dart';
''',
      };
      final conditionalExport = <String, String>{
        'lib/data/datasources/ds.dart': '''
export 'local_ds.dart'
    if (dart.library.html) '../../presentation/web_stub.dart';
''',
      };

      expect(
        checkArchitecture(multilineImport, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(multilineExport, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(conditionalImport, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(conditionalExport, packageName: packageName),
        isNotEmpty,
      );
    });

    test('rejects importing composition root or escaping lib directory', () {
      final importMainFromDomain = <String, String>{
        'lib/domain/usecases/u.dart':
            "import 'package:explorador_marte/main.dart';",
      };
      final exportMainFromPresentation = <String, String>{
        'lib/presentation/pages/p.dart': "export '../../main.dart';",
      };
      final escapeLib = <String, String>{
        'lib/data/datasources/ds.dart': "import '../../../outside.dart';",
      };

      expect(
        checkArchitecture(importMainFromDomain, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(exportMainFromPresentation, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(escapeLib, packageName: packageName),
        isNotEmpty,
      );
    });
  });

  group('checkArchitecture domain purity, layout, and parts', () {
    test('rejects dart:io, Flutter, and third-party packages in domain', () {
      final forbiddenDomainImports = <String>[
        "import 'dart:io';",
        "import 'package:flutter/foundation.dart';",
        "import 'package:flutter/material.dart';",
        "import 'package:provider/provider.dart';",
        "import 'package:sqflite/sqflite.dart';",
        "import 'package:path/path.dart';",
        "import 'package:http/http.dart';",
      ];

      for (final statement in forbiddenDomainImports) {
        final files = <String, String>{
          'lib/domain/usecases/load_region.dart': statement,
        };
        expect(
          checkArchitecture(files, packageName: packageName),
          isNotEmpty,
          reason: 'Expected violation for $statement',
        );
      }
    });

    test(
      'rejects feature-first or non-layer top-level directories under lib',
      () {
        final featureFirst = <String, String>{
          'lib/features/explorer/domain/rover.dart': 'class Rover {}',
        };
        final parallelCore = <String, String>{
          'lib/core/utils/math_utils.dart': 'int add(int a, int b) => a + b;',
        };

        expect(
          checkArchitecture(featureFirst, packageName: packageName),
          isNotEmpty,
        );
        expect(
          checkArchitecture(parallelCore, packageName: packageName),
          isNotEmpty,
        );
      },
    );

    test('rejects part and part of directives that cross layer boundaries', () {
      final crossPart = <String, String>{
        'lib/presentation/pages/page.dart': "part '../../data/page_part.dart';",
        'lib/data/page_part.dart': "part of '../presentation/pages/page.dart';",
      };
      final domainPart = <String, String>{
        'lib/domain/entities/e.dart': "part '../../data/e_part.dart';",
      };

      expect(
        checkArchitecture(crossPart, packageName: packageName),
        isNotEmpty,
      );
      expect(
        checkArchitecture(domainPart, packageName: packageName),
        isNotEmpty,
      );
    });
  });

  group('current project lib audit', () {
    test('current lib files obey architecture rules without violations', () {
      final libDir = Directory('lib');
      expect(libDir.existsSync(), isTrue);

      final files = <String, String>{};
      for (final entity in libDir.listSync(recursive: true)) {
        if (entity is File && entity.path.endsWith('.dart')) {
          final normalized = entity.path.replaceAll('\\', '/');
          final libIndex = normalized.indexOf('lib/');
          final key = libIndex >= 0
              ? normalized.substring(libIndex)
              : normalized;
          files[key] = entity.readAsStringSync();
        }
      }

      expect(files, isNotEmpty);
      expect(files.keys, contains('lib/main.dart'));
      expect(checkArchitecture(files, packageName: packageName), isEmpty);
    });
  });
}
