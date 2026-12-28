import 'package:flutter_test/flutter_test.dart';
import 'package:vtools_2/core/calculation_engine.dart';
import 'package:vtools_2/features/education_api/gutendex.dart';

void main() {
  group('CalculationEngine', () {
    const engine = CalculationEngine();
    test('evaluates arithmetic and powers', () {
      expect(engine.evaluate('(2 + 3) * 4'), 20);
      expect(engine.evaluate('2^3'), 8);
    });
    test('evaluates degree-mode trigonometry', () {
      expect(engine.evaluate('sin(30)'), closeTo(.5, 1e-9));
    });
    test('rejects malformed and non-finite expressions', () {
      expect(() => engine.evaluate('1 / 0'), throwsFormatException);
      expect(() => engine.evaluate('not a formula'), throwsFormatException);
    });
  });

  group('UnitConverter', () {
    test(
      'converts distance',
      () => expect(UnitConverter.convert(1, 'Kilometer', 'Meter'), 1000),
    );
    test(
      'converts affine temperatures',
      () => expect(
        UnitConverter.convert(0, 'Celsius', 'Fahrenheit'),
        closeTo(32, 1e-8),
      ),
    );
    test(
      'rejects incompatible dimensions',
      () => expect(
        () => UnitConverter.convert(2, 'Meter', 'Kilogram'),
        throwsFormatException,
      ),
    );
  });

  test(
    'parses real-shaped Gutenberg book JSON without fake fallback content',
    () {
      final book = GutenbergBook.fromJson({
        'id': 123,
        'title': 'A book',
        'authors': [
          {'name': 'Author, Example'},
        ],
        'subjects': ['History'],
        'languages': ['en'],
        'download_count': 42,
        'formats': {
          'text/html': 'https://www.gutenberg.org/ebooks/123.html.images',
        },
      });
      expect(book.title, 'A book');
      expect(book.authors, ['Author, Example']);
      expect(book.webUrl, startsWith('https://'));
    },
  );
}
