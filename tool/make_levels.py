import json, os

OUT = 'assets/levels'

def level(n, title, instruction, w, h, robot, direction, parcel, dock,
          walls=(), ice=(), conveyors=(), balloons=(), commands=None,
          limit=8, proc=0, par=1):
    # The free demo is the starter pack; everything past it is the unlock.
    pack = 'starter' if n <= 14 else 'depot'
    commands = commands or ['forward', 'left', 'right', 'action']
    if proc > 0 and 'procedure1' not in commands:
        commands = commands + ['procedure1']
    data = {
        'schemaVersion': 4 if balloons else (3 if (ice or conveyors) else 2),
        'id': f'starter-{n:03d}',
        'packId': pack,
        'title': title,
        'instruction': instruction,
        'width': w,
        'height': h,
        'robot': {'x': robot[0], 'y': robot[1], 'direction': direction},
        'parcel': {'x': parcel[0], 'y': parcel[1]},
        'dock': {'x': dock[0], 'y': dock[1]},
        'walls': [{'x': x, 'y': y} for x, y in walls],
    }
    if ice:
        data['ice'] = [{'x': x, 'y': y} for x, y in ice]
    if conveyors:
        data['conveyors'] = [{'x': x, 'y': y, 'direction': d} for x, y, d in conveyors]
    if balloons:
        data['balloons'] = [{'x': x, 'y': y} for x, y in balloons]
    data['allowedCommands'] = commands
    data['instructionLimit'] = limit
    data['procedureSlots'] = proc
    data['parCommands'] = par
    path = os.path.join(OUT, pack, f'starter-{n:03d}.json')
    with open(path, 'w') as f:
        json.dump(data, f, indent=2)
        f.write('\n')
    return path

# =============================================================================
# Cells arrive on a strict ten-level grid (D-024): walls at 5, ice at 15,
# conveyors at 25, balloons at 35. A block is filled before the next begins, so
# the promise "something new at 25" is one the player can rely on.
# =============================================================================

# --- 1-14: the language ------------------------------------------------------
# Four commands, the slot limit and the procedure. Walls arrive at 5; before
# that the board is open and the only thing to learn is the robot.

# 003 — turning is a command too, and it costs a slot.
level(3, 'The long way',
      'Every turn is a command. The route that looks shortest is not always the '
      'shortest program.',
      5, 4, (0, 3), 'east', (2, 3), (4, 0),
      commands=['forward', 'left', 'right', 'action'], limit=10, par=10)

# 004 — the slot limit, before any wall makes it look like a routing problem.
level(4, 'Count them out',
      'Only so many commands fit. Spend them where they take you furthest.',
      6, 3, (0, 1), 'east', (1, 1), (5, 1),
      commands=['forward', 'action'], limit=7, par=7)

# 006 — walls, one level after they appear.
level(6, 'Two doors',
      'Two gaps in the wall, and only one of them is on your way.',
      5, 4, (0, 1), 'east', (0, 1), (4, 3),
      walls=[(2, 1), (2, 3), (4, 0)],
      limit=11, par=11)

# 013 — the procedure carries a turn as well as a step.
level(13, 'Corner to corner',
      'The step that gets you round one corner gets you round all of them.',
      6, 6, (0, 0), 'east', (0, 0), (5, 5),
      walls=[(1, 1), (2, 1), (3, 1), (4, 1),
             (1, 3), (2, 3), (3, 3), (4, 3)],
      limit=7, proc=4, par=11)

# 014 — the last of the language, and the tightest.
level(14, 'Everything you have',
      'The same four-step block does three of the legs \u2014 turn between the '
      'calls to aim it.',
      7, 4, (0, 0), 'east', (0, 0), (6, 3),
      walls=[(2, 0), (2, 1), (4, 2), (4, 3)],
      limit=9, proc=4, par=13)

# --- 15-24: ice --------------------------------------------------------------

# 010 — ice, first contact: one Forward crosses the whole rink.
level(15, 'Slick floor',
      'The pale tiles are ice. Step onto them and the robot keeps going until the ice runs out.',
      7, 3, (0, 1), 'east', (0, 1), (6, 1),
      ice=[(1, 1), (2, 1), (3, 1), (4, 1), (5, 1)],
      commands=['forward', 'action'], limit=3, par=3)

