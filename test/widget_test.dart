import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:safeshare/core/widgets/risk_status_label.dart';
import 'package:safeshare/data/models/risk_level.dart';
import 'package:safeshare/features/dashboard/widgets/summary_metric_strip.dart';

void main() {
  testWidgets('RiskStatusLabel displays correct text and semantic style', (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: RiskStatusLabel(category: RiskCategory.suspicious),
        ),
      ),
    );

    expect(find.text('Suspicious'), findsOneWidget);
    expect(find.byIcon(Icons.report_problem_outlined), findsOneWidget);
  });

  testWidgets('SummaryMetricStrip renders all four metric counters', (WidgetTester tester) async {
    final metrics = {
      'total': 12,
      'suspicious': 2,
      'caution': 3,
      'noThreat': 6,
      'notScanned': 1,
    };

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SummaryMetricStrip(metrics: metrics),
        ),
      ),
    );

    expect(find.text('2'), findsOneWidget); // Suspicious count
    expect(find.text('3'), findsOneWidget); // Caution count
    expect(find.text('6'), findsOneWidget); // No Threat count
    expect(find.text('1'), findsOneWidget); // Unscanned count
    expect(find.text('Suspicious'), findsOneWidget);
    expect(find.text('Caution'), findsOneWidget);
    expect(find.text('No Threat'), findsOneWidget);
    expect(find.text('Unscanned'), findsOneWidget);
  });
}
