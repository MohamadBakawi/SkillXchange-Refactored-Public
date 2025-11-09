import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:url_launcher/url_launcher.dart';
// Note: The original file mentioned flutter_secure_storage was removed.
// This implementation stores the token in memory only.
// For production, consider re-integrating a secure storage solution.


class DropboxAuthNotifier extends ChangeNotifier {
  String? _accessToken;
  bool _isAuthenticating = false;

  String? get accessToken => _accessToken;
  bool get isAuthenticated => _accessToken != null;
  bool get isAuthenticating => _isAuthenticating;

  DropboxAuthNotifier() {
    debugPrint("DropboxAuthNotifier: Initialized. Token is in-memory only.");
  }

  Future<bool> authenticate() async {
    if (_isAuthenticating) return false;
    _isAuthenticating = true;
    notifyListeners();

    HttpServer? server;
    bool success = false;
    try {
      const redirectUri = 'http://localhost:8080';
      server = await HttpServer.bind(InternetAddress.loopbackIPv4, 8080);
      final String state = _generateRandomString(16);
      final authUrl = Uri.parse(
          'https://www.dropbox.com/oauth2/authorize?client_id=$_dropboxAppKey&response_type=code&redirect_uri=$redirectUri&state=$state&token_access_type=offline');

      if (!await canLaunchUrl(authUrl)) throw Exception('Could not launch URL.');
      await launchUrl(authUrl, mode: LaunchMode.externalApplication);

      final request = await server.first.timeout(const Duration(minutes: 5));
      final params = request.uri.queryParameters;

      if (params['state'] != state) throw Exception('Invalid state parameter.');
      final code = params['code'];
      if (code == null) throw Exception('Authorization code not found.');

      final response = await http.post(
        Uri.parse('https://api.dropboxapi.com/oauth2/token'),
        headers: {'Content-Type': 'application/x-www-form-urlencoded'},
        body: {
          'code': code, 'grant_type': 'authorization_code', 'client_id': _dropboxAppKey,
          'client_secret': _dropboxAppSecret, 'redirect_uri': redirectUri,
        },
      );

      request.response
        ..statusCode = HttpStatus.ok
        ..headers.contentType = ContentType.html
        ..write('<html><body><h1>Authentication successful!</h1><p>You can close this window now.</p><script>window.close();</script></body></html>')
        ..close();

      if (response.statusCode == 200) {
        final tokenData = jsonDecode(response.body);
        _accessToken = tokenData['access_token'] as String?;
        if (_accessToken != null) success = true;
      } else {
        throw Exception('Failed to get token (${response.statusCode}): ${response.body}');
      }
    } catch (e) {
      debugPrint("Dropbox Auth Error: $e");
      _accessToken = null;
      success = false;
    } finally {
      await server?.close(force: true);
      _isAuthenticating = false;
      notifyListeners();
    }
    return success;
  }

  Future<void> logout() async {
    _accessToken = null;
    notifyListeners();
  }

  Future<void> handleTokenError() async {
    _accessToken = null;
    notifyListeners();
  }

  String _generateRandomString(int length) {
    final random = Random.secure();
    return base64Url.encode(List<int>.generate(length, (i) => random.nextInt(256)));
  }
}