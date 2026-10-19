import 'dart:convert';
import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:ring_companion/data/colmi/debug_trace.dart';

void main() {
  test(
    'Capture serializes bursts, redacts identity and enforces a byte limit',
    () async {
      final dir = await Directory.systemTemp.createTemp('ring-capture-');
      addTearDown(() async {
        await DebugTrace.close();
        await dir.delete(recursive: true);
      });
      await DebugTrace.start(
        directory: dir,
        metadata: {'hardware': 'test', 'deviceId': 'secret'},
        byteLimit: 800,
      );
      DebugTrace.log('TX v1 0a 02 99 99');
      DebugTrace.log('RX 11:22:33:44:55:66');
      for (var i = 0; i < 100; i++) {
        DebugTrace.log('packet $i');
      }
      await DebugTrace.close();
      final bytes = await File(DebugTrace.path!).readAsBytes();
      final content = utf8.decode(bytes);
      expect(bytes.length, lessThanOrEqualTo(800));
      expect(content, isNot(contains('secret')));
      expect(content, isNot(contains('99 99')));
      expect(content, isNot(contains('11:22:33:44:55:66')));
      for (final line in const LineSplitter().convert(content)) {
        expect(jsonDecode(line), contains('at'));
      }
      expect(DebugTrace.enabled, isFalse);
    },
  );
  test('Only the newest three captures are retained', () async {
    final dir = await Directory.systemTemp.createTemp('ring-retention-');
    addTearDown(() async {
      await DebugTrace.close();
      await dir.delete(recursive: true);
    });
    for (var i = 0; i < 5; i++) {
      await DebugTrace.start(directory: dir);
      await DebugTrace.close();
    }
    expect(dir.listSync().length, 3);
  });
}
