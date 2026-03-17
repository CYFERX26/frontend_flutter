import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:web_socket_channel/web_socket_channel.dart';
import '../models/network_log.dart';

enum ConnectionStatus { disconnected, connecting, connected, error }

class WebSocketService extends ChangeNotifier {
  // Alert Channel (Receive)
  WebSocketChannel? _alertChannel;
  ConnectionStatus _status = ConnectionStatus.disconnected;
  String _wsUrl = 'ws://172.20.112.33:8766/ws/alerts';
  
  // Block Command Channel (Send)
  WebSocketChannel? _blockChannel;
  String _blockUrl = 'ws://172.20.112.125:8767';
  bool _isBlockChannelConnected = false;

  Timer? _reconnectTimer;
  Timer? _mockTimer;

  bool _useMockData = true; // Toggle for demo mode

  ConnectionStatus get status => _status;
  String get wsUrl => _wsUrl;
  bool get isConnected => _status == ConnectionStatus.connected;
  bool get isMockMode => _useMockData;

  final StreamController<NetworkLogEntry> _logController =
      StreamController<NetworkLogEntry>.broadcast();
  Stream<NetworkLogEntry> get logStream => _logController.stream;

  void connect(String url) {
    _wsUrl = url;
    // Assume the block URL is on the same host but port 8767 if not specified
    // Or just default to the known block URL
    final uri = Uri.parse(_blockUrl);
    _blockUrl = 'ws://${uri.host}:8767';
    
    _useMockData = false;
    stopMockData();
    _connect();
  }

  void _connect() {
    _status = ConnectionStatus.connecting;
    notifyListeners();
    debugPrint('[WS] Connecting to Alerts $_wsUrl ...');
    debugPrint('[WS] Connecting to Block $_blockUrl ...');

    // 1. Connect Alert Channel
    try {
      _alertChannel?.sink.close();
      _alertChannel = WebSocketChannel.connect(Uri.parse(_wsUrl));

      _alertChannel!.ready.then((_) {
        debugPrint('[WS] ✅ Connected to Alerts $_wsUrl');
        _status = ConnectionStatus.connected;
        notifyListeners();
      }).catchError((error) {
        debugPrint('[WS] ❌ Alert Connection failed: $error');
        _status = ConnectionStatus.error;
        notifyListeners();
        _scheduleReconnect();
      });

      _alertChannel!.stream.listen(
        (data) {
          debugPrint('[WS] 📨 Received: ${(data as String).substring(0, data.length > 200 ? 200 : data.length)}');
          try {
            final json = jsonDecode(data);
            if (json is List) {
              for (final item in json) {
                _logController.add(NetworkLogEntry.fromJson(item));
              }
            } else {
              _logController.add(NetworkLogEntry.fromJson(json));
            }
          } catch (e) {
            debugPrint('[WS] Parse error: $e');
          }
        },
        onError: (error) {
          debugPrint('[WS] ❌ Alert Stream error: $error');
          _status = ConnectionStatus.error;
          notifyListeners();
          _scheduleReconnect();
        },
        onDone: () {
          debugPrint('[WS] 🔌 Alert Connection closed');
          _status = ConnectionStatus.disconnected;
          notifyListeners();
          _scheduleReconnect();
        },
      );
    } catch (e) {
      debugPrint('[WS] ❌ Alert Exception: $e');
      _status = ConnectionStatus.error;
      notifyListeners();
      _scheduleReconnect();
    }

    // 2. Connect Block Channel
    try {
      _blockChannel?.sink.close();
      _blockChannel = WebSocketChannel.connect(Uri.parse(_blockUrl));
      
      _blockChannel!.ready.then((_) {
         debugPrint('[WS] ✅ Connected to Block Channel $_blockUrl');
         _isBlockChannelConnected = true;
      }).catchError((e) {
         debugPrint('[WS] ❌ Block Channel failed: $e');
         _isBlockChannelConnected = false;
      });

      // Crucial: Listen to the stream to keep the connection alive and handle closures/errors
      _blockChannel!.stream.listen(
        (data) {
          debugPrint('[WS] Block Channel received (unexpected): $data');
        },
        onError: (error) {
          debugPrint('[WS] ❌ Block Channel error: $error');
          _isBlockChannelConnected = false;
        },
        onDone: () {
          debugPrint('[WS] 🔌 Block Channel closed');
          _isBlockChannelConnected = false;
        },
      );
      
    } catch (e) {
       debugPrint('[WS] ❌ Block Channel Exception: $e');
       _isBlockChannelConnected = false;
    }
  }

