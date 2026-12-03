#!/usr/bin/env python3
"""Check the bodies of the lot answer key against the schemas of docs/openapi.json (D-24).

For each case the schema is the one the spec declares for its endpoint and status. At every level
(following $ref and a single-entry allOf, arrays through items) the keys of the body must equal the
properties of the schema, and every property must be listed as required, because the API always sends
every key. A null value must be allowed by nullable and is not descended into; a value of a property
with an enum must be one of its values. Types are not checked: this is not an OpenAPI validator.

Usage:
  python3 -I scripts/check_openapi.py [--spec docs/openapi.json] [--key data/lot-expected.json]

Output: OPENAPI-KEYS-OK cases=<n> (exit 0), or one line per mismatch,
"OPENAPI-DIFF <case> <path> <expected> <actual>" (exit 1). Exit 2: a file cannot be read or the key
has no case. Stdlib only.
"""
import argparse
import json
import sys

PATHS = {"next": "/lots/next", "packable": "/baskets/{id}/packable"}


def resolve(spec, schema):
    """The object schema behind $ref and a single-entry allOf."""
    while True:
        if "$ref" in schema:
            node = spec
            for part in schema["$ref"].lstrip("#/").split("/"):
                node = node[part]
            schema = node
        elif len(schema.get("allOf", [])) == 1:
            schema = schema["allOf"][0]
        else:
            return schema


def listed(names):
    return ",".join(sorted(names)) or "-"


def walk(spec, case, schema, value, path, diffs):
    if value is None:
        if not schema.get("nullable"):
            diffs.append((case, path, "not-null", "null"))
        return
    if "enum" in schema and value not in schema["enum"]:
        diffs.append((case, path, listed(str(x) for x in schema["enum"]), json.dumps(value)))
    schema = resolve(spec, schema)
    if isinstance(value, dict):
        properties = schema.get("properties", {})
        if set(value) != set(properties):
            diffs.append((case, path, listed(properties), listed(value)))
        if set(schema.get("required", [])) != set(properties):
            diffs.append((case, path + ".required", listed(properties), listed(schema.get("required", []))))
        for name in value:
            if name in properties:
                walk(spec, case, properties[name], value[name], path + "." + name, diffs)
    elif isinstance(value, list):
        if "items" not in schema:
            diffs.append((case, path, "items", "array-without-items"))
            return
        for i, element in enumerate(value):
            walk(spec, case, schema["items"], element, "%s[%d]" % (path, i), diffs)
    elif "properties" in schema or "items" in schema:
        diffs.append((case, path, "object-or-array", json.dumps(value)))


def main(argv):
    p = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    p.add_argument("--spec", default="docs/openapi.json")
    p.add_argument("--key", default="data/lot-expected.json")
    a = p.parse_args(argv)
    try:
        with open(a.spec, encoding="utf-8") as fh:
            spec = json.load(fh)
        with open(a.key, encoding="utf-8") as fh:
            cases = json.load(fh)["cases"]
    except (OSError, ValueError, KeyError) as ex:
        print("check_openapi: %s: %s" % (type(ex).__name__, ex), file=sys.stderr)
        return 2
    if not cases:
        print("check_openapi: %s has no case" % a.key, file=sys.stderr)
        return 2
    diffs = []
    for c in cases:
        path, status = PATHS[c["endpoint"]], str(c["status"])
        try:
            response = spec["paths"][path]["get"]["responses"][status]
            schema = response["content"]["application/json"]["schema"]
            walk(spec, c["n"], schema, c["body"], "body", diffs)
        except KeyError as ex:
            diffs.append((c["n"], "%s:%s" % (path, status), "declared-schema", "missing %s" % ex))
    for d in diffs:
        print("OPENAPI-DIFF %s %s %s %s" % d)
    if diffs:
        return 1
    print("OPENAPI-KEYS-OK cases=%d" % len(cases))
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
