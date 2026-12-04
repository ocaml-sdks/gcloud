"""The unions of a presence section (gen/annotations), and the stability
guard of presence_annotations.py for them (dev/notes/oneof.md).

A schema's oneof group is a union (one field of a variant type in the
generated code) when at least two members of the Discovery schema are
annotated {"class": "oneof", "oneof": GROUP} and, if the schema's "oneofs"
lists the group's proto alternatives, all of them are: the rule of
gen/src/discovery.ml (mark_oneofs).

guard(): a new presence section that forms a union, dissolves one, or
removes or moves one of its alternatives changes the record's fields: such
a change is kept back (the old entries of the group's members, and its
old "oneofs" list, are kept) unless accepted (--accept all, or
SCHEMA.GROUP). An alternative added to a union (a constructor more) is
written and reported. Pure: tested by oneof_guard_test.py, without protoc
or googleapis."""
import json


def unions(entry, props):
    """GROUP -> tuple of its members (in the document's order), for the
    unions of a schema's presence entry; props: the member names of the
    Discovery schema, in order."""
    members = entry.get('members', {}) if entry else {}
    listed = entry.get('oneofs', {}) if entry else {}
    groups = {}
    for m in props:
        e = members.get(m)
        if e and e.get('class') == 'oneof' and e.get('oneof') is not None:
            groups.setdefault(e['oneof'], []).append(m)
    return {g: tuple(ms) for g, ms in groups.items()
            if len(ms) >= 2 and all(a in ms for a in listed.get(g, ms))}


def _restore(old_s, new_s, sname, members, group):
    """The old entries of [members] and the old list of [group], in the
    new section's schema [sname]."""
    o = old_s.get(sname, {})
    s = new_s.setdefault(sname, {})
    for m in members:
        s.setdefault('members', {}).pop(m, None)
        if m in s.get('unmatched', []):
            s['unmatched'].remove(m)
        if m in o.get('members', {}):
            s['members'][m] = o['members'][m]
        else:
            # Not annotated before (unmatched, or new in the document): an
            # option, as an unmatched member.
            s['unmatched'] = sorted(set(s.get('unmatched', [])) | {m})
    if 'members' in s:
        s['members'] = dict(sorted(s['members'].items()))
        if s.get('message') is None:
            s['message'] = o.get('message')
    if group in o.get('oneofs', {}):
        s.setdefault('oneofs', {})[group] = o['oneofs'][group]
    else:
        s.get('oneofs', {}).pop(group, None)
    for k in ('members', 'unmatched', 'oneofs'):
        if k in s and not s[k]:
            del s[k]
    # The order presence_annotations.py writes.
    for k in ('message', 'members', 'unmatched', 'oneofs'):
        if k in s:
            s[k] = s.pop(k)


def _what(api, sname, g, a, b):
    return '%s %s.%s: union %s -> %s' % (
        api, sname, g, json.dumps(list(a) if a else None), json.dumps(list(b) if b else None))


def _written(uo, g, a, b, sname, accept):
    """Is a change of union [g] (members [a] -> [b]) written? If accepted,
    or if it only adds alternatives that were in no union before."""
    if {'all', sname + '.' + g} & accept:
        return True
    if a is None or b is None or not set(a) < set(b):
        return False
    before = {m for ms in uo.values() for m in ms}
    return not (set(b) - set(a)) & before


def guard(old, new, doc_schemas, accept, api):
    """Keep back the union changes of [new] (a presence section, changed in
    place) against [old], unless accepted; doc_schemas: the Discovery
    document's schemas. Returns the kept-back changes and the other union
    changes (as text)."""
    kept, other = [], []
    old_s, new_s = old.get('schemas', {}), new['schemas']
    for sname in sorted(set(old_s) | set(new_s)):
        props = list((doc_schemas.get(sname, {}).get('properties') or {}))
        # Restoring a group can change another (a member moving between
        # two): until nothing is kept back, at most once per group. Then
        # the changes written, as they end up.
        done = set()
        while True:
            uo = unions(old_s.get(sname), props)
            un = unions(new_s.get(sname), props)
            todo = []
            for g in sorted(set(uo) | set(un)):
                a, b = uo.get(g), un.get(g)
                if a == b or g in done or _written(uo, g, a, b, sname, accept):
                    continue
                done.add(g)
                kept.append(_what(api, sname, g, a, b))
                todo.append((g, set(a or ()) | set(b or ())))
            if not todo:
                break
            for g, members in todo:
                _restore(old_s, new_s, sname, sorted(members), g)
        uo = unions(old_s.get(sname), props)
        un = unions(new_s.get(sname), props)
        for g in sorted(set(uo) | set(un)):
            a, b = uo.get(g), un.get(g)
            if a != b:
                other.append(_what(api, sname, g, a, b)
                             + (' (alternatives added)' if a and b and set(a) < set(b) else ' (accepted)'))
    return kept, other
