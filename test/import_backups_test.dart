import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:archive/archive.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gymmane/services/fit_file.dart';
import 'package:gymmane/services/fitnotes_backup.dart';
import 'package:gymmane/services/flex_backup.dart';
import 'package:gymmane/services/gymkeeper_backup.dart';
import 'package:gymmane/services/workout_import.dart';

Uint8List _open(String packed) => Uint8List.fromList(gzip.decode(base64.decode(packed)));

final _fitNotes = _open(
    'H4sIAAAAAAAC/+1XT3PbRBTfJ1teua1Lm6SYljVdk6aJp4Y6f0hToKA4pEBJ08QJB06uYm8dTWUpkWSoL8y4n4FDLszwCThw4MwRZvoh'
    '6IUDzDBwoDNMGYa15I3/rDyUE5D4jbSr1Xu/fbv73tu3u7W5ZvqM3nPcuuHTeaQgAKRTihBa4G8KdQnzN97TBvT3tIBe/fxAbQvD06CP'
    'sPq3KRFLBHUrreB0JgMPwTd2LMYeMLdieod1bKW0ury9SreXi2urVPydKZtVato+qzGX7rlm3XCb9D5r5qlt1Bn12QOf2g5/G5aVpxWD'
    'CzpusxfU5Yo+y35zj/WI5O5BMLDWxWBgK51ORK30DUz8fYaB8fE4ltNw22J8/mqsbWAFfkLwGy9GdJRJU+LonLbGal4S4iitrewyzw/t'
    '/wjBY16M6H9N44qKpkErGu4Osyy6td8wfCUDKrqR1G5afHsXnCKzK7t0w2Wepwb2f9KGp+ApPOFbYRXWoQAX0B/oB/Qt+gp9hj5Fd9Et'
    'lCdjGoIshqSmzBXmFl8pvMYffZOGW+rEWQ0ls8C5XeY7KjkjYxb0je9Dj5x4TsIsrGByOhLzRUdPSsYUVXJKxszrG3c7ek5KmPllTE5E'
    'YsR8kjJGV4kmY+b0O9909GAJM/c2JolIjN7Ro8qYt1QSlzGz+rrQE5MwszcwUSIxQg90Mbx96hIvTo614z+GcggO0J+8ysqpMt5JlaUY'
    'Tk9NwcNakJF81zBt066VLafW+x3vy0y9nGHZiRoN3zHtisvqzPZ7UmJXPE+rPMUFRZ7WuW6zUv6EmbVdvyvhsj2v22rYZg+v2nAN33Ts'
    'sscqjl09lMsd6/wf6EkFZ7OfEX9GdOTpDMSmoC8oU8Gh/jKCL+EN9B3/iKQWxTh99Sq0nMAdbzPDa4TxWuIR5ValHyf6HFRiD/fUeldU'
    '3gBCD/bNQ2f+2LAajIe+YeX2Ejg9OQmt6cER9nwmh43qmSKnvaf0hui+itNXrkDr/KDGD7ngQFMbprnNHK7d23Vcv3w4htxGPNFW+VGg'
    '0du3+NWN72n7DZ7PB5uJPo0DzJl2l3neyoXnv18R/M6LER19SigxNG7teCrE0Nn7tXD//wXxZ0THgE7zq182WXSqzfAAFdr/Mb//jdbm'
    'SFIGEvzYn8bdG0Fh6fVCQd8Orzlt+4+hPIIf4RF8DQej+99xuP8J5pvqP7L/Jbn/6/qWWONJqf/rtzF5ORIj1jgrY9ZUQmXMkl4SPnNR'
    'wix9gMlLkRjhMxkZc0slRMZc00tiPi9KmGvvY3IhEiPmc17GvKeSF2TMor4p5pOWMIvvYvJ8JEbM55yMuamSicj4FPMZl+NzFQfnf375'
    'F/YfbZj/DSIzki1nC/qW8JnpQVvOFu5gcjkSI3xmSsasq38B9/yHuQAaAAA=',
);

