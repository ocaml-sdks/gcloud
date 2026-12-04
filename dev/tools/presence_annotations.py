"""The "presence" section of gen/annotations/<api>.<version>.json: for each
member of a Discovery schema matched to a field of a hand-written proto, its
proto3 presence (PLAN 6.6, dev/notes/presence.md, presence-impl.md).

Usage:
  python3 -I dev/tools/presence_annotations.py [--accept all|SCHEMA.MEMBER,...]
      PYLIB GOOGLEAPIS SPEC_DIR LIST OUT_DIR

PYLIB: a directory holding grpcio-tools (protoc and protobuf), made with
`pip install --target PYLIB grpcio-tools`. GOOGLEAPIS: a checkout of
googleapis/googleapis (its commit is recorded). SPEC_DIR: Discovery
documents (*.json, any file names). LIST: the API versions to annotate, one
"name version" per line (gen/apis), or "-" for every document of SPEC_DIR.
OUT_DIR: where the annotation files are read and written (the other
sections of an existing file are kept).

Per API version:
- Protos: the packages of the API's version having a service whose
  google.api.default_host is the document's host, with their
  subpackages; plus the mixins (google.iam.v1, google.cloud.location,
  google.longrunning), the packages Discovery's schema prefixes name
  (GoogleDevtoolsCloudbuildV1...), and EXTRA. Compiled with protoc
  (--include_imports). Skipped: the REST-first APIs (REST_FIRST, PLAN 6.6)
  and protos derived from Discovery (Compute's disco-to-proto3-converter).
- Schema to message, by name: the flattened local name, prefixed with the
  camel-cased package, or the innermost nested name; the API's packages
  first, then imports; same-rank ties are left unmatched.
- Member to field, by json_name; kept only if the member's JSON shape is
  what the field predicts (array/repeated, object with additionalProperties/
  map, enum/enum, $ref/message, scalar types, wrappers as their scalar,
  Timestamp/Duration/FieldMask as strings).
- Classes, in this order: map, repeated, optional (proto3 optional),
  oneof (a real oneof; its name in "oneof"), message, enum, scalar. A
  message-typed field also says "wkt" (Timestamp, Duration, FieldMask,
  Struct, Value, ListValue, Any, Empty) or "wrapper" (BoolValue...); an
  enum its value 0 ("zero").
- A schema's "oneofs": for each real oneof of its message with a member
  annotated "oneof", the JSON names of all its alternatives (whether the
  document has them or not): a group is a union in the generated code
  only if all are annotated members (dev/notes/oneof.md).

Stability guard: when OUT_DIR already has a presence section, a member
whose class changes between plain (scalar, enum, repeated, map) and option
(the others, or no longer matched) changes the generated OCaml type: it is
reported and its old entry kept, unless accepted with --accept (all, or
SCHEMA.MEMBER names, comma-separated). The members not matched are listed
too ("unmatched"), so that one matched later as plain is such a change.
Then oneof_guard.py: a union formed or dissolved, or an alternative
removed from one or moved, changes the record's fields: kept back (the old
entries of the group's members and its old "oneofs" list), unless
accepted (--accept all, or SCHEMA.GROUP); an alternative added to a union
is written and reported. Other changes (new members, one option class for
another, oneof names outside unions, enum zeros) are written and reported.
Exit status 3 if a change was kept back; 4 if a document of LIST is
missing or protoc fails (the other versions are written).

Presence: proto3's (optional fields), proto2's (every singular field) and
editions' (the field_presence feature, EXPLICIT by default)."""
import collections
import glob
import json
import os
import re
import subprocess
import sys
import tempfile

sys.dont_write_bytecode = True
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import annotations_file  # noqa: E402
import oneof_guard  # noqa: E402

args = sys.argv[1:]
accept = set()
if args and args[0] == '--accept':
    accept = set(args[1].split(','))
    args = args[2:]
if len(args) != 5:
    sys.exit(__doc__)
pylib, root, spec_dir, list_file, out_dir = [a if a == '-' else os.path.abspath(a) for a in args]
sys.path.insert(0, pylib)
from grpc_tools import protoc  # noqa: E402
from google.protobuf import descriptor_pb2  # noqa: E402

