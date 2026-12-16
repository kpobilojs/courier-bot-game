import 'dart:convert';
import 'dart:io';

import 'package:courier_bot/l10n/app_localizations.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart';

/// Every count the game shows is an ICU plural, and this holds the forms to
/// what a reader sees and to the rules the game actually runs.
///
/// `tool/l10n/check_translations.py` holds each translation to the forms
/// `tool/l10n/plurals.py` says its language needs. That table is copied by
/// hand from intl's rules, and nothing on the Python side can run them. So the
/// second half of this file reads the ARB files the build is made from and
/// asks intl itself: every form a whole number reaches is written, no form is
/// written that nothing reaches, and a form that covers more than one number
/// shows the number. If the table and intl ever disagree, this fails where the
/// Python check passes.
///
/// The first half is the forms written out, one language from each family of
/// rules: English and French (one form for 1, or for 0 and 1), Russian (one,
/// few, many), Arabic (zero, one, two, few, many, other) and Japanese (one form
/// for every number). Written rather than derived: the only way to know a form
/// is right is to have read it.
typedef _Count = String Function(AppLocalizations text, int n);

/// Each plural string, called as the game calls it.
///
/// A program row is asked about a full row, "n of n". Russian and Arabic agree
/// the noun with the row's size, and French, Hindi and Urdu with the slots in
/// use, so a full row reaches whichever form the language turns on, and it is a
/// state a player really sees.
final _plurals = <String, _Count>{
  'tagSlots': (text, n) => text.tagSlots(n),
  'opensInDays': (text, n) => text.opensInDays(n),
  'completionShortest': (text, n) => text.completionShortest(n),
  'deliveryCompleteSemantics': (text, n) => text.deliveryCompleteSemantics(n),
  'programSlotsUsed': (text, n) =>
      text.programSlotsUsed(text.sectionMain, n, n),
};

