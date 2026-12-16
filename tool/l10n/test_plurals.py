#!/usr/bin/env python3
"""Tests for the ICU plural reader and the translation checker built on it.

Run from the repository root:

    python3 -m unittest discover -s tool/l10n -p test_plurals.py

Standard library only, so CI runs it beside `check_translations.py` in the part
of the job that installs nothing. Both that check and the font cutter read
plurals through `plurals.py`; a parser that quietly accepts a broken string
would let both of them pass one.
"""
import pathlib
import sys
import unittest

sys.path.insert(0, str(pathlib.Path(__file__).resolve().parent))

import check_translations as check  # noqa: E402
from plurals import PluralError, parse, shown  # noqa: E402

COMMANDS = ('{count, plural, one{{count} command — the shortest there is.} '
            'other{{count} commands — the shortest there is.}}')
SLOTS_USED = ('{section}: {limit, plural, one{{used} of {limit} slot used} '
              'other{{used} of {limit} slots used}}')
COUNT = {'count': 'int'}
USED = {'section': 'String', 'used': 'int', 'limit': 'int'}


class ParseTest(unittest.TestCase):
    def test_reads_selector_forms_and_the_text_around(self):
        selector, forms, before, after = parse('Now: {n, plural, one{a} other{b}}!')
        self.assertEqual(selector, 'n')
        self.assertEqual(forms, {'one': 'a', 'other': 'b'})
        self.assertEqual((before, after), ('Now: ', '!'))

    def test_a_string_without_a_plural_is_none(self):
        self.assertIsNone(parse('Level {number} of {count}'))

    def test_a_branch_of_one_word_is_a_sentence(self):
        _, forms, _, _ = parse('{count, plural, two{خانتان} other{{count} خانة}}')
        self.assertEqual(forms['two'], 'خانتان')

    def test_rejects_unbalanced_braces(self):
        with self.assertRaises(PluralError):
            parse('{count, plural, one{{count} command} other{{count} commands}')

    def test_rejects_two_plurals(self):
        with self.assertRaises(PluralError):
            parse('{a, plural, other{x}} and {b, plural, other{y}}')

    def test_rejects_stray_text_between_forms(self):
        with self.assertRaises(PluralError):
            parse('{count, plural, one{x} stray other{y}}')

    def test_rejects_a_form_written_twice(self):
        with self.assertRaises(PluralError):
            parse('{count, plural, one{x} one{y} other{z}}')


class ShownTest(unittest.TestCase):
    def test_keeps_the_sentences_and_drops_the_keywords(self):
        text = shown('Before {count, plural, zero{Z} few{F} other{O}} after')
        self.assertTrue(text.startswith('Before '))
        self.assertTrue(text.endswith(' after'))
        for part in ('Z', 'F', 'O'):
            self.assertIn(part, text)
        for keyword in ('plural', 'zero', 'few', 'other'):
            self.assertNotIn(keyword, text)

    def test_a_plain_string_is_itself(self):
        self.assertEqual(shown('Opens tomorrow'), 'Opens tomorrow')