WKP = os.path.join(pylib, 'grpc_tools', '_proto')

# Proto-backed, but REST-first: no evidence that their REST servers follow
# proto3's presence (dev/notes/presence.md section 5).
REST_FIRST = {'storage', 'compute', 'bigquery', 'sqladmin', 'container'}
MIXINS = ['google/iam/v1', 'google/cloud/location', 'google/longrunning']
# Packages a document embeds without prefix or import (Logging's
# RequestLog), and packages ranked as the API's own.
EXTRA = {'logging:v2': ['google/appengine/logging/v1']}
EXTRA_OWN = {'logging:v2': ['google.logging.type']}

WRAPPERS = {'DoubleValue', 'FloatValue', 'Int64Value', 'UInt64Value', 'Int32Value', 'UInt32Value',
            'BoolValue', 'StringValue', 'BytesValue'}
WKT = {'Timestamp', 'Duration', 'FieldMask', 'Struct', 'Value', 'ListValue', 'Any', 'Empty'}
SCALAR_JSON = {'double': 'number', 'float': 'number', 'int32': 'integer', 'uint32': 'integer',
               'sint32': 'integer', 'fixed32': 'integer', 'sfixed32': 'integer',
               'int64': 'string', 'uint64': 'string', 'sint64': 'string', 'fixed64': 'string',
               'sfixed64': 'string', 'bool': 'boolean', 'string': 'string', 'bytes': 'string'}
PLAIN = {'scalar', 'enum', 'repeated', 'map'}
TYPES = {v: k[5:].lower() for k, v in descriptor_pb2.FieldDescriptorProto.Type.items()}
VER = re.compile(r'^v\d+(p\d+)?((alpha|beta)\d*)?$')


def camel(pkg):
    return ''.join(s[:1].upper() + s[1:] for s in pkg.split('.'))


def pkg_version(pkg):
    for part in reversed(pkg.split('.')):
        if VER.match(part):
            return part
    return None


def commit():
    try:
        return subprocess.run(['git', '-C', root, 'rev-parse', 'HEAD'], capture_output=True,
                              text=True, check=True).stdout.strip()
    except (OSError, subprocess.CalledProcessError):
        return None


# ---------------------------------------------------------------------------
# googleapis: package and default hosts of each file, by a scan.

PKG_RE = re.compile(r'^\s*package\s+([\w.]+)\s*;', re.M)
HOST_RE = re.compile(r'option\s*\(\s*google\.api\.default_host\s*\)\s*=\s*"([^"]+)"')


def scan():
    files = {}
    for p in glob.glob(os.path.join(root, 'google', '**', '*.proto'), recursive=True):
        rel = os.path.relpath(p, root)
        with open(p, encoding='utf-8', errors='replace') as f:
            text = f.read()
        m = PKG_RE.search(text)
        files[rel] = {'package': m.group(1) if m else '', 'hosts': set(HOST_RE.findall(text)),
                      'derived': 'disco-to-proto3-converter' in text}
    return files


FILES = scan()
BY_PKG = collections.defaultdict(list)
for rel, F in FILES.items():
    BY_PKG[F['package']].append(rel)
CAMEL_PKGS = sorted(((camel(p), p) for p in BY_PKG if p), key=lambda x: -len(x[0]))


def compile_files(files):
    with tempfile.TemporaryDirectory() as td:
        pb = os.path.join(td, 'set.pb')
        rc = protoc.main(['protoc', '-I' + root, '-I' + WKP, '--include_imports',
                          '--descriptor_set_out=' + pb] + sorted(files))
        if rc != 0:
            return None
        fds = descriptor_pb2.FileDescriptorSet()
        with open(pb, 'rb') as f:
            fds.ParseFromString(f.read())
    return fds


