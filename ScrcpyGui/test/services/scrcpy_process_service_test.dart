import 'package:flutter_test/flutter_test.dart';

import 'package:scrcpy_gui_prod/models/scrcpy_instance_model.dart';
import 'package:scrcpy_gui_prod/services/scrcpy_process_service.dart';

void main() {
  group('instanceFromProcess', () {
    test('builds an instance with its start time, memory and modes', () {
      final i = ScrcpyProcessService.instanceFromProcess({
        'pid': '42',
        'deviceId': '192.168.1.5:5555',
        'connectionType': 'wireless',
        'fullCommand': 'scrcpy -s "192.168.1.5:5555" -n',
        'startTime': '20261201093005',
        'memoryUsage': '61.5',
      })!;
      expect(i.pid, 42);
      expect(i.serial, '192.168.1.5:5555');
      expect(i.startTime, DateTime(2026, 12, 1, 9, 30, 5));
      expect(i.memoryUsage, 61.5);
      expect(i.modes.viewOnly, isTrue);
    });

    test('no usable pid gives null; a malformed start time gives none', () {
      expect(ScrcpyProcessService.instanceFromProcess({'pid': 'x'}), isNull);
      final i = ScrcpyProcessService.instanceFromProcess({
        'pid': '7',
        'startTime': '2026ab01093005',
      })!;
      expect(i.startTime, isNull);
    });
  });

  test('uptime reads as seconds, minutes, then hours and minutes', () {
    final start = DateTime(2026, 12, 1, 9);
    final i = ScrcpyInstance(pid: 1, startTime: start);
    expect(i.uptimeAt(start.add(const Duration(seconds: 45))), '45s');
    expect(i.uptimeAt(start.add(const Duration(minutes: 12))), '12m');
    expect(
      i.uptimeAt(start.add(const Duration(hours: 1, minutes: 3))),
      '1h 03m',
    );
    expect(const ScrcpyInstance(pid: 1).uptimeAt(start), '');
  });
}