final _flex = _open(
    'H4sIAAAAAAAC/+1Wz28bRRR+b+317to4JU7DNrJDJypVsGS1Uit+HJDYpApCNFJCftAKDs7GHuKt7d1od6LEnGJxoJU4IHGAA0WR+CuQ'
    'OOQMbaUCBwSXKEgIUSpxgkOExPOunfWumvaAEGrqT+u3M+/NN7PrefP2W3xz1hKcveu4TVOwiyABIhiMAUDnl4EQCv2SfX2ER4PBuZuf'
    'yp3BeNDpq3T7Dv5bpJIp/z6bSOm6ji1hrjb4esO0Pd8kLy3MTC3NsKWp6dkZ5ruet6rMsgVf4y5bd62m6bZYnbdKTFiiwZngW6K4JSn6'
    '6dPYftWfjm9xt2J53DtsJCLTHrqPnNo2m8HMJVa37Gq3WTFpqOO2yiGt+A4q+sQEttFfuTvC4l7YkiJrh/6HL+7/VVmyEt4H/JPMAMcb'
    'ipSA0WmzUlcxAfqlGvdEsP/fAP5CZoDHGWOSDGfGcdp0V3mjwRacTU+43F4TNekUdkLaNLcrNTbvcs/rhbJ+bf4L6BrgCaoEVABG5ze8'
    'WnD+fwS8T2aAY4RhKgeyrOHNXyc2gOzVyvYwdl37B2Pk+vmCsp31Rd0VwC+wCD9RY+7faS850F5tTCr6+Di2l33Rsum4dWdDeL27HBEs'
    'Pe+RcsUTpit4tUwKtRsvMW5XY56OlOvXTQP99+jFi33aPIMH+Bl+gNdwGV/GM5iCP+Bb+Ao+h+twDZbgxXCbC7kMsWRUVFXNShKlUvFr'
    'ljauMD96cjgDGkXRj1JwkvpvF56Oc567vKcay3sB50SMM/Hhbnq5MBTnPHt7RzOWdgJONsYpDG2r84Wn4pyxuZW0sbgScDIxzjMfGdrl'
    'fJo4Wo9D3pG7TDUWgtcZ0YiidSkUG85B+rW8GmMMLexpxnzwMiNKlJH5eFedyqdiDPX7nbQxZwQMOcpIjW5rr+STMUbirRXVmN0NGIko'
    'Az4x0i/lpShj/+8fmGa80V0DI4x9cqVzfv2nDabvwfX/s1q1Uop+9iy2X/CTfNWptsqb3FqrCa+/rUUSvT/ykCPcJJlrNtfDQhFQyvU1'
    '5nKzUWy/Jyv65CS+fzFytMseF16kozzwiPuhI5c/HBUOKPUKXsT3gOd0+brnP2KJNRyz2nvgUv+Lh87qhmsKy7HLTS+comrRnHaFl5uc'
    'BF9vNtsR1PbPf6D/fge6BjjmyGESZCX4+huLQanq7H+OSjvewzv45aD+P0H1n7JAvRDo/1uAv5EZ4LFG4WQ888+/vqIZV7uZPxLL/NIN'
    'Qy3/A/KYgOMAFgAA',
);

void main() {
  test('a FitNotes backup is read with weights, reps, muscles and body weight', () {
    final all = parseFitNotes(_fitNotes)!;
    expect(all.sessions, hasLength(10));
    final first = all.sessions.first;
    expect(first.date, DateTime(2026, 5));
    expect([for (final e in first.exercises) (e.name, e.muscle)],
        [('Flat Barbell Bench Press', 'chest'), ('Barbell Squat', 'quads')]);
    expect(first.exercises.first.sets.map((s) => (s.reps, s.weightKg)), [(5, 60), (7, 61)]);
    expect(all.weights.single.kg, 80.5);
  });

  test('a Flex backup is read with its workouts and plan name', () {
    final all = parseFlex(_flex)!;
    expect(all.sessions.map((s) => (s.name, s.durationSec, s.exercises.length)), [('Push', 3600, 2), ('Push', 3600, 2)]);
    expect(all.weights.single.kg, 79.5);
    final zip = ZipEncoder().encodeBytes(Archive()..addFile(ArchiveFile.bytes('flex.db', _flex)));
    expect(parseFlexZip(zip)!.sessions, hasLength(2));
  });

  test('QA-025 damaged files end quickly, with an error the page can show or without a result', () {
    final random = math.Random(7);
    final clock = Stopwatch()..start();
    var longest = 0;
    void feed(Uint8List good, Object? Function(Uint8List) read) {
      for (var i = 0; i < 400; i++) {
        final bad = Uint8List.fromList(random.nextInt(4) == 0 ? good.sublist(0, random.nextInt(good.length)) : good);
        for (var n = 0; n < 1 + random.nextInt(24) && bad.isNotEmpty; n++) {
          bad[random.nextInt(bad.length)] = random.nextInt(256);
        }
        final from = clock.elapsedMilliseconds;
        try {
          read(bad);
        } catch (_) {}
        longest = math.max(longest, clock.elapsedMilliseconds - from);
      }
    }

    final csv = utf8.encode('Date,Exercise,Weight (kg),Reps,Time\n2026-05-01,Bench Press,60,5,\n2026-05-01,Run,,,0:30:00\n');
    final zip = Uint8List.fromList(ZipEncoder().encodeBytes(Archive()
      ..addFile(ArchiveFile.bytes('weight.csv', csv))
      ..addFile(ArchiveFile.bytes('flex.db', _flex))));
    feed(_fitNotes, parseFitNotes);
    feed(_flex, parseFlex);
    feed(zip, (b) => (parseFlexZip(b), parseGymKeeperZip(b), openGymBackupFromZip(b), weightCsvFromZip(b), fitFilesFromZip(b)));
    feed(csv, (b) => parseImport(decodeImportText(b)));
    expect(longest, lessThan(3000));
  });

  test('QA-025 a table whose pages point at each other does not hang', () {
    final bad = Uint8List.fromList(_fitNotes);
    const page = 512;
    for (var p = 1; p < bad.length ~/ page; p++) {
      final at = p * page;
      bad[at] = 0x05;
      bad[at + 3] = 0;
      bad[at + 4] = 200;
      bad[at + 11] = p + 1;
      for (var i = 0; i < 200; i++) {
        bad[at + 12 + i * 2] = 1;
        bad[at + 13 + i * 2] = 0xF0 + i % 8;
      }
      bad.setAll(at + 0x1F0, [0, 0, 0, 2 + p % 5, 0, 0, 0, 3 + p % 5]);
    }
    final clock = Stopwatch()..start();
    try {
      parseFitNotes(bad);
    } catch (_) {}
    expect(clock.elapsedMilliseconds, lessThan(2000));
  });
}