def messages(fds):
    msgs, enums, pkg_of = {}, {}, {}
    F = descriptor_pb2.FeatureSet
    for fd in fds.file:
        syntax = fd.syntax or 'proto2'

        # Whether a singular field has presence: proto3, if optional;
        # proto2, always; editions, unless its field_presence is IMPLICIT.
        def explicit(f, m_features):
            if syntax == 'proto3':
                return f.proto3_optional
            if syntax == 'proto2':
                return True
            for feats in (f.options.features, m_features, fd.options.features):
                if feats.HasField('field_presence'):
                    return feats.field_presence != F.IMPLICIT
            return True

        def enum(prefix, e):
            enums[prefix + '.' + e.name] = [(v.name, v.number) for v in e.value]

        def msg(prefix, m):
            full = prefix + '.' + m.name
            fields = []
            for f in m.field:
                fields.append({
                    'name': f.name, 'json': f.json_name,
                    'repeated': f.label == descriptor_pb2.FieldDescriptorProto.LABEL_REPEATED,
                    'type': TYPES[f.type], 'type_name': f.type_name.lstrip('.'),
                    'optional': (f.proto3_optional if syntax == 'proto3' else
                                 (f.label != descriptor_pb2.FieldDescriptorProto.LABEL_REPEATED
                                  and f.type != descriptor_pb2.FieldDescriptorProto.TYPE_MESSAGE
                                  and not f.HasField('oneof_index')
                                  and explicit(f, m.options.features))),
                    'oneof': (m.oneof_decl[f.oneof_index].name
                              if f.HasField('oneof_index') and not f.proto3_optional else None),
                })
            # The real oneofs (not proto3 optional's synthetic ones): their
            # alternatives' JSON names.
            oneofs = {}
            for f in m.field:
                if f.HasField('oneof_index') and not f.proto3_optional:
                    oneofs.setdefault(m.oneof_decl[f.oneof_index].name, []).append(f.json_name)
            msgs[full] = {'map_entry': m.options.map_entry, 'fields': fields, 'oneofs': oneofs}
            pkg_of[full] = fd.package
            for e in m.enum_type:
                enum(full, e)
            for n in m.nested_type:
                msg(full, n)
        for e in fd.enum_type:
            enum(fd.package, e)
        for m in fd.message_type:
            msg(fd.package, m)
    return msgs, enums, pkg_of


def classify(f, msgs):
    """The presence class of a field, and its details."""
    tn = f['type_name']
    short = tn[len('google.protobuf.'):] if tn.startswith('google.protobuf.') else None
    detail = {}
    if f['type'] == 'message' and short in WRAPPERS:
        detail['wrapper'] = short
    elif f['type'] == 'message' and short in WKT:
        detail['wkt'] = short
    if f['repeated']:
        m = msgs.get(tn)
        if f['type'] == 'message' and m and m['map_entry']:
            return 'map', {}
        return 'repeated', {}
    if f['optional']:
        return 'optional', detail
    if f['oneof'] is not None:
        return 'oneof', dict(detail, oneof=f['oneof'])
    if f['type'] in ('message', 'group'):
        return 'message', detail
    if f['type'] == 'enum':
        return 'enum', {}
    return 'scalar', {}


def shape_ok(f, cls, p):
    """Does the Discovery member have the JSON shape the field predicts?"""
    t = p.get('type')
    if cls == 'map':
        return t == 'object' and 'additionalProperties' in p
    if cls == 'repeated':
        return t == 'array'
    ft, tn = f['type'], f['type_name']
    if ft in ('message', 'group'):
        short = tn[len('google.protobuf.'):] if tn.startswith('google.protobuf.') else None
        if short in WRAPPERS:
            return t in ('string', 'integer', 'number', 'boolean')
        if short in ('Timestamp', 'Duration', 'FieldMask'):
            return t == 'string'
        if short in ('Struct', 'Any'):
            return t == 'object' or '$ref' in p
        if short in ('Value', 'ListValue'):
            return t in ('any', 'array') or '$ref' in p
        return '$ref' in p or t == 'object'
    if ft == 'enum':
        return t == 'string'
    return t == SCALAR_JSON[ft] or (ft in ('int64', 'uint64') and t == 'integer')


