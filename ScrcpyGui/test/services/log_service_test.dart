import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/services/log_service.dart';

void main() {
  setUp(() async {
    await LogService.setLoggingEnabled(true);
    LogService.clear();
  });
  tearDown(() => LogService.setLoggingEnabled(false));

  test('undo of clear puts the entries back before newer ones', () {
    LogService.info('t', 'one');
    LogService.info('t', 'two');

    final removed = LogService.clear();
    LogService.info('t', 'three');
    LogService.restore(removed);

    expect(LogService.entries.map((e) => e.message), ['one', 'two', 'three']);
  });

  test('formatEntries gives one line per entry', () {
    LogService.info('src', 'hello');
    LogService.error('src', 'bad');

    final lines = LogService.formatEntries(LogService.entries).split('\n');

    expect(lines, hasLength(2));
    expect(lines.first, endsWith('src: hello'));
  });
}
