"""Reading and writing gen/annotations/<api>.<version>.json, whose sections
(operations: lro_annotations.py; presence: presence_annotations.py;
streaming: written by hand, the server-streaming methods) are made by
different tools: each replaces its own and keeps the others.

The presence section is written one member per line (and the names of
unmatched members on one, each group of "oneofs" on one), the rest as
json.dump(indent=2)."""
import json
import os


def load(path):
    if os.path.exists(path):
        with open(path) as f:
            return json.load(f)
    return {}


def _dump(v, indent, path):
    pad = '  ' * indent
    if isinstance(v, dict) and v:
        # Under presence.schemas.<schema>.members and .oneofs: one line per
        # member, per group.
        if path[:2] == ['presence', 'schemas'] and len(path) == 4 and path[3] in ('members', 'oneofs'):
            items = [pad + '  ' + json.dumps(k) + ': ' + json.dumps(x, separators=(', ', ': '))
                     for k, x in v.items()]
        else:
            items = [pad + '  ' + json.dumps(k) + ': ' + _dump(x, indent + 1, path + [k])
                     for k, x in v.items()]
        return '{\n' + ',\n'.join(items) + '\n' + pad + '}'
    if isinstance(v, list) and v and not (path[:2] == ['presence', 'schemas'] and len(path) == 4):
        return '[\n' + ',\n'.join(pad + '  ' + _dump(x, indent + 1, path + ['[]']) for x in v) + '\n' + pad + ']'
    return json.dumps(v)


def save(path, data):
    """Atomically: a run stopped midway leaves the old file."""
    tmp = path + '.tmp'
    with open(tmp, 'w') as f:
        f.write(_dump(data, 0, []))
        f.write('\n')
    os.replace(tmp, path)
