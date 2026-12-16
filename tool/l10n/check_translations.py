#!/usr/bin/env python3
"""Every translation must carry the same keys, the same placeholders, and the
plural forms its own language has -- and English must be set like the rest.

A dropped `{count}` is not a typo, it is a crash or a sentence with a hole in
it, and neither shows up until someone plays the game in that language. A
dropped plural form is quieter still: intl falls back to `other`, and the
Russian player reads "1 команды" on the one screen nobody who wrote it saw.

Quieter again is punctuation. Nobody diffs English against twelve translations
to see that it alone says "P1 x2" and "is full - edit a slot", so it said them
for as long as nothing looked.
"""
import importlib, pathlib, re, sys

HERE = pathlib.Path(__file__).parent
sys.path.insert(0, str(HERE))
sys.path.insert(0, str(HERE / 'translations'))
from ui_strings import UI
from build_arb import level_keys
from plurals import FORMS, SINGLE, PluralError, parse

LOCALES = ['ru', 'es', 'fr', 'pt', 'zh', 'hi', 'bn', 'ar', 'ur', 'id', 'ja', 'de']

# UI strings that are given a number and are still not plurals, because no
# word in them agrees with it. Every other string given an int or a num must
# be a plural in English, so a new "{count} things" fails here instead of in
# Russian. "{count} slots" and "Opens in {days} days" were exactly that, and
# read "3 ячеек" and "بعد 11 أيام" for as long as nothing checked.
NOT_A_COUNT = {
    'progressCount',        # "4 / 50": two numbers and a slash
    'tagProcedure',         # "P1 ×3": a multiplier sign, not a noun
    'levelOfCount',         # "Level 3 of 50": a position in a list
    'levelCardSolved',      # {number} names a level
    'levelCardNotSolved',
    'levelCardLocked',
    'slotOfSection',        # {index} names a slot
    'slotWithCommand',
    'slotEmpty',
    'slotEmptyTooltip',
    'statusPausedOnStep',   # "step 3 of 7": a position in a run
}


# ASCII stand-ins for characters the rest of the app uses.
#
# The interface text moved into `ui_strings.py` as plain ASCII and stayed that
# way while all twelve translations were typeset properly: `tagProcedure` said
# "P1 x{count}" where every other locale has ×, and `sectionFull` and
# `slotStoppedHere` used a spaced hyphen where eleven have an em dash. English
# was the odd one out inside its own app -- `completionShortest` and a level
# line already used the dash. The comments in this file and in `build_arb.py`
# had been writing "P1 ×3" and "P1 x2" for the same string, which is how long
# it went unread.
#
# Three patterns, each one a mistake this inventory has actually made. It is
# not a style guide: a hyphen inside a word, a colon and a full stop are none
# of its business.
ASCII_STANDINS = [
    (re.compile(r'(?<=\S) - (?=\S)'), 'a spaced hyphen', 'an em dash, "—"'),
    (re.compile(r'\.\.\.'), 'three full stops', 'an ellipsis, "…"'),
    (re.compile(r'\bx(?=\{)'), 'a letter x before a count',
     'a multiplication sign, "×"'),
]


def typography_problems(ui=None):
    """English is written with the characters the other twelve are written
    with.

    Only the UI inventory: level titles and lines are authored elsewhere and
    reach the ARB through `build_arb.level_keys`.
    """
    ui = UI if ui is None else ui
    problems = []
    for key, (english, _, _) in ui.items():
        for pattern, found, want in ASCII_STANDINS:
            if pattern.search(english):
                problems.append(
                    f'en: {key} uses {found} where the rest of the app uses '
                    f'{want}: {english!r}')
    return problems


def placeholders(text):
    """Every name the string reads, a plural's selector among them.

    A plural is read through its parts, because a branch is braces too: the
    Arabic `two{خانتان}` is a sentence of one word, not a placeholder.
    """
    try:
        found = parse(text)
    except PluralError:
        found = None  # reported by plural_problems; read what is there
    if found is None:
        return sorted(set(
            re.findall(r'\{\s*(\w+)\s*(?:\}|,\s*plural\s*,)', text)))
    selector, forms, before, after = found
    names = {selector}
    for part in (before, after, *forms.values()):
        names.update(placeholders(part))
    return sorted(names)


def _numbers(types):
    return sorted(name for name, typ in types.items() if typ in ('int', 'num'))


