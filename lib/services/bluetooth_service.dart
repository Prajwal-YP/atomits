import 'package:flutter/services.dart';

class BluetoothPeer {
  const BluetoothPeer({required this.name, required this.address});
  final String name;
  final String address;
}

class BluetoothTransferService {
  static const _channel = MethodChannel('com.atomits.app/bluetooth');

  Future<bool> isSupported() async {
    try {
      return await _channel.invokeMethod<bool>('isSupported') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> isEnabled() async {
    try {
      return await _channel.invokeMethod<bool>('isEnabled') ?? false;
    } catch (_) {
      return false;
    }
  }

  Future<bool> requestPermissions() async {
    return await _channel.invokeMethod<bool>('requestPermissions') ?? false;
  }

  Future<bool> requestEnable() async {
    return await _channel.invokeMethod<bool>('requestEnable') ?? false;
  }

  Future<List<BluetoothPeer>> getPairedDevices() async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
          'getPairedDevices',
        ) ??
        const [];
    return raw
        .map(
          (m) => BluetoothPeer(
            name: (m['name'] ?? 'Unknown device').toString(),
            address: (m['address'] ?? '').toString(),
          ),
        )
        .where((p) => p.address.isNotEmpty)
        .toList();
  }

  Future<void> sendPayload({
    required String address,
    required String payload,
  }) async {
    await _channel.invokeMethod<bool>('sendPayload', {
      'address': address,
      'payload': payload,
    });
  }

  Future<String> startReceiving() async {
    final data = await _channel.invokeMethod<String>('startReceiving');
    if (data == null || data.isEmpty) {
      throw PlatformException(
        code: 'EMPTY_PAYLOAD',
        message: 'No data received over Bluetooth.',
      );
    }
    return data;
  }

  Future<void> stopReceiving() async {
    try {
      await _channel.invokeMethod<bool>('stopReceiving');
    } catch (_) {}
  }
}