# 011 — the ice decides where the slide ends, not the player.
level(16, 'Stop short',
      'A slide only ends where the ice does, or where a wall does. Plan for where you land.',
      6, 4, (0, 2), 'east', (0, 2), (4, 1),
      walls=[(5, 2)],
      ice=[(1, 2), (2, 2), (3, 2), (4, 2)],
      limit=5, par=5)

# 012 — one rink across, one rink down.
level(17, 'Two directions',
      'Ice keeps whatever direction you brought to it. Use one field going down and one going across.',
      6, 6, (2, 0), 'south', (2, 0), (5, 4),
      ice=[(2, 1), (2, 2), (2, 3), (3, 4), (4, 4)],
      limit=5, par=5)

# 013 — two lanes of ice, and only one of them ends anywhere useful.
level(18, 'Pick your side',
      'Two lanes of ice, both heading east. Only one of them puts the robot where it needs to be.',
      7, 5, (0, 2), 'east', (0, 2), (5, 4),
      walls=[(6, 3), (6, 4), (1, 1)],
      ice=[(2, 1), (3, 1), (4, 1), (5, 1), (2, 3), (3, 3), (4, 3)],
      limit=9, par=9)

# 014 — a solid block in the middle, so the lap is the only way round it.
level(19, 'Round the rink',
      'One slide and one turn is the whole lap. The ice makes each leg a different length.',
      5, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(1, 1), (2, 1), (3, 1), (1, 2), (2, 2), (3, 2),
             (1, 3), (2, 3), (3, 3), (0, 2)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 1), (4, 2), (4, 3), (3, 4), (2, 4), (1, 4)],
      limit=5, proc=2, par=7)

# 022 — a field entered from the side that pays, with a wall to prove it.
level(22, 'Wrong lane',
      'One of these fields sets you down where you want to be. The other does not.',
      6, 5, (0, 0), 'east', (0, 0), (5, 4),
      walls=[(5, 0), (5, 1), (0, 3)],
      ice=[(1, 0), (2, 0), (3, 0), (1, 4), (2, 4), (3, 4)],
      limit=10, par=10)

# 023 — a slide that has to be stopped in the right place.
level(23, 'Braking distance',
      'The wall is where the slide ends. Choose which wall.',
      6, 5, (0, 2), 'east', (0, 2), (3, 0),
      walls=[(5, 2), (3, 1)],
      ice=[(1, 2), (2, 2), (3, 2), (4, 2)],
      limit=8, par=8)

# 024 — the last of the ice, and the procedure carries the slide.
level(24, 'Rink and repeat',
      'One step that crosses a field and lines up for the next.',
      7, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(x, y) for x in range(1, 6) for y in range(1, 4)] + [(0, 1)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 0), (5, 0),
           (6, 1), (6, 2), (6, 3),
           (5, 4), (4, 4), (3, 4), (2, 4), (1, 4)],
      limit=5, proc=2, par=7)

# 015 — a zigzag corridor whose every tread is a slide.
_path = {(0, 0), (1, 0), (2, 0), (2, 1), (2, 2), (3, 2), (4, 2), (4, 3), (4, 4)}
level(20, 'Zigzag ice',
      'Find the step that crosses one patch and lines up for the next, then reuse it.',
      5, 5, (0, 0), 'east', (0, 0), (4, 4),
      walls=[(x, y) for y in range(5) for x in range(5) if (x, y) not in _path],
      ice=[(1, 0), (2, 1), (3, 2), (4, 3)],
      limit=5, proc=3, par=8)

# 016 — the same lap on a bigger yard, and one command to finish.
level(21, 'The long rink',
      'Three laps get you round the yard. Getting home from there is one command more.',
      7, 5, (0, 0), 'east', (0, 0), (0, 2),
      walls=[(x, y) for x in range(1, 6) for y in range(1, 4)] + [(0, 1)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 0), (5, 0),
           (6, 1), (6, 2), (6, 3),
           (5, 4), (4, 4), (3, 4), (2, 4), (1, 4),
           (0, 3)],
      limit=6, proc=2, par=8)

# 017 — conveyor, first contact: the belt decides the direction, not the robot.
level(25, 'Belt drive',
      'A conveyor carries the robot its own way, whichever way the robot arrived.',
      5, 5, (0, 1), 'east', (0, 1), (2, 4),
      conveyors=[(2, 1, 'south'), (2, 2, 'south'), (2, 3, 'south')],
      limit=4, par=4)

