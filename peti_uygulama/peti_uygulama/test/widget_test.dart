import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:peti_uygulama/src/app.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

void main() {
  testWidgets('App smoke test', (WidgetTester tester) async {
    // Build our app and trigger a frame.
    await tester.pumpWidget(const ProviderScope(child: PetiApp()));

    // Verify that our app starts.
    // For now just check if we find a Material App
    expect(find.byType(MaterialApp), findsOneWidget);
  });
}