  void startMockData() {
    _useMockData = true;
    _status = ConnectionStatus.connected;
    notifyListeners();
    _startMockStream();
  }

  void stopMockData() {
    _mockTimer?.cancel();
    _mockTimer = null;
  }

  final _rand = Random();
  final _mockIps = [
    '192.168.1.105', '10.0.0.23', '203.0.113.42', '198.51.100.77',
    '172.16.0.8', '45.33.32.156', '104.21.0.1', '185.220.101.45',
    '91.108.4.12', '77.88.8.8', '1.1.1.1', '8.8.8.8',
  ];

  final _destIps = [
    '192.168.1.1', '10.0.0.1', '172.16.0.1', '192.168.0.100',
  ];

  void _startMockStream() {
    _mockTimer?.cancel();
    // Generate bursts to simulate real network activity
    _mockTimer = Timer.periodic(const Duration(milliseconds: 800), (t) {
      final count = _rand.nextInt(3) + 1;
      for (int i = 0; i < count; i++) {
        Future.delayed(Duration(milliseconds: i * 150), () {
          _logController.add(_generateMockEntry());
        });
      }
    });
  }

  NetworkLogEntry _generateMockEntry() {
    final scenarios = [
      _genBruteForce,
      _genDDoS,
      _genNormal,
      _genNormal,
      _genNormal,
      _genAnomaly,
      _genFirewall,
      _genAuthFail,
      _genNormal,
      _genNormal,
      _genPortScan,
    ];

    final fn = scenarios[_rand.nextInt(scenarios.length)];
    return fn();
  }

