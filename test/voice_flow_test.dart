import 'dart:convert';

import 'package:competitiondemo/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/in_memory_shared_preferences_async.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_async_platform_interface.dart';
import 'package:speech_to_text/speech_recognition_result.dart';

const speechChannel = MethodChannel('plugin.csdcorp.com/speech_to_text');
const painting = 'నాకు రేపు ఇద్దరు పెయింటర్లు కావాలి';
const unlisted = 'నాకు రేపు ఇద్దరు ప్రత్యేక సహాయకులు కావాలి';

Future<void> emitSpeech(
  WidgetTester tester,
  String method,
  Object value,
) async {
  await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    speechChannel.name,
    speechChannel.codec.encodeMethodCall(MethodCall(method, value)),
    (_) {},
  );
  await tester.pump();
}

Future<void> emitResult(
  WidgetTester tester,
  List<String> alternatives,
  ResultType type,
) => emitSpeech(
  tester,
  'textRecognition',
  jsonEncode(
    SpeechRecognitionResult.init(
      alternatives
          .map((text) => SpeechRecognitionWords(text, null, 0.9))
          .toList(),
      type,
    ).toJson(),
  ),
);

Future<void> scrollToSave(WidgetTester tester) async {
  await tester.scrollUntilVisible(
    find.text('Confirm and save'),
    180,
    scrollable: find
        .descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        )
        .first,
  );
}

void main() {
  for (final (requirement, category, includeFinal) in [
    (painting, 'Painting', true),
    (unlisted, 'Other', false),
  ]) {
    testWidgets('synthetic speech saves and reloads $category', (tester) async {
      final messenger = tester.binding.defaultBinaryMessenger;
      messenger.setMockMethodCallHandler(speechChannel, (call) async {
        if (call.method == 'listen') {
          expect(call.arguments['localeId'], 'te-IN');
        }
        return true;
      });
      addTearDown(
        () => messenger.setMockMethodCallHandler(speechChannel, null),
      );
      SharedPreferencesAsyncPlatform.instance =
          InMemorySharedPreferencesAsync.empty();
      final store = DemandStore(SharedPreferencesAsync());
      await tester.pumpWidget(MaterialApp(home: SaveNeed(store: store)));
      await tester.tap(find.text('Speak in Telugu'));
      await tester.pump();
      await emitSpeech(tester, 'notifyStatus', 'listening');
      await emitResult(tester, [
        'latin transcript',
        requirement,
      ], ResultType.partial);
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        requirement,
      );
      if (includeFinal) {
        await emitResult(tester, [
          'latin final',
          requirement,
        ], ResultType.finalResult);
      } else {
        // A later non-Telugu callback must not erase a valid interim transcript.
        await emitResult(tester, ['latin final'], ResultType.partial);
      }
      await emitSpeech(tester, 'notifyStatus', 'notListening');
      if (includeFinal) await emitSpeech(tester, 'notifyStatus', 'done');
      await tester.pump(const Duration(milliseconds: 500));
      expect(
        tester.widget<TextField>(find.byType(TextField).first).controller!.text,
        requirement,
      );
      await scrollToSave(tester);
      await tester.tap(find.text('Confirm and save'));
      await tester.pumpAndSettle();
      expect(find.text('Demand Services'), findsOneWidget);
      expect(find.text('Workers: 2'), findsOneWidget);
      final reloaded = await DemandStore(SharedPreferencesAsync()).load();
      expect(reloaded.single['category'], category);
      expect(reloaded.single['requirement'], requirement);
      expect(reloaded.single['originalSpeech'], requirement);
      // End the platform session before the next test, including its timers.
      await emitSpeech(tester, 'notifyStatus', 'done');
    });
  }

  testWidgets('browser permission denial preserves typed input', (
    tester,
  ) async {
    final messenger = tester.binding.defaultBinaryMessenger;
    messenger.setMockMethodCallHandler(speechChannel, (_) async => true);
    addTearDown(() => messenger.setMockMethodCallHandler(speechChannel, null));
    await tester.pumpWidget(
      MaterialApp(home: SaveNeed(store: DemandStore(SharedPreferencesAsync()))),
    );
    final input = find.byType(TextField).first;
    await tester.enterText(input, unlisted);
    await tester.tap(find.text('Speak in Telugu'));
    await tester.pump();
    await emitSpeech(
      tester,
      'notifyError',
      jsonEncode({'errorMsg': 'not-allowed', 'permanent': false}),
    );
    await emitSpeech(tester, 'notifyStatus', 'done');
    expect(find.text('Speak in Telugu'), findsOneWidget);
    expect(tester.widget<TextField>(input).controller!.text, unlisted);
    await scrollToSave(tester);
    expect(
      find.text(
        'Allow microphone and speech recognition access, or type your requirement.',
      ),
      findsOneWidget,
    );
  });
}