class PluralProblemsTest(unittest.TestCase):
    def problems(self, locale, text, english=COMMANDS, types=COUNT):
        return check.plural_problems(locale, 'k', text, types, english)

    def test_a_correct_russian_plural_passes(self):
        self.assertEqual(self.problems(
            'ru', '{count, plural, one{{count} команда} few{{count} команды} '
                  'many{{count} команд} other{{count} команды}}'), [])

    def test_russian_without_few_fails(self):
        found = self.problems(
            'ru', '{count, plural, one{{count} команда} many{{count} команд} '
                  'other{{count} команды}}')
        self.assertEqual(len(found), 1)
        self.assertIn("no ['few'] form", found[0])

    def test_a_german_few_fails(self):
        found = self.problems(
            'de', '{count, plural, one{{count} Befehl} few{{count} Befehle} '
                  'other{{count} Befehle}}')
        self.assertEqual(len(found), 1)
        self.assertIn("['few']", found[0])

    def test_russian_one_must_show_the_count(self):
        # A Russian `one` is 21 as well as 1.
        found = self.problems(
            'ru', '{count, plural, one{одна команда} few{{count} команды} '
                  'many{{count} команд} other{{count} команды}}')
        self.assertEqual(len(found), 1)
        self.assertIn('one covers more than one number', found[0])

    def test_arabic_one_and_two_may_say_it_in_words(self):
        self.assertEqual(self.problems(
            'ar', '{count, plural, zero{{count} أمر} one{أمر واحد} two{أمران} '
                  'few{{count} أوامر} many{{count} أمرًا} other{{count} أمر}}'),
            [])

    def test_a_plain_translation_of_a_plural_fails(self):
        found = self.problems('fr', '{count} commandes')
        self.assertEqual(len(found), 1)
        self.assertIn('must be a plural', found[0])

    def test_a_branch_that_drops_a_name_fails(self):
        found = self.problems(
            'fr', '{section}: {limit, plural, one{case sur {limit}} '
                  'other{{used} cases sur {limit}}}',
            english=SLOTS_USED, types=USED)
        self.assertEqual(found, ['fr: k one drops {used}'])

    def test_a_name_moved_into_every_branch_is_still_read(self):
        self.assertEqual(self.problems(
            'fr', '{limit, plural, one{{section} : {used} sur {limit} case} '
                  'other{{section} : {used} sur {limit} cases}}',
            english=SLOTS_USED, types=USED), [])

    def test_a_single_form_may_drop_only_the_selector(self):
        found = self.problems(
            'ar', '{section}: {limit, plural, zero{{used} من {limit} خانة} '
                  'one{خانة واحدة} two{{used} من خانتين} few{{used} من {limit} '
                  'خانات} many{{used} من {limit} خانة} other{{used} من '
                  '{limit} خانة}}',
            english=SLOTS_USED, types=USED)
        self.assertEqual(found, ['ar: k one drops {used}'])

    def test_a_plural_on_a_string_is_refused(self):
        found = check.plural_problems(
            'en', 'k', '{name, plural, one{a} other{{name} b}}', {'name': 'String'},
            '{name, plural, one{a} other{{name} b}}')
        self.assertEqual(len(found), 1)
        self.assertIn('not a number', found[0])


class PlaceholdersTest(unittest.TestCase):
    def test_a_plural_branch_is_not_a_placeholder(self):
        self.assertEqual(
            check.placeholders('{count, plural, two{خانتان} other{{count} خانة}}'),
            ['count'])

    def test_names_before_inside_and_after(self):
        self.assertEqual(check.placeholders(SLOTS_USED),
                         ['limit', 'section', 'used'])


class CountRuleTest(unittest.TestCase):
    def test_a_number_in_a_sentence_must_be_a_plural(self):
        ui = {'tagSlots': ('{count} slots', '', COUNT)}
        found = check.count_problems(ui, set())
        self.assertEqual(len(found), 1)
        self.assertIn('tagSlots', found[0])
        self.assertIn('not a plural', found[0])

    def test_unless_it_is_named_as_not_a_count(self):
        ui = {'progressCount': ('{done} / {total}', '',
                                {'done': 'int', 'total': 'int'})}
        self.assertEqual(check.count_problems(ui, {'progressCount'}), [])

    def test_the_exemption_list_stays_honest(self):
        ui = {
            'plural': (COMMANDS, '', COUNT),
            'words': ('Opens tomorrow', '', {}),
        }
        found = check.count_problems(ui, {'plural', 'words', 'gone'})
        self.assertEqual(len(found), 3)
        self.assertIn('plural is a plural', found[0])
        self.assertIn('words is in NOT_A_COUNT but is given no number',
                      found[1])
        self.assertIn('gone, which is not a UI key', found[2])

    def test_the_real_strings_pass(self):
        self.assertEqual(check.count_problems(), [])


class DeclarationRuleTest(unittest.TestCase):
    def test_an_undeclared_count_fails(self):
        # The count rule reads types, so it cannot see this one; gen_l10n
        # would type it Object and build it.
        ui = {'tagSlots': ('{count} slots', '', {})}
        self.assertEqual(check.count_problems(ui, set()), [])
        found = check.declaration_problems(ui)
        self.assertEqual(len(found), 1)
        self.assertIn('tagSlots reads {count} without declaring', found[0])

    def test_an_undeclared_name_inside_a_branch_fails(self):
        ui = {'k': (SLOTS_USED, '', {'section': 'String', 'limit': 'int'})}
        found = check.declaration_problems(ui)
        self.assertEqual(len(found), 1)
        self.assertIn('k reads {used}', found[0])

    def test_a_declared_name_never_read_fails(self):
        ui = {'k': ('Opens tomorrow', '', {'days': 'int'})}
        self.assertEqual(check.declaration_problems(ui),
                         ['en: k declares {days} but never reads it'])

    def test_a_selector_is_read_even_where_no_branch_shows_it(self):
        ui = {'k': ('{count, plural, one{one slot} other{some slots}}', '',
                    COUNT)}
        self.assertEqual(check.declaration_problems(ui), [])

    def test_the_real_strings_pass(self):
        self.assertEqual(check.declaration_problems(), [])


if __name__ == '__main__':
    unittest.main()