  NetworkLogEntry _genNormal() {
    final protocols = ['TCP', 'UDP', 'HTTP', 'HTTPS', 'DNS'];
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[_rand.nextInt(_destIps.length)],
      sourcePort: 1024 + _rand.nextInt(64000),
      destPort: [80, 443, 53, 8080, 22][_rand.nextInt(5)],
      protocol: protocols[_rand.nextInt(protocols.length)],
      threatLevel: ThreatLevel.benign,
      logType: LogType.normal,
      message: 'Normal traffic flow',
      confidence: 0.99,
    );
  }

  NetworkLogEntry _genBruteForce() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(4)],
      destIp: _destIps[0],
      sourcePort: 1024 + _rand.nextInt(64000),
      destPort: 22,
      protocol: 'SSH',
      threatLevel: ThreatLevel.critical,
      logType: LogType.bruteforce,
      message: 'SSH brute-force attack detected — ${_rand.nextInt(200) + 50} failed attempts',
      attackType: 'Brute Force SSH',
      confidence: 0.92 + _rand.nextDouble() * 0.07,
      details: {'failed_logins': _rand.nextInt(200) + 50, 'duration_s': _rand.nextInt(120)},
    );
  }

  NetworkLogEntry _genDDoS() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[_rand.nextInt(_destIps.length)],
      sourcePort: _rand.nextInt(65535),
      destPort: 80,
      protocol: 'TCP',
      threatLevel: ThreatLevel.high,
      logType: LogType.ddos,
      message: 'DDoS SYN flood — ${(_rand.nextInt(9000) + 1000)} pkt/s',
      attackType: 'DDoS SYN Flood',
      confidence: 0.87 + _rand.nextDouble() * 0.1,
      details: {'packets_per_sec': _rand.nextInt(9000) + 1000},
    );
  }

  NetworkLogEntry _genAnomaly() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[_rand.nextInt(_destIps.length)],
      sourcePort: 1024 + _rand.nextInt(64000),
      destPort: [443, 8443, 9090][_rand.nextInt(3)],
      protocol: 'HTTPS',
      threatLevel: ThreatLevel.medium,
      logType: LogType.anomaly,
      message: 'Anomalous packet size — ${(_rand.nextInt(400) + 200)}% above baseline',
      attackType: 'Traffic Anomaly',
      confidence: 0.75 + _rand.nextDouble() * 0.15,
      details: {'packet_size_pct': _rand.nextInt(400) + 200},
    );
  }

  NetworkLogEntry _genFirewall() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[_rand.nextInt(_destIps.length)],
      sourcePort: _rand.nextInt(65535),
      destPort: [3306, 5432, 27017, 6379][_rand.nextInt(4)],
      protocol: 'TCP',
      threatLevel: ThreatLevel.high,
      logType: LogType.blocked,
      message: 'Firewall blocked unauthorized DB access attempt',
      attackType: 'Unauthorized Access',
      confidence: 0.95,
    );
  }

  NetworkLogEntry _genAuthFail() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[0],
      sourcePort: 1024 + _rand.nextInt(64000),
      destPort: 443,
      protocol: 'HTTPS',
      threatLevel: ThreatLevel.medium,
      logType: LogType.auth,
      message: 'Multiple authentication failures — credential stuffing suspected',
      attackType: 'Credential Stuffing',
      confidence: 0.80 + _rand.nextDouble() * 0.12,
    );
  }

  NetworkLogEntry _genPortScan() {
    return NetworkLogEntry(
      id: _uid(),
      timestamp: DateTime.now(),
      sourceIp: _mockIps[_rand.nextInt(_mockIps.length)],
      destIp: _destIps[_rand.nextInt(_destIps.length)],
      sourcePort: _rand.nextInt(65535),
      destPort: _rand.nextInt(65535),
      protocol: 'TCP',
      threatLevel: ThreatLevel.high,
      logType: LogType.attack,
      message: 'Port scan detected — ${_rand.nextInt(500) + 100} ports scanned',
      attackType: 'Port Scan',
      confidence: 0.88 + _rand.nextDouble() * 0.1,
      details: {'ports_scanned': _rand.nextInt(500) + 100},
    );
  }
  
  String _uid() =>
      DateTime.now().millisecondsSinceEpoch.toString() +
      _rand.nextInt(9999).toString();

  void sendBlockIp(String ip, int time) {
    if (_blockChannel != null && _isBlockChannelConnected) {
      try {
        final data = jsonEncode({
          'ip': ip,
          'time': time,
        });
        _blockChannel!.sink.add(data);
        debugPrint('[WS] 📤 Sent block command to port 8767: $data');
      } catch (e) {
        debugPrint('[WS] ❌ Send Block Error: $e');
        _isBlockChannelConnected = false;
        // Do not force full reconnect here to avoid disrupting alerts
      }
    } else {
      debugPrint('[WS] ❌ Cannot send block command: Block Channel not connected. (Status: $_isBlockChannelConnected)');
      // Only reconnect if truly disconnected and not already trying
      if (!_useMockData && _status != ConnectionStatus.connecting) {
         _connect(); 
      }
    }
  }

  void _scheduleReconnect() {
    _reconnectTimer?.cancel();
    _reconnectTimer = Timer(const Duration(seconds: 5), () {
      if (!_useMockData) _connect();
    });
  }

  void disconnect() {
    _reconnectTimer?.cancel();
    _mockTimer?.cancel();
    _alertChannel?.sink.close();
    _blockChannel?.sink.close();
    _status = ConnectionStatus.disconnected;
    _isBlockChannelConnected = false;
    notifyListeners();
  }

  @override
  void dispose() {
    disconnect();
    _logController.close();
    super.dispose();
  }
}
