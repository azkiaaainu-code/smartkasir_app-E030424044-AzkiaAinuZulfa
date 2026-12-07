
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:smartkasir_app/main.dart';

void main() {
  testWidgets('SmartKasir berhasil menampilkan aplikasi', (
    WidgetTester tester,
  ) async {
    // Menjalankan aplikasi SmartKasir
    await tester.pumpWidget(const SmartKasirApp());

    // Memastikan MaterialApp berhasil ditampilkan
    expect(find.byType(MaterialApp), findsOneWidget);

    // Memastikan judul aplikasi sesuai
    final app = tester.widget<MaterialApp>(
      find.byType(MaterialApp),
    );

    expect(app.title, 'SmartKasir');

    // Memastikan banner debug tidak ditampilkan
    expect(app.debugShowCheckedModeBanner, false);
  });
}