def plural_problems(locale, key, text, types, english):
    """What is wrong with the plural in `text`, for a reader of `locale`.

    `english` is the string `text` translates; for English, `text` itself.
    """
    try:
        found = parse(text)
    except PluralError as error:
        return [f'{locale}: {key} {error}']
    if found is None:
        if _is_plural(english):
            return [f'{locale}: {key} counts something, so it must be a plural '
                    f'with the forms {sorted(FORMS[locale])}']
        return []
    selector, forms, before, after = found
    problems = []
    if types.get(selector) not in ('int', 'num'):
        problems.append(
            f'{locale}: {key} plural turns on {{{selector}}}, which is not a '
            f'number this string is given')
    want = FORMS.get(locale)
    if want is None:
        return problems + [f'{locale}: no plural forms recorded in plurals.py']
    missing, extra = sorted(want - set(forms)), sorted(set(forms) - want)
    if missing:
        problems.append(f'{locale}: {key} has no {missing} form')
    if extra:
        problems.append(f'{locale}: {key} has {extra}, which the language '
                        f'does not use for a whole number')
    # A branch is a whole sentence, so it reads every name the English reads.
    # The whole-string placeholder check cannot see this: a branch that loses
    # {used} passes it as long as another branch keeps it.
    others = set(placeholders(english)) - {selector}
    for form, sentence in forms.items():
        if not sentence.strip():
            problems.append(f'{locale}: {key} {form} is empty')
        shown = set(placeholders(before + sentence + after))
        for name in sorted(others - shown):
            problems.append(f'{locale}: {key} {form} drops {{{name}}}')
        if form in SINGLE.get(locale, set()):
            continue
        if '{' + selector + '}' not in sentence:
            problems.append(
                f'{locale}: {key} {form} covers more than one number but does '
                f'not show {{{selector}}}')
    return problems


def count_problems(ui=None, not_a_count=None):
    """A UI string given a number is a plural, unless NOT_A_COUNT says why not.

    "Given a number" means declared int or num; `declaration_problems` is what
    stops a count from escaping this by not being declared at all.
    """
    ui = UI if ui is None else ui
    not_a_count = NOT_A_COUNT if not_a_count is None else not_a_count
    problems = []
    for key, (english, _, types) in ui.items():
        numbers = _numbers(types)
        if key in not_a_count:
            if not numbers:
                problems.append(f'en: {key} is in NOT_A_COUNT but is given no '
                                f'number')
            elif _is_plural(english):
                problems.append(f'en: {key} is a plural, so it does not belong '
                                f'in NOT_A_COUNT')
        elif numbers and not _is_plural(english):
            problems.append(
                f'en: {key} is given {numbers} but is not a plural. Make it '
                f'one, or add it to NOT_A_COUNT with the reason no word in it '
                f'agrees with the number')
    for key in sorted(set(not_a_count) - set(ui)):
        problems.append(f'en: NOT_A_COUNT names {key}, which is not a UI key')
    return problems


def declaration_problems(ui=None):
    """Every name an English string reads has a declared type, and no more.

    The count rule reads the declared types, so it can only see a count that
    was declared. gen_l10n does not insist: a placeholder with no declaration
    compiles, typed `Object`. "{count} slots" written with no type would
    therefore pass the count rule, build, and read "3 ячеек" again.
    """
    ui = UI if ui is None else ui
    problems = []
    for key, (english, _, types) in ui.items():
        read = set(placeholders(english))
        for name in sorted(read - set(types)):
            problems.append(
                f'en: {key} reads {{{name}}} without declaring its type. A '
                f'count is "int", and then the string must be a plural')
        for name in sorted(set(types) - read):
            problems.append(f'en: {key} declares {{{name}}} but never reads it')
    return problems


def check_english():
    problems = declaration_problems() + count_problems() + typography_problems()
    for key, (english, _, types) in UI.items():
        problems += plural_problems('en', key, english, types, english)
    return problems


def check(locale):
    problems = []
    try:
        mod = importlib.import_module(locale)
    except ModuleNotFoundError:
        return [f'{locale}: no translation file yet']
    table = dict(mod.UI)
    table.update(getattr(mod, 'LEVELS', {}))
    expected = dict(UI)
    expected.update(level_keys())
    for key in sorted(set(expected) - set(table)):
        problems.append(f'{locale}: missing key {key}')
    for key in sorted(set(table) - set(expected)):
        problems.append(f'{locale}: unknown key {key}')
    for key, (english, _, types) in expected.items():
        if key not in table:
            continue
        want, got = placeholders(english), placeholders(table[key])
        if want != got:
            problems.append(
                f'{locale}: {key} placeholders {got} but English has {want}')
        if not table[key].strip():
            problems.append(f'{locale}: {key} is empty')
        problems += plural_problems(locale, key, table[key], types, english)
    return problems


def _is_plural(english):
    # A broken English plural is reported once, by check_english.
    try:
        return parse(english) is not None
    except PluralError:
        return False


if __name__ == '__main__':
    only = sys.argv[1:] or LOCALES
    found = check_english()
    for locale in only:
        found += check(locale)
    print('\n'.join(found) if found else f'{len(only)} locale(s) consistent')
    sys.exit(1 if found else 0)
