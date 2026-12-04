"""Tests of oneof_guard.py on synthetic presence sections; no protoc, no
googleapis, no files. Usage: python3 -I dev/tools/oneof_guard_test.py
(prints each case, exits 1 on a failure)."""
import copy
import os
import sys

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import oneof_guard  # noqa: E402

failures = 0


def o(g):
    return {'class': 'oneof', 'oneof': g}


def section(members, unmatched=None, oneofs=None):
    s = {'message': 'p.S', 'members': members}
    if unmatched:
        s['unmatched'] = unmatched
    if oneofs:
        s['oneofs'] = oneofs
    return {'schemas': {'S': s}}


def doc(*props):
    return {'S': {'properties': {p: {'type': 'string'} for p in props}}}


def check(name, cond):
    global failures
    print(('ok   ' if cond else 'FAIL ') + name)
    if not cond:
        failures += 1


def run(old, new, d, accept=()):
    new = copy.deepcopy(new)
    kept, other = oneof_guard.guard(old, new, d, set(accept), 'x:v1')
    return new, kept, other


# unions()
D = ['a', 'b', 'c', 'd']
check('two annotated members: a union',
      oneof_guard.unions(section({'a': o('g'), 'b': o('g')})['schemas']['S'], D) == {'g': ('a', 'b')})
check('one: none',
      oneof_guard.unions(section({'a': o('g'), 'b': {'class': 'scalar'}})['schemas']['S'], D) == {})
check('listed alternatives all there: a union',
      oneof_guard.unions(section({'a': o('g'), 'b': o('g')}, oneofs={'g': ['a', 'b']})['schemas']['S'], D)
      == {'g': ('a', 'b')})
check('a listed alternative missing: none (partial)',
      oneof_guard.unions(section({'a': o('g'), 'b': o('g')}, oneofs={'g': ['a', 'b', 'x']})['schemas']['S'], D)
      == {})
check('a member not in the document does not count',
      oneof_guard.unions(section({'a': o('g'), 'z': o('g')})['schemas']['S'], D) == {})

# guard()
same = section({'a': o('g'), 'b': o('g')})
new, kept, other = run(same, same, doc('a', 'b'))
check('unchanged: nothing reported', kept == [] and other == [] and new == same)

old = section({'a': o('g'), 'b': o('g')})
nw = section({'a': o('g'), 'b': o('g'), 'c': o('g')})
new, kept, other = run(old, nw, doc('a', 'b', 'c'))
check('an alternative added: written, reported',
      kept == [] and len(other) == 1 and 'alternatives added' in other[0] and new == nw)

old = section({'a': o('g')}, unmatched=['b'])
nw = section({'a': o('g'), 'b': o('g')})
new, kept, other = run(old, nw, doc('a', 'b'))
check('a union formed (b newly matched): kept back, b unmatched again',
      len(kept) == 1 and new == old)

old = section({'a': o('g')})
nw = section({'a': o('g'), 'b': o('g')})
new, kept, other = run(old, nw, doc('a', 'b'))
check('a union formed (b new in the document): kept back, b unmatched',
      len(kept) == 1 and new['schemas']['S']['members'] == {'a': o('g')}
      and new['schemas']['S']['unmatched'] == ['b'])

new, kept, other = run(old, nw, doc('a', 'b'), accept=['S.g'])
check('a union formed, accepted (S.g): written', kept == [] and new == nw and 'accepted' in other[0])
new, kept, other = run(old, nw, doc('a', 'b'), accept=['all'])
check('a union formed, accepted (all): written', kept == [] and new == nw)

old = section({'a': o('g'), 'b': o('g')})
nw = section({'a': o('g'), 'b': {'class': 'message'}})
new, kept, other = run(old, nw, doc('a', 'b'))
check('a union dissolved (b out of the oneof): kept back', len(kept) == 1 and new == old)

old = section({'a': o('g'), 'b': o('g'), 'c': o('g')})
nw = section({'a': o('g'), 'b': o('g'), 'c': {'class': 'scalar'}})
new, kept, other = run(old, nw, doc('a', 'b', 'c'))
check('an alternative removed (c): kept back', len(kept) == 1 and new == old)

old = section({'a': o('g'), 'b': o('g')}, oneofs={'g': ['a', 'b']})
nw = section({'a': o('g'), 'b': o('g')}, oneofs={'g': ['a', 'b', 'x']})
new, kept, other = run(old, nw, doc('a', 'b'))
check('a proto alternative Discovery lacks (partial): kept back, the old list',
      len(kept) == 1 and new == old)

old = section({'a': o('g'), 'b': o('g'), 'c': o('h'), 'd': o('h')})
nw = section({'a': o('g'), 'b': o('h'), 'c': o('h'), 'd': o('h')})
new, kept, other = run(old, nw, doc('a', 'b', 'c', 'd'))
check('a member moved between unions: both kept back', len(kept) == 2 and new == old)

old = section({'a': o('g'), 'b': o('g')}, unmatched=['c'])
nw = section({'a': o('g'), 'b': o('g'), 'c': {'class': 'scalar'}})
new, kept, other = run(old, nw, doc('a', 'b', 'c'))
check('another member matched: not a union change', kept == [] and other == [] and new == nw)

old = section({'a': o('g')})
nw = section({'a': o('g2')})
new, kept, other = run(old, nw, doc('a', 'b'))
check('a single-member group renamed: not a union change', kept == [] and new == nw)

old = section({'a': o('g'), 'b': o('g')})
nw = section({'a': o('g'), 'b': o('g')})
new, kept, other = run(old, nw, doc('a'))
check('the document lost b: no union on either side, nothing to keep', kept == [] and other == [])

print('%d failure(s)' % failures)
sys.exit(1 if failures else 0)
