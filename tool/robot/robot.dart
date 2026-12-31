// ignore_for_file: avoid_print, invalid_use_of_visible_for_testing_member

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show SemanticsNode;
import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/app/gymmane_app.dart';
import 'package:gymmane/services/local_store.dart';
import 'package:gymmane/services/media_store.dart';
import 'package:gymmane/services/progress_reminder.dart';
import 'package:gymmane/services/train_reminder.dart';
import 'package:gymmane/state/fit_state.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'filled.dart';

int seed = 1 + const int.fromEnvironment('SEED'), steps = 5000, wide = 390, high = 844;
int seconds = const int.fromEnvironment('SECONDS', defaultValue: 60);
String text = 'normal', look = 'dark';
double phoneText = 1;

final seen = <String, int>{};
final found = <String, String>{};
final trail = <String>[];

String near(Element e) {
  String? hit;
  void look(Element x) {
    if (hit != null) return;
    final w = x.widget;
    if (w is Text) hit = w.data ?? w.textSpan?.toPlainText();
    if (w is Icon) hit = 'icon ${w.icon?.codePoint.toRadixString(16)}';
    if (w is Semantics && w.properties.label != null) hit = w.properties.label;
    x.visitChildren(look);
  }

  look(e);
  return (hit ?? e.widget.runtimeType.toString()).replaceAll('\n', ' ');
}

final silent = <String, String>{};
final tiny = <String, String>{};
bool listen = false;

String place(Element? from) {
  final out = <String>[];
  void add(Element e) {
    if (out.length > 2) return;
    final j = e.toDiagnosticsNode().toJsonMap(InspectorSerializationDelegate(service: WidgetInspectorService.instance));
    final at = j['creationLocation'];
    if (at is! Map) return;
    final file = '${at['file']}';
    if (!file.startsWith('${Directory.current.uri}lib/')) return;
    final text = '${file.split('/lib/').last}:${at['line']}';
    if (out.isEmpty || out.last.split(':').first != text.split(':').first) out.add(text);
  }

  if (from == null) return '?';
  add(from);
  from.visitAncestorElements((e) {
    add(e);
    return out.length < 3;
  });
  return out.join(' < ');
}

void hearAll(WidgetTester tester) {
  SemanticsNode? root;
  for (final v in tester.binding.renderViews) {
    root ??= v.owner?.semanticsOwner?.rootSemanticsNode;
  }
  final top = root;
  if (top == null) return;
  final screen = Offset.zero & tester.view.physicalSize;
  Element? widgetOf(int id) {
    Element? hit;
    void look(Element e) {
      if (e is RenderObjectElement && e.renderObject.debugSemantics?.id == id) hit = e;
      e.visitChildren(look);
    }

    tester.binding.rootElement?.visitChildren(look);
    return hit;
  }

  void visit(SemanticsNode n, Matrix4 to) {
    final at = n.transform == null ? to : (to.clone()..multiply(n.transform!));
    final box = MatrixUtils.transformRect(at, n.rect);
    final d = n.getSemanticsData();
    if (!d.flagsCollection.isHidden && screen.overlaps(box) && d.hasAction(SemanticsAction.tap)) {
      final says = '${d.label}${d.value}${d.hint}${d.tooltip}'.trim();
      String size() => '${(box.width / 2).round()}x${(box.height / 2).round()}';
      if (says.isEmpty && !d.flagsCollection.isTextField) {
        final at = place(widgetOf(n.id));
        silent.putIfAbsent(at, () => '${size()} ${fit.route} ${trail.reversed.take(2).join('  <=  ')}');
      }
      if (box.width / 2 < 24 || box.height / 2 < 24) {
        if (box.left >= 0 && box.top >= 0 && box.right <= screen.right && box.bottom <= screen.bottom) {
          final at = place(widgetOf(n.id));
          tiny.putIfAbsent(at, () => '${size()} "${says.replaceAll('\n', ' ')}" ${fit.route}');
        }
      }
    }
    n.visitChildren((c) {
      visit(c, at);
      return true;
    });
  }

  visit(top, Matrix4.identity());
}

Future<void> back(WidgetTester tester) => tester.binding.defaultBinaryMessenger.handlePlatformMessage(
    'flutter/navigation', const JSONMethodCodec().encodeMethodCall(const MethodCall('popRoute')), (_) {});