const _expected = <String, Map<String, Map<int, String>>>{
  'en': {
    'tagSlots': {1: '1 slot', 2: '2 slots'},
    'opensInDays': {1: 'Opens in 1 day', 2: 'Opens in 2 days'},
    'completionShortest': {
      1: '1 command — the shortest there is.',
      2: '2 commands — the shortest there is.',
    },
    'deliveryCompleteSemantics': {
      1: 'Delivery complete. 1 command, which is the shortest possible.',
      2: 'Delivery complete. 2 commands, which is the shortest possible.',
    },
    'programSlotsUsed': {
      1: 'Main: 1 of 1 slot used',
      2: 'Main: 2 of 2 slots used',
    },
  },
  // `one` is 0 as well as 1, so "0 case" is singular.
  'fr': {
    'tagSlots': {0: '0 case', 1: '1 case', 2: '2 cases'},
    'opensInDays': {
      0: 'Ouvre dans 0 jour',
      1: 'Ouvre dans 1 jour',
      2: 'Ouvre dans 2 jours',
    },
    'completionShortest': {
      0: '0 commande, impossible de faire plus court.',
      1: '1 commande, impossible de faire plus court.',
      2: '2 commandes, impossible de faire plus court.',
    },
    'deliveryCompleteSemantics': {
      0:
          "Livraison effectuée. 0 commande, c'est le programme le plus court "
          'possible.',
      1:
          "Livraison effectuée. 1 commande, c'est le programme le plus court "
          'possible.',
      2:
          "Livraison effectuée. 2 commandes, c'est le programme le plus court "
          'possible.',
    },
    'programSlotsUsed': {
      0: 'Principal : 0 case utilisée sur 0',
      1: 'Principal : 1 case utilisée sur 1',
      2: 'Principal : 2 cases utilisées sur 2',
    },
  },
  // One, few, many -- and 21, which is singular again.
  'ru': {
    'tagSlots': {1: '1 ячейка', 3: '3 ячейки', 5: '5 ячеек', 21: '21 ячейка'},
    'opensInDays': {
      1: 'Откроется через 1 день',
      3: 'Откроется через 3 дня',
      5: 'Откроется через 5 дней',
      21: 'Откроется через 21 день',
    },
    'completionShortest': {
      1: '1 команда — короче не бывает.',
      3: '3 команды — короче не бывает.',
      5: '5 команд — короче не бывает.',
      21: '21 команда — короче не бывает.',
    },
    'deliveryCompleteSemantics': {
      1: 'Доставлено. 1 команда — это самая короткая программа.',
      3: 'Доставлено. 3 команды — это самая короткая программа.',
      5: 'Доставлено. 5 команд — это самая короткая программа.',
      21: 'Доставлено. 21 команда — это самая короткая программа.',
    },
    // After "из" the noun is genitive: singular for one, plural otherwise.
    'programSlotsUsed': {
      1: 'Основная: занято 1 из 1 ячейки',
      3: 'Основная: занято 3 из 3 ячеек',
      5: 'Основная: занято 5 из 5 ячеек',
      21: 'Основная: занято 21 из 21 ячейки',
    },
  },
  // One and two in words; three to ten the plural; eleven to ninety-nine the
  // singular accusative; zero and a hundred the singular.
  'ar': {
    'tagSlots': {
      0: '0 خانة',
      1: 'خانة واحدة',
      2: 'خانتان',
      3: '3 خانات',
      11: '11 خانة',
      100: '100 خانة',
    },
    'opensInDays': {
      0: 'يفتح بعد 0 يوم',
      1: 'يفتح بعد يوم واحد',
      2: 'يفتح بعد يومين',
      3: 'يفتح بعد 3 أيام',
      11: 'يفتح بعد 11 يومًا',
      100: 'يفتح بعد 100 يوم',
    },
    'completionShortest': {
      0: '0 أمر — أقصر ما يمكن.',
      1: 'أمر واحد — أقصر ما يمكن.',
      2: 'أمران — أقصر ما يمكن.',
      3: '3 أوامر — أقصر ما يمكن.',
      11: '11 أمرًا — أقصر ما يمكن.',
      100: '100 أمر — أقصر ما يمكن.',
    },
    'deliveryCompleteSemantics': {
      0: 'تم التوصيل. 0 أمر، وهو أقصر برنامج ممكن.',
      1: 'تم التوصيل. أمر واحد، وهو أقصر برنامج ممكن.',
      2: 'تم التوصيل. أمران، وهو أقصر برنامج ممكن.',
      3: 'تم التوصيل. 3 أوامر، وهو أقصر برنامج ممكن.',
      11: 'تم التوصيل. 11 أمرًا، وهو أقصر برنامج ممكن.',
      100: 'تم التوصيل. 100 أمر، وهو أقصر برنامج ممكن.',
    },
    // After "من" the dual is genitive: خانتين, not خانتان.
    'programSlotsUsed': {
      0: 'الرئيسي: تم استخدام 0 من 0 خانة',
      1: 'الرئيسي: تم استخدام 1 من خانة واحدة',
      2: 'الرئيسي: تم استخدام 2 من خانتين',
      3: 'الرئيسي: تم استخدام 3 من 3 خانات',
      11: 'الرئيسي: تم استخدام 11 من 11 خانة',
      100: 'الرئيسي: تم استخدام 100 من 100 خانة',
    },
  },
  // One form for every number, and still a plural in the ARB.
  'ja': {
    'tagSlots': {1: 'スロット1個', 2: 'スロット2個'},
    'opensInDays': {1: '1日後に解放', 2: '2日後に解放'},
    'completionShortest': {1: '命令1個。これより短くはできません。', 2: '命令2個。これより短くはできません。'},
    'deliveryCompleteSemantics': {
      1: '配達完了。命令1個で、これが最短のプログラムです。',
      2: '配達完了。命令2個で、これが最短のプログラムです。',
    },
    'programSlotsUsed': {1: 'メイン：スロット1個中1個を使用', 2: 'メイン：スロット2個中2個を使用'},
  },
};

/// The plural in an ARB message: what it turns on and each form's sentence.
///
/// Only what the game's strings use, one plural per message; the Python
/// checker refuses anything more before an ARB is ever written.
({String selector, Map<String, String> forms})? _plural(String message) {
  final head = RegExp(r'\{\s*(\w+)\s*,\s*plural\s*,').firstMatch(message);
  if (head == null) {
    return null;
  }
  final formHead = RegExp(r'\s*(=\d+|\w+)\s*\{');
  final forms = <String, String>{};
  var at = head.end;
  while (true) {
    final form = formHead.matchAsPrefix(message, at);
    if (form == null) {
      break;
    }
    var depth = 1;
    var end = form.end;
    while (depth > 0) {
      final char = message[end++];
      if (char == '{') {
        depth++;
      } else if (char == '}') {
        depth--;
      }
    }
    forms[form.group(1)!] = message.substring(form.end, end - 1);
    at = end;
  }
  return (selector: head.group(1)!, forms: forms);
}

