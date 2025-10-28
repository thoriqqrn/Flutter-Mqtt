import 'package:flutter/material.dart';
import 'package:mqtt_client/mqtt_client.dart';
import 'package:mqtt_client/mqtt_server_client.dart';
import 'dart:io';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Servo MQTT Controller',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const ServoControlPage(),
    );
  }
}

class ServoControlPage extends StatefulWidget {
  const ServoControlPage({super.key});

  @override
  State<ServoControlPage> createState() => _ServoControlPageState();
}

class _ServoControlPageState extends State<ServoControlPage> {
  // MQTT Configuration
  final String broker = '10.102.196.3'; // IP Raspi kamu
  final int port = 1883;
  final String topic = 'servo/control';
  
  MqttServerClient? client;
  bool isConnected = false;
  String statusMessage = 'Disconnected';
  
  // Servo angles
  double servo1Angle = 90;
  double servo2Angle = 90;

  @override
  void initState() {
    super.initState();
    connectToMqtt();
  }

  @override
  void dispose() {
    client?.disconnect();
    super.dispose();
  }

  // Connect to MQTT Broker
  Future<void> connectToMqtt() async {
    client = MqttServerClient.withPort(broker, 'FlutterClient', port);
    client!.logging(on: false);
    client!.keepAlivePeriod = 60;
    client!.onConnected = onConnected;
    client!.onDisconnected = onDisconnected;
    client!.autoReconnect = true;

    final connMessage = MqttConnectMessage()
        .withClientIdentifier('FlutterClient')
        .startClean()
        .withWillQos(MqttQos.atLeastOnce);
    
    client!.connectionMessage = connMessage;

    try {
      setState(() {
        statusMessage = 'Connecting...';
      });
      
      await client!.connect();
    } on NoConnectionException catch (e) {
      print('Client exception: $e');
      setState(() {
        statusMessage = 'Connection failed';
        isConnected = false;
      });
      client!.disconnect();
    } on SocketException catch (e) {
      print('Socket exception: $e');
      setState(() {
        statusMessage = 'Network error';
        isConnected = false;
      });
      client!.disconnect();
    }
  }

  // Connected callback
  void onConnected() {
    setState(() {
      isConnected = true;
      statusMessage = 'Connected to $broker';
    });
    print('Connected to MQTT broker');
  }

  // Disconnected callback
  void onDisconnected() {
    setState(() {
      isConnected = false;
      statusMessage = 'Disconnected';
    });
    print('Disconnected from MQTT broker');
  }

  // Publish MQTT message
  void publishMessage(String message) {
    if (client == null || !isConnected) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Not connected to broker!')),
      );
      return;
    }

    final builder = MqttClientPayloadBuilder();
    builder.addString(message);
    
    client!.publishMessage(topic, MqttQos.atLeastOnce, builder.payload!);
    print('Published: $message');
  }

  // Send Servo 1 command
  void sendServo1() {
    final message = 'servo1:${servo1Angle.round()}';
    publishMessage(message);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Servo 1 → ${servo1Angle.round()}°'),
        duration: const Duration(milliseconds: 800),
      ),
    );
  }

  // Send Servo 2 command
  void sendServo2() {
    final message = 'servo2:${servo2Angle.round()}';
    publishMessage(message);
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('Servo 2 → ${servo2Angle.round()}°'),
        duration: const Duration(milliseconds: 800),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Servo MQTT Controller'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        actions: [
          IconButton(
            icon: Icon(isConnected ? Icons.cloud_done : Icons.cloud_off),
            onPressed: () {
              if (!isConnected) {
                connectToMqtt();
              }
            },
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Connection Status Card
            Card(
              color: isConnected ? Colors.green.shade50 : Colors.red.shade50,
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Icon(
                      isConnected ? Icons.check_circle : Icons.error,
                      color: isConnected ? Colors.green : Colors.red,
                      size: 48,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      statusMessage,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: isConnected ? Colors.green.shade900 : Colors.red.shade900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Broker: $broker:$port',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey.shade700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            
            const SizedBox(height: 24),

            // Servo 1 Control
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Servo 1',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${servo1Angle.round()}°',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.blue.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Slider(
                      value: servo1Angle,
                      min: 0,
                      max: 180,
                      divisions: 180,
                      label: '${servo1Angle.round()}°',
                      onChanged: (value) {
                        setState(() {
                          servo1Angle = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isConnected ? sendServo1 : null,
                        icon: const Icon(Icons.send),
                        label: const Text('Send to Servo 1'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.blue,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 16),

            // Servo 2 Control
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text(
                          'Servo 2',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.orange.shade100,
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            '${servo2Angle.round()}°',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.orange.shade900,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Slider(
                      value: servo2Angle,
                      min: 0,
                      max: 180,
                      divisions: 180,
                      label: '${servo2Angle.round()}°',
                      onChanged: (value) {
                        setState(() {
                          servo2Angle = value;
                        });
                      },
                    ),
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: ElevatedButton.icon(
                        onPressed: isConnected ? sendServo2 : null,
                        icon: const Icon(Icons.send),
                        label: const Text('Send to Servo 2'),
                        style: ElevatedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(vertical: 16),
                          backgroundColor: Colors.orange,
                          foregroundColor: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),

            const SizedBox(height: 24),

            // Quick Preset Buttons
            Card(
              child: Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Quick Presets',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        ElevatedButton(
                          onPressed: isConnected ? () {
                            setState(() {
                              servo1Angle = 0;
                              servo2Angle = 0;
                            });
                            sendServo1();
                            sendServo2();
                          } : null,
                          child: const Text('Both 0°'),
                        ),
                        ElevatedButton(
                          onPressed: isConnected ? () {
                            setState(() {
                              servo1Angle = 90;
                              servo2Angle = 90;
                            });
                            sendServo1();
                            sendServo2();
                          } : null,
                          child: const Text('Both 90°'),
                        ),
                        ElevatedButton(
                          onPressed: isConnected ? () {
                            setState(() {
                              servo1Angle = 180;
                              servo2Angle = 180;
                            });
                            sendServo1();
                            sendServo2();
                          } : null,
                          child: const Text('Both 180°'),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          if (isConnected) {
            client?.disconnect();
          } else {
            connectToMqtt();
          }
        },
        tooltip: isConnected ? 'Disconnect' : 'Reconnect',
        child: Icon(isConnected ? Icons.power_off : Icons.power),
      ),
    );
  }
}