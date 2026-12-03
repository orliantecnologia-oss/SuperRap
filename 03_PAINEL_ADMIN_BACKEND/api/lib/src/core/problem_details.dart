import 'dart:convert';
import 'package:shelf/shelf.dart';

/// RFC 7807 ProblemDetails uniform API error response helper.
Response problemDetails({
  required int status,
  required String title,
  required String detail,
  String type = 'about:blank',
  String? instance,
  Map<String, Object?>? extensions,
}) {
  final payload = <String, Object?>{
    'type': type,
    'title': title,
    'status': status,
    'detail': detail,
    if (instance != null) 'instance': instance,
    ...?extensions,
  };
  return Response(
    status,
    body: jsonEncode(payload),
    headers: const {'content-type': 'application/problem+json; charset=utf-8'},
  );
}

Response jsonOk(Object data, {int status = 200}) {
  return Response(
    status,
    body: jsonEncode(data),
    headers: const {'content-type': 'application/json; charset=utf-8'},
  );
}
