import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:prune/api/demo_prune_api.dart';
import 'package:prune/api/http_prune_api.dart';
import 'package:prune/api/models.dart';

class FakeHttpClient extends http.BaseClient {
  final Map<String, http.Response> responses;
  final requests = <http.BaseRequest>[];

  FakeHttpClient(this.responses);

  @override
  Future<http.StreamedResponse> send(http.BaseRequest request) async {
    requests.add(request);
    final key = '${request.method} ${request.url.path}';
    final response =
        responses[key] ?? http.Response(jsonEncode({'error': 'missing'}), 500);
    return http.StreamedResponse(
      Stream.value(response.bodyBytes),
      response.statusCode,
      headers: response.headers,
      reasonPhrase: response.reasonPhrase,
    );
  }
}

void main() {
  test('model getters calculate values', () {
    const zeroMetric = Metric(
      label: 'zero',
      value: 2,
      maximum: 0,
      displayValue: '',
      color: Color(0xFF000000),
    );
    const halfMetric = Metric(
      label: 'half',
      value: 5,
      maximum: 10,
      displayValue: '',
      color: Color(0xFF000000),
    );
    const pool = PoolInfo(
      name: 'tank',
      status: 'online',
      size: 10,
      used: 5,
      free: 5,
      layout: '',
      lastScrub: '',
      encrypted: false,
      errors: 0,
    );
    const file = FileEntry(
      name: 'folder',
      path: '/folder',
      type: 'directory',
      size: 0,
      modified: '',
      permissions: '',
    );
    expect(zeroMetric.fraction, 0);
    expect(halfMetric.fraction, 0.5);
    expect(pool.usedFraction, 0.5);
    expect(file.isDirectory, isTrue);
    final dashboard = DemoPruneApi.dashboard();
    expect(dashboard.runningJobs, 1);
    expect(dashboard.activeAlerts, 1);
    expect(dashboard.uptimeSeconds, 3660);
  });

  test('server status json parsing handles missing values', () {
    final status = ServerStatus.fromJson(const {
      'configured': true,
      'connected': true,
      'certificate_fingerprint': 'abcdef12abcdef12',
    });
    expect(status.configured, isTrue);
    expect(status.hostname, '');
    expect(status.formattedCertificateFingerprint, 'abcdef12 abcdef12');
  });

  test('demo api operations return deterministic data', () async {
    const api = DemoPruneApi();
    expect((await api.loadAuthState()).authenticated, isTrue);
    expect((await api.login('', '')).ok, isFalse);
    expect((await api.login('u', 'p')).ok, isTrue);
    await api.logout();
    expect((await api.changePassword('', 'short')).ok, isFalse);
    expect((await api.changePassword('old', 'new-password')).ok, isTrue);
    expect((await api.startMfa())?.secret, isNotEmpty);
    expect((await api.enableMfa('')).ok, isFalse);
    expect((await api.enableMfa('123456')).ok, isTrue);
    expect((await api.disableMfa()).ok, isTrue);
    expect((await api.loadDashboard()).status.hostname, 'nas.home');
    expect((await api.listFiles('/')).length, 3);
    expect((await api.probeCertificate('https://nas')).requiresTrust, isFalse);
    expect((await api.bootstrap('', '', '')).ok, isFalse);
    expect((await api.bootstrap('u', 'p', 's')).ok, isTrue);
    expect((await api.runAction('target', 'action', const {})).ok, isTrue);
    expect((await api.uploadFile('/mnt', 'file.txt', const [1])).ok, isTrue);
    expect((await api.uploadFile('/mnt', '', const [])).ok, isFalse);
    expect((await api.loadNotificationSettings()).emailRecipient, isNotEmpty);
    expect(
      (await api.saveNotificationSettings('me@example.com', 'https://hook')).ok,
      isTrue,
    );
    expect((await api.testNotification('email')).ok, isTrue);
    expect((await api.checkUpdates()).updateAvailable, isTrue);
  });

  test('http api parses dashboard, files, actions and updates', () async {
    final dashboard = {
      'status': {
        'configured': true,
        'connected': true,
        'hostname': 'nas',
        'truenas_version': '25.10',
        'prune_version': '0.1.0',
        'server_address': 'https://nas',
      },
      'resources': {
        'cpu': {
          'label': 'CPU',
          'value': 10,
          'maximum': 100,
          'display_value': '10%',
          'detail': 'cores',
        },
        'memory': {
          'label': 'Memory',
          'value': 4,
          'maximum': 16,
          'display_value': '4 GiB',
          'detail': 'used',
        },
      },
      'pools': [
        const {
          'name': 'tank',
          'status': 'online',
          'size': 10,
          'used': 5,
          'free': 5,
          'layout': 'mirror',
          'last_scrub': 'today',
          'encrypted': true,
          'errors': 0,
        },
      ],
      'disks': [
        const {
          'name': 'sda',
          'serial': 'serial',
          'pool': 'tank',
          'status': 'online',
          'size': 10,
          'temperature': 30,
          'smart_status': 'passed',
        },
      ],
      'shares': [
        const {
          'name': 'Media',
          'path': '/mnt/tank/media',
          'type': 'SMB',
          'public': true,
          'time_machine': false,
          'quota': '',
          'users': ['me'],
        },
      ],
      'apps': [
        const {
          'id': 'app',
          'name': 'App',
          'category': 'Media',
          'version': '1',
          'status': 'running',
          'update_available': true,
          'web_url': 'https://app',
          'description': 'description',
          'icon_url': 'https://example.test/icon.png',
        },
      ],
      'vms': [
        const {
          'id': '1',
          'name': 'VM',
          'status': 'running',
          'cpus': 2,
          'memory_mb': 4096,
          'disk_gb': 40,
          'autostart': true,
          'os': 'Linux',
        },
      ],
      'snapshots': [
        const {
          'name': 'snap',
          'dataset': 'tank',
          'created': 'today',
          'recursive': true,
          'retention': '30 days',
        },
      ],
      'replications': [
        const {
          'name': 'copy',
          'source': 'a',
          'target': 'b',
          'direction': 'push',
          'transport': 'ssh',
          'last_run': 'today',
          'next_run': 'tomorrow',
          'status': 'success',
        },
      ],
      'activity': [
        const {
          'id': '1',
          'title': 'job',
          'detail': 'detail',
          'level': 'warning',
          'progress': 50,
          'running': true,
          'dismissed': false,
          'created': 'now',
        },
      ],
      'health': const {
        'cpu_model': 'cpu',
        'cpu_cores': 8,
        'cpu_percent': 10,
        'memory_percent': 20,
        'memory_text': 'memory',
        'network_text': 'network',
        'ups_status': 'online',
        'ups_detail': 'detail',
        'advisories': ['one'],
      },
    };
    final files = [
      const {
        'name': 'file',
        'path': '/file',
        'type': 'file',
        'size': 2,
        'modified': 'today',
        'permissions': 'rw',
      },
    ];
    final client = FakeHttpClient({
      'GET /root/api/auth/session': http.Response(
        jsonEncode({
          'configured': true,
          'authenticated': true,
          'username': 'owner',
          'mfa_enabled': true,
        }),
        200,
      ),
      'POST /root/api/auth/login': http.Response(jsonEncode({'ok': true}), 200),
      'POST /root/api/auth/logout': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'POST /root/api/security/password': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'POST /root/api/security/mfa/start': http.Response(
        jsonEncode({
          'ok': true,
          'secret': 'secret',
          'otpauth_url': 'otpauth://x',
        }),
        200,
      ),
      'POST /root/api/security/mfa/enable': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'POST /root/api/security/mfa/disable': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'GET /root/api/dashboard': http.Response(jsonEncode(dashboard), 200),
      'GET /root/api/files': http.Response(jsonEncode(files), 200),
      'POST /root/api/bootstrap/certificate': http.Response(
        jsonEncode({'fingerprint': 'ab' * 32, 'requires_trust': true}),
        200,
      ),
      'POST /root/api/bootstrap': http.Response(
        jsonEncode({'ok': true, 'message': 'connected'}),
        200,
      ),
      'POST /root/api/actions': http.Response(
        jsonEncode({'success': true, 'message': 'started'}),
        200,
      ),
      'POST /root/api/files/upload': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'GET /root/api/notifications': http.Response(
        jsonEncode({
          'email_recipient': 'owner@example.com',
          'webhook_url': 'https://hook',
        }),
        200,
      ),
      'POST /root/api/notifications': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'POST /root/api/notifications/test': http.Response(
        jsonEncode({'ok': true}),
        200,
      ),
      'GET /root/api/update-check': http.Response(
        jsonEncode({
          'failed': false,
          'update_available': true,
          'current_version': '0.1.0',
          'latest_version': '0.2.0',
          'release_url': 'release',
          'releases_url': 'releases',
        }),
        200,
      ),
    });
    final api = HttpPruneApi(client, baseUri: Uri.parse('http://server/root/'));
    final auth = await api.loadAuthState();
    expect(auth.authenticated, isTrue);
    expect(auth.mfaEnabled, isTrue);
    expect((await api.login('owner', 'password', '123456')).ok, isTrue);
    await api.logout();
    expect((await api.changePassword('old', 'new-password')).ok, isTrue);
    expect((await api.startMfa())?.otpauthUrl, 'otpauth://x');
    expect((await api.enableMfa('123456')).ok, isTrue);
    expect((await api.disableMfa()).ok, isTrue);
    final parsed = await api.loadDashboard();
    expect(parsed.status.hostname, 'nas');
    expect(parsed.cpu.fraction, 0.1);
    expect(parsed.pools.single.name, 'tank');
    expect(parsed.disks.single.smartStatus, 'passed');
    expect(parsed.shares.single.users.single, 'me');
    expect(parsed.apps.single.updateAvailable, isTrue);
    expect(parsed.apps.single.iconUrl, 'https://example.test/icon.png');
    expect(parsed.vms.single.autostart, isTrue);
    expect(parsed.snapshots.single.recursive, isTrue);
    expect(parsed.replications.single.transport, 'ssh');
    expect(parsed.activity.single.progress, 50);
    expect(parsed.health.advisories.single, 'one');
    expect((await api.listFiles('/mnt')).single.name, 'file');
    expect((await api.uploadFile('/mnt', 'file.txt', const [1, 2])).ok, isTrue);
    expect(
      (await api.loadNotificationSettings()).emailRecipient,
      'owner@example.com',
    );
    expect(
      (await api.saveNotificationSettings('me@example.com', 'https://hook')).ok,
      isTrue,
    );
    expect((await api.testNotification('webhook')).ok, isTrue);
    final probe = await api.probeCertificate('https://nas');
    expect(probe.requiresTrust, isTrue);
    expect(probe.fingerprint, 'ab' * 32);
    expect((await api.bootstrap('u', 'p', 's', '', 'ab' * 32)).ok, isTrue);
    final bootstrap = client.requests.whereType<http.Request>().firstWhere(
      (request) => request.url.path == '/root/api/bootstrap',
    );
    expect(jsonDecode(bootstrap.body)['trust_certificate'], isTrue);
    expect(jsonDecode(bootstrap.body)['certificate_fingerprint'], 'ab' * 32);
    expect(
      (await api.runAction('target', 'action', const {'a': 'b'})).ok,
      isTrue,
    );
    expect((await api.checkUpdates()).latestVersion, '0.2.0');
    expect(
      client.requests.map((request) => request.url.path),
      contains('/root/api/dashboard'),
    );
    final upload = client.requests.whereType<http.MultipartRequest>().single;
    expect(upload.fields['path'], '/mnt');
    expect(upload.files.single.filename, 'file.txt');
  });

  test('http api throws for failed reads and parses failed posts', () async {
    final client = FakeHttpClient({
      'GET /api/dashboard': http.Response('failed', 500),
      'GET /api/files': http.Response('failed', 500),
      'POST /api/bootstrap/certificate': http.Response(
        jsonEncode({'error': 'bad certificate'}),
        502,
      ),
      'POST /api/bootstrap': http.Response(jsonEncode({'message': 'bad'}), 502),
      'POST /api/actions': http.Response(
        jsonEncode({'success': false, 'message': 'bad'}),
        200,
      ),
      'POST /api/auth/login': http.Response(jsonEncode({'error': 'bad'}), 401),
    });
    final api = HttpPruneApi(client, baseUri: Uri.parse('http://server'));
    await expectLater(api.loadDashboard(), throwsStateError);
    await expectLater(api.listFiles('/'), throwsStateError);
    await expectLater(api.probeCertificate('https://nas'), throwsStateError);
    expect((await api.bootstrap('u', 'p', 's')).ok, isFalse);
    final action = await api.runAction('target', 'action', const {});
    expect(action.ok, isFalse);
    expect(action.message, 'bad');
    expect((await api.login('u', 'p')).ok, isFalse);
    expect((await api.login('u', 'p')).message, 'bad');
  });
}
