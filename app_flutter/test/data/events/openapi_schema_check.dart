import 'dart:io';

import 'package:yaml/yaml.dart';

/// Checks a JSON value against a schema of the contract snapshot
/// (`test/data/contracts/openapi.yaml`): required keys, no unknown key where
/// `additionalProperties: false`, types, enums and nullability. Returns the
/// problems found (empty = conforms).
class OpenApiSchemaCheck {
  OpenApiSchemaCheck()
    : _schemas =
          ((loadYaml(File('test/data/contracts/openapi.yaml').readAsStringSync())
                      as YamlMap)['components']
                  as YamlMap)['schemas']
              as YamlMap;

  final YamlMap _schemas;

  List<String> validate(String schemaName, Object? value) {
    final errors = <String>[];
    _check(_schemas[schemaName], value, schemaName, errors);
    return errors;
  }

  bool _nullable(Object? node) {
    if (node is! YamlMap) return false;
    if (node['nullable'] == true) return true;
    final ref = node[r'$ref'];
    if (ref is String) return _nullable(_schemas[ref.split('/').last]);
    final all = node['allOf'];
    return all is YamlList && all.any(_nullable);
  }

  void _check(Object? node, Object? value, String path, List<String> errors) {
    if (node is! YamlMap) {
      errors.add('$path: unknown schema');
      return;
    }
    if (value == null) {
      if (!_nullable(node)) errors.add('$path: null is not allowed');
      return;
    }
    final ref = node[r'$ref'];
    if (ref is String) {
      _check(_schemas[ref.split('/').last], value, path, errors);
      return;
    }
    final all = node['allOf'];
    if (all is YamlList) {
      for (final n in all) {
        _check(n, value, path, errors);
      }
      return;
    }
    final enumValues = node['enum'];
    if (enumValues is YamlList && !enumValues.contains(value)) {
      errors.add('$path: $value is not one of $enumValues');
    }
    switch (node['type']) {
      case 'object':
        if (value is! Map) {
          errors.add('$path: not an object');
          return;
        }
        final props = (node['properties'] as YamlMap?) ?? YamlMap();
        for (final r in (node['required'] as YamlList?) ?? const []) {
          if (!value.containsKey(r)) errors.add('$path: missing $r');
        }
        for (final k in value.keys) {
          if (!props.containsKey(k)) {
            if (node['additionalProperties'] == false) {
              errors.add('$path: unknown key $k');
            }
            continue;
          }
          _check(props[k], value[k], '$path.$k', errors);
        }
      case 'array':
        if (value is! List) {
          errors.add('$path: not an array');
          return;
        }
        for (var i = 0; i < value.length; i++) {
          _check(node['items'], value[i], '$path[$i]', errors);
        }
      case 'string':
        if (value is! String) errors.add('$path: not a string');
      case 'integer':
        if (value is! int) errors.add('$path: not an integer');
      case 'number':
        if (value is! num) errors.add('$path: not a number');
      case 'boolean':
        if (value is! bool) errors.add('$path: not a boolean');
    }
  }
}
