import 'package:flutter_test/flutter_test.dart';
import 'package:wishlist/shared/widgets/text_form_fields/validators/password_validator.dart';

void main() {
  group('PasswordValidator', () {
    test('minimum length is 8, aligned with supabase/config.toml', () {
      expect(PasswordValidator.minLength, 8);
    });

    test('hasMinLength rejects 7 characters and accepts 8', () {
      expect(PasswordValidator.hasMinLength('Abcde1!'), isFalse);
      expect(PasswordValidator.hasMinLength('Abcdef1!'), isTrue);
    });

    test('hasMinLength measures the raw length, whitespace included', () {
      expect(PasswordValidator.hasMinLength(' Abcde1!'), isTrue);
      expect(PasswordValidator.hasMinLength('Abcde1! '), isTrue);
      expect(PasswordValidator.hasMinLength(' Abc1! '), isFalse);
      expect(PasswordValidator.isValid(' Abcde1! '), isTrue);
    });

    test('isValid rejects null, empty and 6-7 character passwords', () {
      expect(PasswordValidator.isValid(null), isFalse);
      expect(PasswordValidator.isValid(''), isFalse);
      expect(PasswordValidator.isValid('Abc1!x'), isFalse);
      expect(PasswordValidator.isValid('Abcd1!x'), isFalse);
    });

    test('isValid accepts a password meeting every requirement', () {
      expect(PasswordValidator.isValid('Abcdef1!'), isTrue);
    });

    test('isValid rejects a long password missing a character class', () {
      expect(PasswordValidator.isValid('abcdefgh1!'), isFalse);
      expect(PasswordValidator.isValid('ABCDEFGH1!'), isFalse);
      expect(PasswordValidator.isValid('Abcdefgh!!'), isFalse);
      expect(PasswordValidator.isValid('Abcdefgh12'), isFalse);
    });

    test(
      'symbols are exactly the 32 ASCII punctuation characters, as GoTrue',
      () {
        final asciiPunctuation = [
          for (var c = 0x21; c <= 0x7E; c++)
            if (!RegExp('[A-Za-z0-9]').hasMatch(String.fromCharCode(c)))
              String.fromCharCode(c),
        ];
        expect(
          PasswordValidator.symbols.split('').toSet(),
          asciiPunctuation.toSet(),
        );
        expect(PasswordValidator.symbols.length, 32);
      },
    );

    test('hasSpecialChar accepts every symbol GoTrue accepts', () {
      for (final symbol in PasswordValidator.symbols.split('')) {
        expect(
          PasswordValidator.hasSpecialChar('Abcdef1$symbol'),
          isTrue,
          reason: '"$symbol" should count as a special character',
        );
      }
    });

    test('isValid accepts passwords whose only symbol was refused before', () {
      expect(PasswordValidator.isValid('Mamie-1945'), isTrue);
      expect(PasswordValidator.isValid('Jeanne_45'), isTrue);
      expect(PasswordValidator.isValid('Soleil+12'), isTrue);
      expect(PasswordValidator.isValid("L'ete2024"), isTrue);
      expect(PasswordValidator.isValid('Paris/75000'), isTrue);
    });

    test('hasSpecialChar rejects characters the server does not count', () {
      expect(PasswordValidator.hasSpecialChar('Abcdef1€'), isFalse);
      expect(PasswordValidator.hasSpecialChar('Abcdef1§'), isFalse);
      expect(PasswordValidator.hasSpecialChar('Abcdef1°'), isFalse);
      expect(PasswordValidator.hasSpecialChar('Abcdéf1 '), isFalse);
    });
  });
}