/// The ARB files the build is generated from, by language code.
Map<String, Map<String, Object?>> _arbs() {
  final arbs = <String, Map<String, Object?>>{};
  for (final file in Directory('lib/l10n').listSync().whereType<File>()) {
    if (file.path.endsWith('.arb')) {
      final arb = jsonDecode(file.readAsStringSync()) as Map<String, Object?>;
      arbs[arb['@@locale']! as String] = arb;
    }
  }
  return arbs;
}

/// The plural category intl's rule gives [n] in [locale], with no shortcut.
String _category(String locale, int n) => Intl.pluralLogic(
  n,
  locale: locale,
  zero: 'zero',
  one: 'one',
  two: 'two',
  few: 'few',
  many: 'many',
  other: 'other',
  useExplicitNumberCases: false,
);

/// Enough whole numbers to show every pattern the rules have: Russian and
/// Arabic repeat every hundred.
const _counts = 1000;

void main() {
  group('the form a reader sees', () {
    for (final MapEntry(key: code, value: strings) in _expected.entries) {
      test(code, () async {
        final text = await AppLocalizations.delegate.load(Locale(code));
        for (final MapEntry(key: key, value: lines) in strings.entries) {
          for (final MapEntry(key: n, value: line) in lines.entries) {
            expect(_plurals[key]!(text, n), line, reason: '$code $key $n');
          }
        }
      });
    }

    test('every plural string is written out above', () {
      final english = _arbs()['en']!;
      final plurals = {
        for (final MapEntry(:key, :value) in english.entries)
          if (!key.startsWith('@') && _plural(value! as String) != null) key,
      };
      expect(_plurals.keys.toSet(), plurals);
      for (final MapEntry(key: code, value: strings) in _expected.entries) {
        expect(strings.keys.toSet(), plurals, reason: code);
      }
    });
  });

  test('every plural in every ARB has the forms intl reaches, and no more', () {
    final arbs = _arbs();
    expect(arbs.keys, hasLength(AppLocalizations.supportedLocales.length));
    var checked = 0;
    for (final MapEntry(key: locale, value: messages) in arbs.entries) {
      // Which whole numbers each category of this language's rule takes.
      final reached = <String, List<int>>{};
      for (var n = 0; n <= _counts; n++) {
        reached.putIfAbsent(_category(locale, n), () => []).add(n);
      }
      for (final MapEntry(:key, :value) in messages.entries) {
        if (key.startsWith('@')) {
          continue;
        }
        final plural = _plural(value! as String);
        if (plural == null) {
          continue;
        }
        checked++;
        final (:selector, :forms) = plural;
        final where = '$locale $key';

        // ICU requires `other` even where no whole number reaches it: Russian
        // keeps it for fractions. Anything else written is dead; anything
        // reached and not written silently becomes `other`.
        expect(forms.keys.toSet(), {
          ...reached.keys,
          'other',
        }, reason: '$where: intl reaches ${reached.keys.toList()}');

        // A form that stands for one number may say it in words ("خانتان").
        // Any other form must show the number: Russian `one` is 21 too, and
        // an `other` no whole number reaches still stands for every fraction.
        for (final MapEntry(key: form, value: sentence) in forms.entries) {
          final numbers = reached[form] ?? const <int>[];
          if (numbers.length == 1) {
            continue;
          }
          final covers = numbers.isEmpty
              ? 'fractions'
              : '${numbers.take(4).join(', ')}...';
          expect(
            sentence,
            contains('{$selector}'),
            reason:
                '$where: $form covers $covers but does not show '
                '{$selector}',
          );
        }
      }
    }
    // Five plural strings in thirteen languages; a parser that found none
    // would pass everything above.
    expect(checked, _plurals.length * arbs.length);
  });
}
