// test/data/http/contract_schema.dart
//
// Checks golden JSON against the contract snapshot
// (test/data/contracts/openapi.yaml), so a golden cannot drift from the
// contract; shared by the delivery cluster's wire tests (be#55).
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:yaml/yaml.dart';

final contractWorld =
    jsonDecode(File('test/data/contracts/contract-world.json').readAsStringSync())
        as Map<String, dynamic>;
final _doc =
    loadYaml(File('test/data/contracts/openapi.yaml').readAsStringSync())
        as YamlMap;
final _schemas = (_doc['components'] as YamlMap)['schemas'] as YamlMap;

/// Checks [value] against schema [node]: unknown properties, missing required
/// ones, JSON types and enum codes.
void _conforms(Object? value, Object? node, String at) {
  var n = node! as Map;
  if (n.containsKey(r'$ref')) {
    return _conforms(value, _schemas[(n[r'$ref'] as String).split('/').last], at);
  }
  if (n['allOf'] case final List all) {
    if (value == null) {
      expect(n['nullable'], isTrue, reason: '$at is null but not nullable');
      return;
    }
    return _conforms(value, all.single, at);
  }
  if (value == null) {
    expect(n['nullable'], isTrue, reason: '$at is null but not nullable');
    return;
  }
  final enums = n['enum'] as YamlList?;
  if (enums != null) expect(enums, contains(value), reason: at);
  switch (n['type']) {
    case 'object':
      final m = value as Map;
      final props = (n['properties'] as Map?) ?? const {};
      for (final r in (n['required'] as YamlList?) ?? const []) {
        expect(m.containsKey(r), isTrue, reason: '$at.$r is required');
      }
      for (final MapEntry(:key, :value) in m.entries) {
        expect(props.containsKey(key), isTrue,
            reason: '$at.$key is not in the schema');
        _conforms(value, props[key], '$at.$key');
      }
    case 'array':
      for (final (i, v) in (value as List).indexed) {
        _conforms(v, n['items'], '$at[$i]');
      }
    case 'string':
      expect(value, isA<String>(), reason: at);
      if (n['format'] == 'date-time') {
        expect(value as String, matches(r'^\d{4}-\d\d-\d\dT.*Z$'), reason: at);
      }
    case 'integer':
      expect(value, isA<int>(), reason: at);
    case 'number':
      expect(value, isA<num>(), reason: at);
    case 'boolean':
      expect(value, isA<bool>(), reason: at);
  }
}

/// [json] must conform to the contract schema named [schema].
void golden(Object? json, String schema) =>
    _conforms(json, {r'$ref': '#/components/schemas/$schema'}, schema);
