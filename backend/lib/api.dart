import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'auth.dart';
import 'errors.dart';
import 'store.dart';

class SamatvaApi {
  SamatvaApi(this.store, this.auth);

  final Store store;
  final AuthService auth;

  Handler handler({String? webDir}) {
    final router = _router();
    final webRoot = webDir == null ? null : Directory(webDir);
    final hasWeb = webRoot != null && webRoot.existsSync();

    return (Request request) async {
      final path = request.url.path;
      if (path == 'api' || path.startsWith('api/')) {
        return router.call(request);
      }
      if (hasWeb) return _serveWeb(request, webRoot);
      return Response.ok(
        'Samatva API is running. Point the Flutter app at this server.\n',
        headers: {'content-type': 'text/plain; charset=utf-8'},
      );
    };
  }

  Router _router() {
    final router = Router(notFoundHandler: (req) {
      return _json({'error': 'Route not found.'}, status: 404);
    });

    router.get('/api/health', (Request req) {
      return _json({
        'ok': true,
        'app': 'samatva',
        'version': '1.0.0',
        'time': DateTime.now().toUtc().toIso8601String(),
      });
    });

    router.get('/api/config', (Request req) {
      return _json({
        'currencies': supportedCurrencies,
        'categories': supportedCategories,
        'demo': {
          'email': 'aarav@demo.app',
          'password': 'demo1234',
        },
      });
    });

    router.post('/api/auth/register', (Request req) async {
      final body = await _body(req);
      final user = store.register(
        name: body['name']?.toString() ?? '',
        email: body['email']?.toString() ?? '',
        password: body['password']?.toString() ?? '',
      );
      return _json({
        'token': auth.createToken(user['id'] as String),
        'user': user,
      }, status: 201);
    });

    router.post('/api/auth/login', (Request req) async {
      final body = await _body(req);
      final user = store.login(
        body['email']?.toString() ?? '',
        body['password']?.toString() ?? '',
      );
      return _json({
        'token': auth.createToken(user['id'] as String),
        'user': user,
      });
    });

    router.get('/api/me', (Request req) {
      return _authed(req, (uid) async {
        return _json({'user': store.home(uid)['user']});
      });
    });

    router.patch('/api/me', (Request req) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        return _json({'user': store.updateProfile(uid, body)});
      });
    });

    router.get('/api/home', (Request req) {
      return _authed(req, (uid) async {
        return _json(store.home(uid));
      });
    });

    router.get('/api/groups', (Request req) {
      return _authed(req, (uid) async {
        return _json({'groups': store.groups(uid)});
      });
    });

    router.post('/api/groups', (Request req) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        return _json(store.createGroup(uid, body), status: 201);
      });
    });

    router.post('/api/groups/join', (Request req) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        final code = body['code']?.toString() ?? '';
        return _json(store.joinGroup(uid, code));
      });
    });

    router.get('/api/groups/<id>', (Request req, String id) {
      return _authed(req, (uid) async {
        return _json(store.groupDetail(uid, id));
      });
    });

    router.patch('/api/groups/<id>', (Request req, String id) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        return _json(store.updateGroup(uid, id, body));
      });
    });

    router.delete('/api/groups/<id>', (Request req, String id) {
      return _authed(req, (uid) async {
        final hard = req.url.queryParameters['hard'] == '1';
        store.leaveGroup(uid, id, hardDelete: hard);
        return _json({'ok': true});
      });
    });

    router.post('/api/groups/<id>/members', (Request req, String id) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        final email = body['email']?.toString() ?? '';
        return _json(store.addMember(uid, id, email));
      });
    });

    router.post('/api/groups/<id>/expenses', (Request req, String id) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        return _json(store.addExpense(uid, id, body), status: 201);
      });
    });

    router.post('/api/groups/<id>/settlements', (Request req, String id) {
      return _authed(req, (uid) async {
        final body = await _body(req);
        return _json(store.addSettlement(uid, id, body), status: 201);
      });
    });

    router.delete('/api/expenses/<id>', (Request req, String id) {
      return _authed(req, (uid) async {
        return _json(store.deleteExpense(uid, id));
      });
    });

    router.get('/api/activity', (Request req) {
      return _authed(req, (uid) async {
        final raw = req.url.queryParameters['limit'];
        final limit = int.tryParse(raw ?? '') ?? 40;
        return _json({
          'activity': store.activity(uid, limit: limit.clamp(1, 100)),
        });
      });
    });

    router.get('/api/search', (Request req) {
      return _authed(req, (uid) async {
        final q = req.url.queryParameters['q'] ?? '';
        return _json({'results': store.search(uid, q), 'query': q});
      });
    });

    return router;
  }

  Future<Response> _authed(
    Request req,
    FutureOr<Response> Function(String uid) body,
  ) async {
    final header =
        req.headers['authorization'] ?? req.headers['Authorization'];
    if (header == null || !header.toLowerCase().startsWith('bearer ')) {
      throw ApiError.unauthorized();
    }
    final uid = auth.verifyToken(header.substring(7).trim());
    if (uid == null) throw ApiError.unauthorized();
    return body(uid);
  }

  Future<Map<String, dynamic>> _body(Request req) async {
    final raw = await req.readAsString();
    if (raw.trim().isEmpty) return {};
    final decoded = jsonDecode(raw);
    if (decoded is! Map) {
      throw ApiError.badRequest('Expected a JSON object.');
    }
    return Map<String, dynamic>.from(decoded);
  }

  Response _json(Object data, {int status = 200}) {
    return Response(
      status,
      body: jsonEncode(data),
      headers: const {'content-type': 'application/json; charset=utf-8'},
    );
  }

  Future<Response> _serveWeb(Request request, Directory root) async {
    final segments = request.url.path
        .split('/')
        .where((part) => part.isNotEmpty && part != '.')
        .toList();
    if (segments.contains('..')) return Response.notFound('Not found');
    final path = segments.isEmpty ? 'index.html' : segments.join('/');
    final file = File('${root.path}/$path');
    if (await file.exists()) {
      return Response.ok(
        file.openRead(),
        headers: {'content-type': _contentType(path)},
      );
    }
    // SPA fallback.
    final index = File('${root.path}/index.html');
    if (await index.exists()) {
      return Response.ok(
        index.openRead(),
        headers: {'content-type': 'text/html; charset=utf-8'},
      );
    }
    return Response.notFound('Not found');
  }

  String _contentType(String path) {
    if (path.endsWith('.html')) return 'text/html; charset=utf-8';
    if (path.endsWith('.js')) return 'text/javascript; charset=utf-8';
    if (path.endsWith('.css')) return 'text/css; charset=utf-8';
    if (path.endsWith('.json')) return 'application/json; charset=utf-8';
    if (path.endsWith('.png')) return 'image/png';
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return 'image/jpeg';
    if (path.endsWith('.svg')) return 'image/svg+xml';
    if (path.endsWith('.woff2')) return 'font/woff2';
    if (path.endsWith('.ttf')) return 'font/ttf';
    if (path.endsWith('.wasm')) return 'application/wasm';
    return 'application/octet-stream';
  }
}

