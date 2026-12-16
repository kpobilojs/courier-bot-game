"""ICU plurals, as far as the game's strings use them.

A count is not a number spliced into a sentence. "{count} commands" is wrong
for one command in English, for two, three and four in Russian ("3 ячеек"),
and for everything but three to ten in Arabic. So a string with a count in it
is an ICU plural whose branches are whole sentences, gen_l10n turns it into a
call to intl's plural rules, and the rules pick the branch at runtime.

What intl cannot do is notice a translation that left a form out: a missing
branch silently falls back to `other`, which in Russian is the fraction form.
`FORMS` is what `check_translations.py` holds every language to.

One plural per string, at the top level. Nothing here needs more, and a parser
that accepts more than the strings use is a parser nobody has tested.
"""
import re

# The forms each language must write: the ones a whole-number count reaches,
# as intl 0.20.3 decides them at runtime (`lib/src/plural_rules.dart`), plus
# the `other` ICU requires where no whole number reaches it (Russian). Counts
# below a million: the
# `many` that Spanish, French and Portuguese keep for exact millions is not a
# form this game will ever show.
#
# Exactly these, no more. A `few` in German is not harmless, it is a sign that
# the branches were copied from another language rather than written.
FORMS = {
    'en': {'one', 'other'},
    'de': {'one', 'other'},
    'es': {'one', 'other'},
    'fr': {'one', 'other'},   # `one` is 0 and 1
    'pt': {'one', 'other'},   # `one` is 0 and 1
    'hi': {'one', 'other'},   # `one` is 0 and 1
    'bn': {'one', 'other'},   # `one` is 0 and 1
    'ur': {'one', 'other'},
    # 1, 21, 31 / 2-4, 22-24 / 0, 5-20, 25-30. `other` is reached only by a
    # fraction, but ICU requires it, so it is written, in the fraction form.
    'ru': {'one', 'few', 'many', 'other'},
    # 0 / 1 / 2 / 3-10 / 11-99 / 100-102 and on.
    'ar': {'zero', 'one', 'two', 'few', 'many', 'other'},
    'id': {'other'},
    'ja': {'other'},
    'zh': {'other'},
}

# Forms that stand for a single number and so may say it in words -- Arabic
# says "أمر واحد", a command, and "أمران", two commands, with no numeral at
# all. Every other form covers many numbers and has to show the count: a
# Russian `one` written as "1 команда" would read "1 команда" for 21.
SINGLE = {
    'en': {'one'},
    'de': {'one'},
    'es': {'one'},
    'ur': {'one'},
    'ar': {'zero', 'one', 'two'},
}


class PluralError(ValueError):
    pass


_HEAD = re.compile(r'\{\s*(\w+)\s*,\s*plural\s*,')
_FORM = re.compile(r'\s*(=\d+|\w+)\s*\{')


def _block_end(text, start):
    """Index just past the brace block that opens at `text[start]`."""
    depth = 0
    for i in range(start, len(text)):
        if text[i] == '{':
            depth += 1
        elif text[i] == '}':
            depth -= 1
            if depth == 0:
                return i + 1
    raise PluralError(f'unbalanced braces in {text!r}')


def parse(text):
    """`(selector, {form: sentence}, before, after)`, or None for no plural."""
    i = 0
    while i < len(text):
        if text[i] != '{':
            i += 1
            continue
        end = _block_end(text, i)
        head = _HEAD.match(text, i)
        if head is None:
            i = end
            continue
        forms = {}
        j = head.end()
        while True:
            form = _FORM.match(text, j)
            if form is None:
                break
            body_end = _block_end(text, form.end() - 1)
            if form.group(1) in forms:
                raise PluralError(f'{form.group(1)} twice in {text!r}')
            forms[form.group(1)] = text[form.end():body_end - 1]
            j = body_end
        if text[j:end - 1].strip():
            raise PluralError(f'cannot read {text[j:end - 1]!r} in {text!r}')
        if not forms:
            raise PluralError(f'a plural with no forms in {text!r}')
        after = text[end:]
        if parse(after) is not None:
            raise PluralError(f'more than one plural in {text!r}')
        return head.group(1), forms, text[:i], after
    return None


def shown(text):
    """Every word the string can put on the screen, without the ICU around it.

    For the font cutter: `few`, `two` and `zero` are syntax, and an Arabic face
    asked to carry an f, a w and a z for them is being cut to the wrong text.
    """
    found = parse(text)
    if found is None:
        return text
    _, forms, before, after = found
    return before + ''.join(forms.values()) + after
