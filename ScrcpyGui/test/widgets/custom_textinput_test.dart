import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:scrcpy_gui_prod/widgets/custom_textinput.dart';

import '../helpers/themed_app.dart';

void main() {
  Future<void> pumpField(WidgetTester tester, CustomTextField field) {
    return tester.pumpWidget(themedApp(Scaffold(body: field)));
  }

  Future<String> typeInto(
    WidgetTester tester,
    List<TextInputFormatter> formatters,
    String text,
  ) async {
    var value = '';
    await pumpField(
      tester,
      CustomTextField(
        label: 'Field',
        inputFormatters: formatters,
        onChanged: (v) => value = v,
      ),
    );
    await tester.enterText(find.byType(TextField), text);
    return value;
  }

  // Each value either reaches scrcpy as typed or is never accepted.
  final cases = <String, (List<TextInputFormatter>, String, String)>{
    'digits accept a number': (CustomTextField.digitsOnly, '60', '60'),
    'digits reject letters': (CustomTextField.digitsOnly, '6o', ''),
    'signed accepts a leading minus': (
      CustomTextField.signedDigits,
      '-40',
      '-40',
    ),
    'signed rejects an inner minus': (CustomTextField.signedDigits, '4-0', ''),
    'decimal accepts a signed fraction': (
      CustomTextField.signedDecimal,
      '-12.5',
      '-12.5',
    ),
    'decimal rejects letters': (CustomTextField.signedDecimal, 'x-2y0', ''),
    'decimal rejects two points': (CustomTextField.signedDecimal, '1.2.3', ''),
    'bit rate accepts a suffix': (CustomTextField.bitRate, '8M', '8M'),
    'bit rate accepts a lowercase suffix': (
      CustomTextField.bitRate,
      '128k',
      '128k',
    ),
    'bit rate rejects two suffixes': (CustomTextField.bitRate, '8MK', ''),
    'bit rate rejects a suffix first': (CustomTextField.bitRate, 'M8', ''),
  };
  cases.forEach((name, c) {
    testWidgets(name, (tester) async {
      expect(await typeInto(tester, c.$1, c.$2), c.$3);
    });
  });

  // A saved value the pattern rejects must still be deletable, but a
  // shorter paste into a valid value must not slip a bad character in.
  test('shortening is kept only for a value that was already invalid', () {
    final formatter = CustomTextField.digitsOnly.single;
    String edit(String old, String next) => formatter
        .formatEditUpdate(
          TextEditingValue(text: old),
          TextEditingValue(text: next),
        )
        .text;
    expect(edit('8xyz', '8xy'), '8xy');
    expect(edit('1234', '1x'), '1234');
  });
}
