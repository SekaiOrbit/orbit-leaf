import 'dart:convert';
import 'dart:io';

/// Lightweight WebDAV client (PROPFIND, MKCOL, PUT, GET) using Basic Auth.
class WebDavSyncService {
  static const _timeout = Duration(seconds: 15);

  String _authHeader(String username, String password) {
    final token = base64Encode(utf8.encode('$username:$password'));
    return 'Basic $token';
  }

  Uri _resolveFolderUri(String serverUrl, String folder) {
    final base = serverUrl.trim().replaceAll(RegExp(r'/+$'), '');
    final cleanFolder = folder.trim().replaceAll(RegExp(r'^/+|/+$'), '');
    final full = cleanFolder.isEmpty ? '$base/' : '$base/$cleanFolder/';
    return Uri.parse(full);
  }

  /// Verifies WebDAV login via PROPFIND and creates the target folder if needed.
  Future<({bool ok, String message})> testAndEnsureFolder({
    required String serverUrl,
    required String username,
    required String password,
    required String folder,
  }) async {
    final baseUri = Uri.tryParse(serverUrl.trim());
    if (baseUri == null || !baseUri.hasScheme) {
      return (ok: false, message: 'Enter a valid http:// or https:// WebDAV URL.');
    }
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final auth = _authHeader(username, password);
      final req = await client.openUrl('PROPFIND', baseUri).timeout(_timeout);
      req.headers.set(HttpHeaders.authorizationHeader, auth);
      req.headers.set('Depth', '0');
      final res = await req.close().timeout(_timeout);
      await res.drain<void>();
      if (res.statusCode == 401 || res.statusCode == 403) {
        return (ok: false, message: 'Login failed (HTTP ${res.statusCode}). Check username/password.');
      }
      if (res.statusCode < 200 || res.statusCode >= 400) {
        return (ok: false, message: 'Server returned HTTP ${res.statusCode}.');
      }

      // Ensure sync folder exists (MKCOL returns 201 Created or 405 Already Exists).
      final folderUri = _resolveFolderUri(serverUrl, folder);
      final mkReq = await client.openUrl('MKCOL', folderUri).timeout(_timeout);
      mkReq.headers.set(HttpHeaders.authorizationHeader, auth);
      final mkRes = await mkReq.close().timeout(_timeout);
      await mkRes.drain<void>();
      if (mkRes.statusCode >= 200 && mkRes.statusCode < 300 ||
          mkRes.statusCode == 405) {
        return (ok: true, message: 'Connected to WebDAV (${baseUri.host}).');
      }
      return (ok: true, message: 'Logged in (folder check HTTP ${mkRes.statusCode}).');
    } catch (e) {
      return (ok: false, message: 'Connection error: $e');
    } finally {
      client.close(force: true);
    }
  }

  /// Uploads a JSON sync snapshot (`orbitleaf_sync.json`) to the WebDAV folder.
  Future<({bool ok, String message})> uploadSnapshot({
    required String serverUrl,
    required String username,
    required String password,
    required String folder,
    required String jsonPayload,
  }) async {
    final folderUri = _resolveFolderUri(serverUrl, folder);
    final fileUri = folderUri.resolve('orbitleaf_sync.json');
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.openUrl('PUT', fileUri).timeout(_timeout);
      req.headers.set(HttpHeaders.authorizationHeader, _authHeader(username, password));
      req.headers.contentType = ContentType.json;
      req.add(utf8.encode(jsonPayload));
      final res = await req.close().timeout(_timeout);
      await res.drain<void>();
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return (ok: true, message: 'Synced to WebDAV (${fileUri.path}).');
      }
      return (ok: false, message: 'Upload failed (HTTP ${res.statusCode}).');
    } catch (e) {
      return (ok: false, message: 'Sync error: $e');
    } finally {
      client.close(force: true);
    }
  }

  /// Downloads `orbitleaf_sync.json` from WebDAV if present.
  Future<String?> downloadSnapshot({
    required String serverUrl,
    required String username,
    required String password,
    required String folder,
  }) async {
    final folderUri = _resolveFolderUri(serverUrl, folder);
    final fileUri = folderUri.resolve('orbitleaf_sync.json');
    final client = HttpClient()..connectionTimeout = _timeout;
    try {
      final req = await client.getUrl(fileUri).timeout(_timeout);
      req.headers.set(HttpHeaders.authorizationHeader, _authHeader(username, password));
      final res = await req.close().timeout(_timeout);
      if (res.statusCode >= 200 && res.statusCode < 300) {
        return await res.transform(utf8.decoder).join().timeout(_timeout);
      }
      await res.drain<void>();
      return null;
    } catch (_) {
      return null;
    } finally {
      client.close(force: true);
    }
  }
}