def annotate(doc):
    """The presence section of a document, or (None, why)."""
    api = doc['name'] + ':' + doc['version']
    if doc['name'] in REST_FIRST:
        return None, 'REST-first (PLAN 6.6)'
    host = doc.get('rootUrl', '').split('//')[-1].strip('/')
    own = sorted({F['package'] for F in FILES.values()
                  if host in F['hosts'] and pkg_version(F['package']) == doc['version']})
    if not own:
        return None, 'no proto service for %s at %s' % (host, doc['version'])
    own_files = [r for r, F in FILES.items() if any(F['package'] == p or F['package'].startswith(p + '.')
                                                    for p in own)]
    if any(FILES[r]['derived'] for r in own_files):
        return None, 'protos derived from Discovery'
    own_pkgs = sorted({FILES[r]['package'] for r in own_files} | set(EXTRA_OWN.get(api, [])))
    sc = doc.get('schemas', {})
    files = set(own_files)
    for d in MIXINS + EXTRA.get(api, []):
        files |= {r for r in glob.glob(os.path.join(d, '*.proto'), root_dir=root)}
    for s in sc:
        for c, p in CAMEL_PKGS:
            if s.startswith(c) and len(s) > len(c):
                files |= set(BY_PKG[p])
                break
    fds = compile_files(files)
    if fds is None:
        return None, 'protoc failed'
    msgs, enums, pkg_of = messages(fds)
    cand = collections.defaultdict(list)
    for full, M in msgs.items():
        if M['map_entry']:
            continue
        pkg = pkg_of[full]
        local = full[len(pkg) + 1:] if pkg else full
        flat = local.replace('.', '')
        last = local.split('.')[-1]
        r = 0 if pkg in own_pkgs else 2
        for rank, n in ((r, flat), (r + 1, camel(pkg) + flat), (r + 1, local.replace('.', '_')),
                        (r + 1.5, last), (r + 1.5, camel(pkg) + last)):
            if n in sc:
                cand[n].append((rank, full))
    schemas = {}
    stats = collections.Counter()
    for sname, s in sorted(sc.items()):
        props = s.get('properties') or {}
        if not props:
            continue
        stats['schemas'] += 1
        stats['members'] += len(props)
        cs = sorted(set(cand.get(sname, [])))
        full = None if not cs or (len(cs) > 1 and cs[0][0] == cs[1][0]) else cs[0][1]
        byjson = {f['json']: f for f in msgs[full]['fields']} if full else {}
        members, unmatched = {}, []
        for mname, p in props.items():
            f = byjson.get(mname)
            if f is None:
                unmatched.append(mname)
                continue
            cls, detail = classify(f, msgs)
            if not shape_ok(f, cls, p):
                stats['shape mismatches'] += 1
                unmatched.append(mname)
                continue
            e = {'class': cls}
            e.update(detail)
            if f['type'] == 'enum' and not f['repeated']:
                zero = [n for n, v in enums.get(f['type_name'], []) if v == 0]
                if zero:
                    e['zero'] = zero[0]
            members[mname] = e
        entry = {'message': full if members else None}
        if members:
            stats['schemas matched'] += 1
            stats['members matched'] += len(members)
            stats['plain'] += sum(1 for e in members.values() if e['class'] in PLAIN)
            entry['members'] = members
            groups = {e['oneof'] for e in members.values() if e['class'] == 'oneof'}
        if unmatched:
            entry['unmatched'] = sorted(unmatched)
        if members:
            # After members and unmatched, as oneof_lists.py wrote them.
            oneofs = {g: alts for g, alts in msgs[full]['oneofs'].items() if g in groups}
            if oneofs:
                entry['oneofs'] = oneofs
        schemas[sname] = entry
    if not stats['members matched']:
        return None, 'no schema matched'
    return {'packages': own, 'schemas': schemas}, stats


def plain(e):
    return e is not None and e['class'] in PLAIN


def lookup(schemas, sname, m):
    """A member's entry; {'class': 'unmatched'} if listed as unmatched, None
    if not in the document then."""
    s = schemas.get(sname, {})
    if m in s.get('members', {}):
        return s['members'][m]
    if m in s.get('unmatched', []):
        return {'class': 'unmatched'}
    return None


