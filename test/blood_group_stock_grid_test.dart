import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:eblood_frontend/theme/widgets.dart';

void main() {
  testWidgets('blood group stock tiles fit phone and desktop widths', (
    tester,
  ) async {
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetDevicePixelRatio);
    addTearDown(tester.view.resetPhysicalSize);

    for (final viewport in [
      const Size(320, 568),
      const Size(360, 640),
      const Size(1280, 800),
    ]) {
      tester.view.physicalSize = viewport;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(),
          home: Scaffold(
            body: SingleChildScrollView(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: AppBloodGroupStockTiles(
                  groupUnits: const {
                    'A+': 0,
                    'A-': 0,
                    'B+': 0,
                    'B-': 0,
                    'AB+': 0,
                    'AB-': 0,
                    'O+': 0,
                    'O-': 0,
                  },
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      expect(find.text('LOW STOCK'), findsNWidgets(8));
    }
  });
}