/// Cross-origin support so the Flutter web build can talk to the API.
Middleware corsMiddleware() {
  const headers = {
    'Access-Control-Allow-Origin': '*',
    'Access-Control-Allow-Methods': 'GET, POST, PATCH, DELETE, OPTIONS',
    'Access-Control-Allow-Headers': 'Authorization, Content-Type',
    'Access-Control-Max-Age': '86400',
  };

  return (Handler inner) {
    return (Request request) async {
      if (request.method == 'OPTIONS') {
        return Response.ok('', headers: headers);
      }
      final response = await inner(request);
      return response.change(headers: {...response.headers, ...headers});
    };
  };
}

/// Converts thrown errors into friendly JSON responses.
Middleware errorMiddleware() {
  return (Handler inner) {
    return (Request request) async {
      try {
        return await inner(request);
      } on ApiError catch (e) {
        return Response(
          e.status,
          body: jsonEncode({'error': e.message}),
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      } on FormatException {
        return Response(
          400,
          body: jsonEncode({'error': 'Invalid request body.'}),
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      } catch (e, stack) {
        stderr.writeln('Unhandled error on ${request.method} /${request.url}: $e');
        stderr.writeln(stack);
        return Response(
          500,
          body: jsonEncode({'error': 'Something went wrong on our side.'}),
          headers: const {'content-type': 'application/json; charset=utf-8'},
        );
      }
    };
  };
}