def guard(old, new, api):
    """Keep old entries whose plainness changed, unless accepted. Returns
    the kept-back changes and the other changes (as text)."""
    kept, other = [], []
    old_s, new_s = old.get('schemas', {}), new['schemas']
    for sname in sorted(set(old_s) | set(new_s)):
        names = set()
        for d in (old_s.get(sname, {}), new_s.get(sname, {})):
            names |= set(d.get('members', {})) | set(d.get('unmatched', []))
        for m in sorted(names):
            o, n = lookup(old_s, sname, m), lookup(new_s, sname, m)
            if o == n or n is None:
                continue
            key = sname + '.' + m
            what = '%s %s: %s -> %s' % (api, key, json.dumps(o), json.dumps(n))
            if o is not None and plain(o) != plain(n) and not ({'all', key} & accept):
                kept.append(what)
                s = new_s[sname]
                s.setdefault('members', {}).pop(m, None)
                if m in s.get('unmatched', []):
                    s['unmatched'].remove(m)
                if o['class'] == 'unmatched':
                    s['unmatched'] = sorted(s.get('unmatched', []) + [m])
                else:
                    s['members'][m] = o
                    s['members'] = dict(sorted(s['members'].items()))
                    if s.get('message') is None:
                        s['message'] = old_s[sname].get('message')
                for k in ('members', 'unmatched'):
                    if k in s and not s[k]:
                        del s[k]
            else:
                other.append(what)
    return kept, other


def main():
    docs = {}
    for p in sorted(glob.glob(os.path.join(spec_dir, '*.json'))):
        try:
            with open(p) as f:
                d = json.load(f)
        except ValueError:
            print('%s: not JSON, ignored' % p)
            continue
        if isinstance(d, dict) and 'name' in d and 'version' in d:
            docs[(d['name'], d['version'])] = d
    if list_file == '-':
        wanted = sorted(docs)
    else:
        wanted = []
        with open(list_file) as f:
            for line in f:
                line = line.strip()
                if line and not line.startswith('#'):
                    wanted.append(tuple(line.split()[:2]))
    sha = commit()
    total = collections.Counter()
    kept_all, failed = [], []
    for name, version in wanted:
        api = name + ':' + version
        doc = docs.get((name, version))
        if doc is None:
            print('%s: FAILED: no document' % api)
            failed.append(api)
            continue
        section, stats = annotate(doc)
        path = os.path.join(out_dir, name + '.' + version + '.json')
        if section is None and stats == 'protoc failed':
            print('%s: FAILED: protoc failed' % api)
            failed.append(api)
            continue
        if section is None:
            print('%s: not annotated (%s)' % (api, stats))
            total['not annotated'] += 1
            continue
        data = annotations_file.load(path)
        if 'presence' in data:
            kept, other = guard(data['presence'], section, api)
            for k in kept:
                print('  KEPT (presence changed; --accept to apply) ' + k)
            for k in other:
                print('  changed ' + k)
            kept_all += kept
            kept, other = oneof_guard.guard(data['presence'], section, doc.get('schemas', {}), accept, api)
            for k in kept:
                print('  KEPT (union changed; --accept SCHEMA.GROUP to apply) ' + k)
            for k in other:
                print('  changed ' + k)
            kept_all += kept
        stats = {k: stats[k] for k in ('schemas', 'schemas matched', 'members', 'members matched',
                                      'plain', 'shape mismatches')}
        print('%s: %s' % (api, ', '.join('%s %d' % kv for kv in stats.items())))
        total.update(stats)
        total['annotated'] += 1
        data['presence'] = {
            '_comment': 'gen/annotations: proto3 presence of the members of %s matched to fields of googleapis, by dev/tools/presence_annotations.py (PLAN 6.6). class: scalar, enum, repeated, map (plain members: absent is the zero value), optional, message, oneof (option). oneof: its group; wkt, wrapper: well-known and wrapper message types; zero: an enum\'s value 0. Members not listed stay option. oneofs: the JSON names of all the alternatives of a group (a union if all are members of the group).' % api,
            'googleapis': sha,
            'packages': section['packages'],
            'schemas': section['schemas'],
        }
        annotations_file.save(path, data)
    print('total: %s' % dict(total))
    if failed:
        print('FAILED: %s' % ' '.join(failed))
        sys.exit(4)
    if kept_all:
        sys.exit(3)


main()
