import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

import '../test_support/fake_webdav_server.dart';

void main() {
  test(
    'a client that disconnects during an upload does not fail the server',
    () async {
      final server = await FakeWebDavServer.start();
      addTearDown(server.close);
      final socket = await Socket.connect(
        InternetAddress.loopbackIPv4,
        server.url.port,
      );
      final auth = base64Encode(utf8.encode('vaultapp:secret'));
      socket.write(
        'PUT /vault/part.shtr HTTP/1.1\r\n'
        'Host: 127.0.0.1\r\n'
        'Authorization: Basic $auth\r\n'
        'Content-Length: 100\r\n\r\n'
        'only ten b',
      );
      await socket.flush();
      for (var i = 0; i < 100 && server.log.isEmpty; i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      socket.destroy();
      // Give the server's handler time to see the closed connection.
      await Future<void>.delayed(const Duration(milliseconds: 200));
      expect(server.log, ['PUT /vault/part.shtr']);
      expect(server.files, isEmpty);
    },
  );
}