# 018 — the belt turns a corner, and sets the robot down short of the dock.
level(26, 'Corner belt',
      'Belts can turn. The robot leaves one facing the way the belt was going, and walks the rest.',
      6, 5, (0, 0), 'east', (0, 0), (5, 4),
      walls=[(1, 1), (2, 1), (4, 0), (4, 3), (0, 2), (1, 2)],
      conveyors=[(2, 0, 'east'), (3, 0, 'south'), (3, 1, 'south'),
                 (3, 2, 'east'), (4, 2, 'east')],
      limit=7, par=7)

# 019 — the whole yard: ice on two sides, a belt down the third, one step for all of them.
level(27, 'The depot',
      'Ice on two sides, a belt down the third, and one step that fits all three.',
      6, 6, (0, 0), 'east', (0, 0), (0, 5),
      walls=[(x, y) for x in range(1, 5) for y in range(1, 5)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 0), (4, 5), (3, 5), (2, 5), (1, 5)],
      conveyors=[(5, 1, 'south'), (5, 2, 'south'), (5, 3, 'south'), (5, 4, 'south')],
      limit=5, proc=2, par=7)
print('written')

# 028 — the belt is a whole side of the yard, and walking it does not fit.
level(28, 'The long side',
      'The belt runs one side of the yard. Walking that side costs more than you have.',
      6, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(1, 1), (2, 1), (3, 1), (4, 1),
             (1, 2), (2, 2), (3, 2), (4, 2),
             (1, 3), (2, 3), (3, 3), (4, 3), (0, 2)],
      conveyors=[(5, 1, 'south'), (5, 2, 'south'), (5, 3, 'south')],
      limit=15, par=15)

# 029 — two belts, and which one you take first decides the rest.
level(29, 'Junction',
      'Two belts leave from here. Only one of them leaves you facing anywhere useful.',
      6, 6, (0, 0), 'east', (0, 0), (5, 5),
      walls=[(1, 2), (2, 2), (3, 2), (0, 4), (1, 4)],
      conveyors=[(2, 0, 'east'), (3, 0, 'south'), (4, 0, 'south'),
                 (2, 5, 'east'), (3, 5, 'east')],
      limit=12, par=12)

# 030 — the belt does one leg of the lap for nothing.
level(30, 'Free ride',
      'One side of the yard is a belt. The step you repeat only has to cover the others.',
      5, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(1, 1), (2, 1), (3, 1), (1, 2), (2, 2), (3, 2),
             (1, 3), (2, 3), (3, 3), (0, 2)],
      conveyors=[(4, 1, 'south'), (4, 2, 'south'), (4, 3, 'south')],
      limit=9, proc=2, par=11)

# 031 — the belt hands the robot to a second belt going the other way.
level(31, 'Two stages',
      'One belt feeds the next. Step on at the right place and both work for you.',
      7, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(1, 1), (2, 1), (3, 1), (4, 1), (5, 1),
             (1, 2), (2, 2), (3, 2), (4, 2), (5, 2),
             (1, 3), (2, 3), (3, 3), (4, 3), (5, 3), (0, 2)],
      conveyors=[(6, 1, 'south'), (6, 2, 'south'), (6, 3, 'south'),
                 (5, 4, 'west'), (4, 4, 'west'), (3, 4, 'west')],
      limit=14, par=14)

# 032 — ice into a belt, and the belt overrules the slide.
level(32, 'Handover',
      'The slide ends on the belt, and the belt has its own ideas.',
      7, 6, (0, 0), 'east', (0, 0), (0, 5),
      walls=[(x, 1) for x in range(0, 4)] + [(5, 3), (6, 3), (2, 5), (3, 5)],
      ice=[(1, 0), (2, 0), (3, 0)],
      conveyors=[(4, 0, 'south'), (4, 1, 'south'), (4, 2, 'south')],
      limit=11, par=11)

# 033 — the belt is the only way back across the yard.
level(33, 'The crossing',
      'The wall runs the width of the yard. The belt is the only way over.',
      7, 5, (0, 0), 'east', (0, 0), (0, 4),
      walls=[(x, 2) for x in range(0, 6)] + [(2, 1), (3, 1)],
      conveyors=[(6, 1, 'south'), (6, 2, 'south'), (6, 3, 'south')],
      limit=17, par=17)

