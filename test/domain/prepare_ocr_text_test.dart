import 'package:allergy_scanner/domain/use_cases/prepare_ocr_text.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('cleans known printed words and preserves the label structure', () {
    expect(
      prepareOcrText(
        '  Składniki:\u00a0 S0J0WE,\r\nmi-\r\nlk, ﬁbre.\nMay contain nuts.  ',
      ),
      'Składniki: SOJOWE,\nmilk, fibre.\nMay contain nuts.',
    );
  });

  test(
    'keeps uncertain readings, quantities, absence claims and disconnected photos',
    () {
      const text =
          'No milk, gluten-free, 0.5%, E100, m1eko, xy-\nza, A0B.\n---\nMay contain ???';
      expect(prepareOcrText(text), text);
    },
  );
}
