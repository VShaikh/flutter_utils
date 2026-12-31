import 'dart:convert';
import 'dart:io';

import 'package:flutter_utils/utils/log_utils.dart';
import 'package:http/http.dart' as http;

String makeUrl(String ip, int port, String path) {
  return 'http://$ip:$port/$path';
}

Map<String, String> buildBasicAuthHeaders(String username, String password) {
  final basicAuth = 'Basic ${base64.encode(utf8.encode('$username:$password'))}';
  return <String, String>{HttpHeaders.authorizationHeader: basicAuth};
}

Future<dynamic> getJson(
  String url, {
  Map<String, String>? headers,
  Duration? timeout,
}) async {
  addDebug('[HTTP] $url');
  final request = http.get(Uri.parse(url), headers: headers);
  final response = timeout != null ? await request.timeout(timeout) : await request;
  if (response.statusCode == 200) {
    return jsonDecode(response.body);
  }
  addDebug('[HTTP] $url : HTTP ${response.statusCode}');
  return null;
}

Future<bool> downloadHttpFile(
  String url,
  String destFile, {
  Map<String, String>? headers,
  Duration? timeout,
  void Function(String message)? onError,
  void Function(int receivedBytes)? onComplete,
}) async {
  addDebug('[HTTP] $url');
  final client = http.Client();
  IOSink? sink;
  File? file;
  var succeeded = false;
  try {
    final request = http.Request('GET', Uri.parse(url));
    if (headers != null) {
      request.headers.addAll(headers);
    }
    final responseFuture = client.send(request);
    final response = timeout != null ? await responseFuture.timeout(timeout) : await responseFuture;
    if (response.statusCode != 200) {
      final message = 'HTTP ${response.statusCode} downloading $url';
      addDebug('[HTTP] $message');
      onError?.call(message);
      return false;
    }
    file = File(destFile);
    await file.parent.create(recursive: true);
    sink = file.openWrite();
    var receivedBytes = 0;
    final stream = timeout != null ? response.stream.timeout(timeout) : response.stream;
    await for (final chunk in stream) {
      sink.add(chunk);
      receivedBytes += chunk.length;
    }
    await sink.flush();
    await sink.close();
    sink = null;
    succeeded = true;
    onComplete?.call(receivedBytes);
    return true;
  } catch (e, stackTrace) {
    final message = 'Download error for $url: $e';
    addDebug('[HTTP] $message\n$stackTrace');
    onError?.call(message);
    return false;
  } finally {
    if (sink != null) {
      try {
        await sink.close();
      } catch (_) {}
    }
    if (!succeeded && file != null) {
      try {
        if (await file.exists()) {
          await file.delete();
        }
      } catch (_) {}
    }
    client.close();
  }
}

Future<http.Response> multipartUpload(
  String url,
  String filePath, {
  String fileField = 'file_uploaded',
  Map<String, String>? fields,
  Map<String, String>? headers,
}) async {
  addDebug('[HTTP] Uploading file to $url');
  final request = http.MultipartRequest('POST', Uri.parse(url));
  if (headers != null) {
    request.headers.addAll(headers);
  }
  request.files.add(await http.MultipartFile.fromPath(fileField, filePath));
  if (fields != null) {
    request.fields.addAll(fields);
  }
  final streamedResponse = await request.send();
  return http.Response.fromStream(streamedResponse);
}
