#!/usr/bin/env python3
"""Rotate wide levels a quarter turn clockwise, so no board is wider than tall.

A portrait phone gives a board far more height than width, and a wide level
wastes it: measured over the catalogue on a 390x844 screen, boards fill 50% of
the free area as authored and 73% rotated, and the worst go from 28% to 65%.

The rotation is safe in a way a redesign would not be. Every command the game
has is *relative* -- forward, turn, action -- so rotating the world rotates
nothing the program can observe. A quarter turn is an isomorphism of the game:
the shortest program is the same token sequence, and whatever was true of its
uniqueness before is true after. That is checkable rather than argued, and
`tool/solve_levels.dart` is the check: its output must be identical except for
the board shapes.

Clockwise, so that ice and belts running east end up running down the screen
rather than up it -- falling reads better than climbing.

    python3 tool/rotate_levels.py            # report what would change
    python3 tool/rotate_levels.py --apply    # rewrite the files
"""
import argparse
import glob
import json
import sys

# north -> east -> south -> west, one quarter turn clockwise.
TURN = {'north': 'east', 'east': 'south', 'south': 'west', 'west': 'north'}

# Fields holding a single cell, and fields holding a list of them. Both may
# carry a direction; every one that does is rotated with it.
CELL_FIELDS = ('robot', 'parcel', 'dock')
LIST_FIELDS = ('walls', 'ice', 'conveyors', 'balloons')


def rotate_cell(cell, height):
    """(x, y) in a board `height` tall -> its place a quarter turn clockwise."""
    out = dict(cell)
    out['x'] = height - 1 - cell['y']
    out['y'] = cell['x']
    if 'direction' in cell:
        out['direction'] = TURN[cell['direction']]
    return out


def rotate_level(level):
    height = level['height']
    out = dict(level)
    out['width'], out['height'] = level['height'], level['width']
    for field in CELL_FIELDS:
        if field in level:
            out[field] = rotate_cell(level[field], height)
    for field in LIST_FIELDS:
        if field in level:
            out[field] = [rotate_cell(c, height) for c in level[field]]
    return out


def main():
    parser = argparse.ArgumentParser()
    parser.add_argument('--apply', action='store_true')
    args = parser.parse_args()

    changed = 0
    for path in sorted(glob.glob('assets/levels/*/*.json')):
        with open(path) as handle:
            level = json.load(handle)
        if level['width'] <= level['height']:
            continue
        rotated = rotate_level(level)
        changed += 1
        print('%-34s %dx%-2d -> %dx%-2d  %s'
              % (path.split('/')[-1], level['width'], level['height'],
                 rotated['width'], rotated['height'], level['title']))
        if args.apply:
            with open(path, 'w') as handle:
                json.dump(rotated, handle, indent=2)
                handle.write('\n')

    print('\n%d levels %s' % (changed, 'rotated' if args.apply else 'would rotate'))
    if not args.apply:
        print('re-run with --apply, then diff tool/solve_levels.dart against its baseline')
    return 0


if __name__ == '__main__':
    sys.exit(main())