# 034 — the whole block: a belt, a rink, and one reusable step.
level(34, 'Yard shift',
      'A belt down one side, a rink along another, and one step that fits both.',
      7, 6, (0, 0), 'east', (0, 0), (0, 5),
      walls=[(x, y) for x in range(1, 6) for y in range(1, 5)] + [(0, 2)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 0), (5, 5), (4, 5), (3, 5), (2, 5), (1, 5)],
      conveyors=[(6, 1, 'south'), (6, 2, 'south'), (6, 3, 'south'), (6, 4, 'south')],
      limit=6, proc=2, par=8)

# --- Pack 3: balloons (20-27) ----------------------------------------------

# 020 — first contact: bump it, it bursts, the way is open.
level(35, 'Pop',
      'The balloon is not a wall. Bump into it and it bursts; the next step goes through.',
      5, 3, (0, 1), 'east', (0, 1), (4, 1),
      balloons=[(2, 1)],
      walls=[(2, 0), (2, 2)],
      commands=['forward', 'action'], limit=7, par=7)

# 021 — the same balloon, and the dock is not straight through it.
level(36, 'Round the back',
      'Bursting it is only half of it. The dock is off the corridor.',
      7, 3, (0, 1), 'east', (0, 1), (6, 0),
      balloons=[(3, 1)],
      walls=[(3, 0), (3, 2), (5, 2)],
      limit=11, par=11)

# 022 — two balloons, and the cost adds up.
level(37, 'Two balloons',
      'Each one costs a command before it costs any distance.',
      7, 3, (0, 1), 'east', (0, 1), (6, 1),
      balloons=[(2, 1), (4, 1)],
      walls=[(2, 0), (2, 2), (4, 0), (4, 2)],
      commands=['forward', 'action'], limit=10, par=10)

# 023 — the slide stops at the balloon, and goes further once it is gone.
level(38, 'Burst the ice',
      'Ice carries the robot to the balloon and no further. Change that.',
      7, 3, (0, 1), 'east', (0, 1), (6, 1),
      balloons=[(3, 1)],
      walls=[(3, 0), (3, 2)],
      ice=[(1, 1), (2, 1), (4, 1), (5, 1)],
      commands=['forward', 'action'], limit=6, par=6)

# 024 — behind the balloon, the belt takes over.
level(39, 'Loading bay',
      'There is a belt on the other side. It is going your way.',
      6, 5, (0, 2), 'east', (0, 2), (5, 4),
      balloons=[(2, 2)],
      walls=[(2, 0), (2, 1), (2, 3), (2, 4)],
      conveyors=[(3, 2, 'south'), (3, 3, 'south')],
      limit=9, par=9)

# 025 — two commands open a balloon, and there are two balloons.
level(40, 'Pop, pop',
      'Bump, through. The same two commands open either balloon.',
      7, 3, (0, 1), 'east', (0, 1), (6, 1),
      balloons=[(2, 1), (4, 1)],
      walls=[(2, 0), (2, 2), (4, 0), (4, 2)],
      commands=['forward', 'action', 'procedure1'], limit=6, proc=2, par=8)

# 026 — the balloons are not evenly spaced, so the neat repeat does not fit.
level(41, 'Around and through',
      'Two balloons, a corner between them, and a step that only covers part of the way.',
      7, 3, (0, 1), 'east', (0, 1), (6, 0),
      balloons=[(3, 1), (5, 0)],
      walls=[(3, 0), (3, 2), (5, 1), (5, 2)],
      commands=['forward', 'left', 'right', 'action', 'procedure1'],
      limit=10, proc=2, par=12)

# 027 — the whole yard, with a balloon across the last leg.
level(42, 'Through the yard',
      'Ice, a belt and a balloon between the robot and the dock.',
      6, 6, (0, 0), 'east', (0, 0), (0, 5),
      balloons=[(2, 5)],
      walls=[(x, y) for x in range(1, 5) for y in range(1, 5)] + [(0, 1)],
      ice=[(1, 0), (2, 0), (3, 0), (4, 0), (4, 5), (3, 5), (1, 5)],
      conveyors=[(5, 1, 'south'), (5, 2, 'south'), (5, 3, 'south'), (5, 4, 'south')],
      limit=8, proc=2, par=10)
print('pack 3 written')
