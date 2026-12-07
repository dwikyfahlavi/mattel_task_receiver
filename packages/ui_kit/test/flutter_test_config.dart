import 'dart:async';

import 'package:alchemist/alchemist.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';

/// Only CI goldens (text drawn as blocks): consistent between Windows dev
/// machines and the Linux CI runner. A tiny pixel tolerance absorbs 1-2 px
/// cross-OS anti-aliasing differences on icons and rounded borders.
/// Update with `make goldens`.
Future<void> testExecutable(FutureOr<void> Function() testMain) =>
    AlchemistConfig.runWithConfig(
      config: const AlchemistConfig(
        platformGoldensConfig: PlatformGoldensConfig(enabled: false),
      ),
      run: () async {
        final current = goldenFileComparator;
        if (current is LocalFileComparator) {
          goldenFileComparator = _TolerantGoldenComparator(
            current.basedir.resolve('test.dart'),
            tolerance: 0.0005,
          );
        }
        await testMain();
      },
    );

class _TolerantGoldenComparator extends LocalFileComparator {
  _TolerantGoldenComparator(super.testFile, {required this.tolerance});

  /// Maximum allowed fraction of differing pixels (0.0005 = 0.05%).
  final double tolerance;

  @override
  Future<bool> compare(Uint8List imageBytes, Uri golden) async {
    final result = await GoldenFileComparator.compareLists(
      imageBytes,
      await getGoldenBytes(golden),
    );
    if (!result.passed && result.diffPercent <= tolerance) {
      return true;
    }
    if (!result.passed) {
      final error = await generateFailureOutput(result, golden, basedir);
      throw FlutterError(error);
    }
    return result.passed;
  }
}
