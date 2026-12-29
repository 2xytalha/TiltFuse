"""Replay the Android fixtures independently of Swift's MatchFinder."""
from pathlib import Path
import json
import re

levels = json.loads(Path('docs/android-puzzles-1.5.0.json').read_text())
source = Path('TiltFuse/Core/Puzzle.swift').read_text()
rows = re.findall(r'Puzzle\((\[.*?\]), "(\d+)"\)', source)
assert len(rows) == len(levels) == 60

hard = set(json.loads(re.search(r'hardNumbers: Set<Int> = (\[.*?\])', source)[1]))
assert hard == {i for i, item in enumerate(levels,1) if item['hard']}
assert all(n+1 not in hard for n in hard)
assert len({(tuple(v['columns']),v['queue']) for v in levels}) == 60

def settle(columns):
    cells = {(x, y): c for x, col in enumerate(columns) for y, c in enumerate(col)}
    remove = set()
    while cells:
        start, color = cells.popitem()
        group = [start]
        for x, y in group:
            for other in ((x-1,y), (x+1,y), (x,y-1), (x,y+1)):
                if cells.get(other) == color:
                    group.append(other)
                    del cells[other]
        if len(group) >= 3:
            remove.update(group)
    if not remove:
        return columns
    return settle([''.join(c for y, c in enumerate(col) if (x,y) not in remove)
                   for x, col in enumerate(columns)])

for fixture, (layout, queue) in zip(levels, rows):
    board = json.loads(layout)
    assert len(board) <= 5 and max(map(len, board)) + len(queue) <= 12
    assert board == fixture['columns'] == settle(board)
    assert queue == fixture['queue'] and len(queue) == len(fixture['solution'])
    for lane, tile in zip(fixture['solution'], queue):
        assert any(board) and 0 <= lane < len(board)
        board[lane] += tile
        board = settle(board)
    assert not any(board)
print('PASS all 60 Android puzzle vectors')
