"""Offline checks for the 1.5.0 Android handoff. Run with Python 3, assertions enabled."""
import hashlib
import json
from datetime import date, timedelta
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def read(name):
    return json.loads((ROOT / 'docs' / name).read_text(encoding='utf-8'))


data = read('android-parity-1.5.0.json')
chain = data['chain']
assert chain['levels'] == read('android-puzzles-1.5.0.json')
assert len(chain['levels']) == 60
assert [n for n, level in enumerate(chain['levels'], 1) if level['hard']] == chain['hardDisplayNumbers']
for asset in data['assets']:
    raw = (ROOT / asset['path']).read_bytes()
    assert len(raw) == asset['bytes'] and hashlib.sha256(raw).hexdigest() == asset['sha256'], asset['path']
for kind, entries in read('gamecenter-1.5.json').items():
    if kind not in ('leaderboards', 'achievements'):
        continue
    exported = {e['id']: e for e in data['gameCenterDelta'][kind]}
    assert len(exported) == len(entries)
    for entry in entries:
        item = exported[entry['id']]
        assert all(item[k] == v for k, v in entry.items()) and len(entry['localizations']) == 7
        if kind == 'achievements':
            assert any(Path(a['path']).stem == item['gameIcon'] for a in data['assets'])


def draw(seed, n):
    rng = data['rng']
    seed = (seed * int(rng['multiplier']) + int(rng['increment'])) % (1 << rng['bits'])
    return seed, (seed >> rng['unsignedShift']) % n


beat = data['beat']
shapes = beat['shapeOffsets']
assert len(shapes) == 18
lines = [set(range(i * 8, i * 8 + 8)) for i in range(8)] + [set(range(i, 64, 8)) for i in range(8)]


def legal(board, shape):
    return [p for p in range(64) if all(p + d < 64 and p % 8 + d % 8 < 8
                                        and p + d not in board for d in shapes[shape])]


def play(board, shape, origin):
    assert origin in legal(board, shape)
    placed = board | {origin + d for d in shapes[shape]}
    full = [line for line in lines if line <= placed]
    return placed.difference(*full), len(full)


cross = beat['cross']
end, count = play(set(cross['occupied']), cross['shapeId'], cross['origin'])
assert not end and count == cross['lines'] and 3 + 10 * count**2 == cross['gain']
old = beat['legacyTray']
board = {i for i, ch in enumerate(''.join(old['rows'])) if ch == '#'}
first, second, last = old['shapeIds']
assert not legal(board, first) and not legal(board, second)
assert legal(board, last) == old['validLastOrigins']
for pos in old['validLastOrigins']:
    after, _ = play(board, last, pos)
    assert not legal(after, first) and not legal(after, second)

# Reconstruct the witness without the Swift 64-bit masks.
seed = int(old['seed'])
picks, colors, positions = [], [], []
for _ in range(3):
    dense = len(board) >= 34
    options = [i for i in range(len(shapes)) if legal(board, i)]
    options = [i for i in options if i not in picks and (not dense or len(shapes[i]) <= 5)
               and (old['score'] >= 200 or len(shapes[i]) <= 6)] or options
    if not dense and len(options) > 3:
        options = [i for i in options if i != 0]
    seed, index = draw(seed, len(options))
    shape = options[index]
    moves = legal(board, shape)
    seed, index = draw(seed, len(moves))
    board, _ = play(board, shape, moves[index])
    seed, color = draw(seed, len(beat['palette']))
    picks.append(shape)
    colors.append(color)
    positions.append(moves[index])
order = [0, 1, 2]
for i in (2, 1):
    seed, j = draw(seed, i + 1)
    order[i], order[j] = order[j], order[i]
fixed = old['repaired']
assert str(seed) == fixed['seed'] and list(map(list, zip(order, positions))) == fixed['slotOriginMoves']
assert [fixed['shapeIds'][i] for i in order] == picks
assert [fixed['colorIds'][i] for i in order] == colors

left = data['merge']['left']
assert left['board'] == [2] * 4 + [0] * 12
seed, cell = draw(int(left['seed']), 14)
seed, value = draw(seed, 10)
merged = [4, 4] + [0] * 14
merged[cell + 2] = 4 if value == 0 else 2
assert left['after'] == dict(seed=str(seed), board=merged, score=left['score'] + 8)
for week in data['weekly']['examples']:
    n = week['n']
    assert week['mondayUTC'] == int((date(2026, 12, 21) + timedelta(weeks=n)).strftime('%Y%m%d'))
    assert week['eventId'] == n % 6 and week['ranked'] == (n > 0 and n % 12 not in (6, 9, 10))
    gold = week['tiers'][2]
    assert week['tiers'] == [3 * gold // 5, 4 * gold // 5, gold]
m = data['missions']['example']
assert m['targets'] == data['missions']['targetsByDayModulo3'][m['dayUTC'] % 3]
assert m['merged'] == m['masks'][0] | m['masks'][1]
assert m['balanceDC'] == max(0, m['stars'] + bin(m['merged']).count('1') - m['spent'])
print('PASS Android 1.5.0 assets, levels, localizations, 481 tray repair, cross, 2048, UTC and DC')