typedef Spot = ({String what, Offset at, String how});

List<Spot> spots(WidgetTester tester) {
  final out = <Spot>[];
  final screen = Offset.zero & tester.view.physicalSize / tester.view.devicePixelRatio;
  void visit(Element e) {
    final w = e.widget;
    if (w is Offstage && w.offstage) return;
    if (w is TickerMode && !w.enabled) return;
    if (w is Visibility && !w.visible) return;
    final how = switch (w) {
      GestureDetector(onTap: != null) || GestureDetector(onTapDown: != null) || GestureDetector(onTapUp: != null) => 'tap',
      InkWell(onTap: != null) => 'tap',
      GestureDetector(onLongPress: != null) => 'hold',
      EditableText() => 'type',
      Slider() => 'tap',
      _ => null,
    };
    if (how != null) {
      final box = e.findRenderObject();
      if (box is RenderBox && box.attached && box.hasSize && !box.size.isEmpty) {
        final mid = box.localToGlobal(box.size.center(Offset.zero));
        if (screen.contains(mid)) {
          final hit = tester.hitTestOnBinding(mid);
          var on = false;
          for (final h in hit.path) {
            for (var o = h.target is RenderObject ? h.target as RenderObject : null; o != null; o = o.parent) {
              if (o == box) on = true;
            }
            if (on) break;
          }
          if (on) {
            final both = w is GestureDetector && w.onLongPress != null && w.onTap != null;
            final name = '${fit.route} > ${near(e)}';
            out.add((what: name, at: mid, how: how));
            if (both) out.add((what: 'hold $name', at: mid, how: 'hold'));
          }
        }
      }
    }
    e.visitChildren(visit);
  }

  tester.binding.rootElement!.visitChildren(visit);
  return out;
}

void robot() {
  setUpAll(loadFonts);
  testWidgets('robot $seed', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await Store.instance.init();
    final folder = Directory.systemTemp.createTempSync('monkey').path;
    MediaStore.directory = folder;
    ProgressReminder.instance.enabled = false;
    TrainReminder.instance.enabled = false;
    loadFoods();
    fillEverything(seed: seed, course: seed.isEven);
    fit.setThemePref(look);
    fit.textSize = text;
    final r = math.Random(seed);
    tester.binding.defaultBinaryMessenger.allMessagesHandler = (channel, handler, message) async {
      if (channel.startsWith('flutter/')) return handler?.call(message);
      if (channel.contains('path_provider')) {
        return const StandardMethodCodec().encodeSuccessEnvelope(folder);
      }
      if (channel.startsWith('dev.flutter.pigeon')) return const StandardMessageCodec().encodeMessage([null]);
      return const StandardMethodCodec().encodeSuccessEnvelope(null);
    };
    final keep = FlutterError.onError;
    FlutterError.onError = (d) {
      final lines = '${d.stack}'.split('\n').where((l) => l.contains('package:gymmane')).take(4).join(' <- ');
      final info = d.toString().split('\n').where((l) => l.contains('.dart:') && l.contains('/lib/')).take(2).join(' ');
      final head = d.exceptionAsString().split('\n').first;
      final key = '${head.replaceAll(RegExp(r'[0-9.]+ pixels'), 'N pixels')} | ${info.isEmpty ? lines : info}';
      if (found.containsKey(key)) return;
      found[key] = trail.reversed.take(6).join('  <=  ');
      print('FOUND #$seed $key\n   route ${fit.route}, after: ${found[key]}');
    };
    tester.view.physicalSize = Size(wide * 2.0, high * 2.0);
    tester.view.devicePixelRatio = 2;
    tester.platformDispatcher.textScaleFactorTestValue = phoneText;
    final ears = listen ? tester.ensureSemantics() : null;
    final over = Completer<void>();
    void odd(Object e, StackTrace st) {
      final lines = '$st'.split('\n').where((l) => l.contains('package:gymmane')).take(4).join(' <- ');
      final key = 'ASYNC ${'$e'.split('\n').first} | $lines';
      if (found.containsKey(key)) return;
      found[key] = trail.reversed.take(6).join('  <=  ');
      print('FOUND #$seed $key\n   route ${fit.route}, after: ${found[key]}');
    }

    final clock = Stopwatch()..start();
    runZonedGuarded(() async {
      try {
        await tester.pumpWidget(const GymManeApp());
        await tester.pump(const Duration(seconds: 1));
        const roots = ['home', 'progress', 'exercises', 'settings', 'preferences', 'routines', 'train', 'about', 'timeline', 'history',
          'nutrition', 'recovery', 'health', 'usual', 'course', 'moments', 'passes', 'my-workout', 'places', 'compare', 'ai-plan', 'week-plan', 'make-workout'];
        for (var i = 0; i < steps && clock.elapsed.inSeconds < seconds; i++) {
          if (i % 40 == 0) {
            for (var k = 0; k < 4; k++) {
          await back(tester);
          await tester.pump(const Duration(milliseconds: 400));
        }
            if (fit.sessions.length < 20 || !fit.onboarded) fillEverything(seed: seed + i, course: i % 80 == 0);
            final to = roots[(i ~/ 40 + seed) % roots.length];
            trail.add('GO $to');
            fit.resetRoute('home');
            if (to != 'home') fit.pushRoute(to);
            fit.notifyListeners();
            await tester.pump(const Duration(milliseconds: 600));
            await tester.pump(const Duration(milliseconds: 600));
          }
          final all = spots(tester);
          final dice = r.nextInt(100);
          if (all.isEmpty || dice < 6) {
            trail.add('back');
            await back(tester);
          } else if (dice < 18) {
            trail.add('scroll');
            final at = Offset(wide / 2, high * 0.6);
            await tester.dragFrom(at, Offset(0, r.nextBool() ? -high * 0.45 : high * 0.3));
          } else if (dice < 21) {
            trail.add('swipe');
            await tester.dragFrom(Offset(wide / 2, high * 0.45), Offset(r.nextBool() ? -wide * 0.4 : wide * 0.4, 0));
          } else {
            all.shuffle(r);
            all.sort((a, b) => (seen[a.what] ?? 0).compareTo(seen[b.what] ?? 0));
            final s = all.first;
            seen[s.what] = (seen[s.what] ?? 0) + 1;
            trail.add('${s.how} [${s.what}]');
            switch (s.how) {
              case 'hold':
                await tester.longPressAt(s.at);
              case 'type':
                await tester.tapAt(s.at);
                await tester.pump(const Duration(milliseconds: 100));
                if (tester.testTextInput.isVisible || tester.testTextInput.hasAnyClients) {
                  tester.testTextInput.enterText(const ['12', '0', '', '99999', '-3', '7,5', 'Something quite long to type here', 'é😀'][r.nextInt(8)]);
                  await tester.pump(const Duration(milliseconds: 100));
                  if (r.nextBool()) await tester.testTextInput.receiveAction(TextInputAction.done);
                }
              default:
                await tester.tapAt(s.at);
                if (r.nextInt(12) == 0) await tester.tapAt(s.at);
            }
          }
          await tester.pump(const Duration(milliseconds: 120));
          await tester.pump(Duration(milliseconds: 250 + r.nextInt(500)));
          if (listen) hearAll(tester);
        }

      } catch (e, st) {
        odd('LOOP $e', st);
      } finally {
        over.complete();
      }
    }, odd);
    await over.future;
    ears?.dispose();
    silent.forEach((k, v) => print('SILENT $k   after $v'));
    tiny.forEach((k, v) => print('TINY $k $v'));
    print('#$seed steps done, ${seen.length} different things tapped, ${found.length} found, ${clock.elapsed.inSeconds} s');
    try {
      final data = jsonEncode(Store.finite(fit.toJson()));
      FitState().loadFromStore(jsonDecode(data) as Map<String, dynamic>);
      print('saved data reads back, ${data.length} letters');
    } catch (e, st) {
      print('FOUND saved data does not read back: $e ${'$st'.split('\n').take(3).join(' <- ')}');
    }
    if (fit.session != null) fit.saveAndExit();
    await tester.pumpWidget(const SizedBox());
    await tester.pump(const Duration(seconds: 20));
    FlutterError.onError = keep;
    tester.platformDispatcher.clearAllTestValues();
    tester.view.reset();
    expect(found, isEmpty);
  }, timeout: const Timeout(Duration(minutes: 6)));
}
