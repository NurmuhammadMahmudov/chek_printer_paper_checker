import 'dart:typed_data';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_libserialport/flutter_libserialport.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(home: Salom());
  }
}

class Salom extends StatefulWidget {
  const Salom({super.key});

  @override
  State<Salom> createState() => _SalomState();
}

class _SalomState extends State<Salom> {
  String paperStatus = 'Tekshirilmagan';
  String printerStatus = 'Hozir tekshiring';
  List<String> logs = [];
  SerialPort? activePort;
  Timer? statusCheckTimer;

  void addLog(String message) {
    setState(() {
      logs.add(message);
    });
    print(message);
  }

  // Doimiy monitoring - har 2 sekundda tekshiradi
  void startMonitoring() {
    stopMonitoring();
    
    logs.clear();
    addLog('🔄 Monitoring boshlandi...\n');

    final ports = SerialPort.availablePorts;
    if (ports.isEmpty) {
      addLog('❌ Port topilmadi!');
      return;
    }

    final port = SerialPort(ports.first);
    final config = SerialPortConfig();
    config.baudRate = 9600;
    config.bits = 8;
    config.parity = SerialPortParity.none;
    config.stopBits = 1;
    config.setFlowControl(SerialPortFlowControl.none);
    port.config = config;

    if (!port.openReadWrite()) {
      addLog('❌ Port ochilmadi: ${SerialPort.lastError}');
      port.dispose();
      return;
    }

    addLog('✅ Port ochildi - monitoring...');
    activePort = port;

    // Har 2 sekundda test qilish
    int testNumber = 0;
    statusCheckTimer = Timer.periodic(const Duration(seconds: 2), (timer) {
      testNumber++;
      addLog('\n--- Test #$testNumber ---');
      
      // Test print yozish
      final testText = 'Test $testNumber\n';
      try {
        port.write(Uint8List.fromList(testText.codeUnits));
        addLog('📤 Yuborildi: $testText');
        
        // Javobni kutish
        Future.delayed(const Duration(milliseconds: 300), () {
          final available = port.bytesAvailable;
          if (available > 0) {
            final data = port.read(available);
            addLog('📥 JAVOB: $data');
            setState(() {
              paperStatus = '✅ Qog\'oz BOR (data keldi)';
              printerStatus = 'Ishlayapti';
            });
          } else {
            addLog('ℹ️ Javob yo\'q (bu normal)');
            setState(() {
              paperStatus = '🟡 Noma\'lum (javob yo\'q)';
              printerStatus = 'Print qilyapti';
            });
          }
        });
      } catch (e) {
        addLog('❌ Xatolik: $e');
        setState(() {
          paperStatus = '❌ Xatolik';
          printerStatus = 'Muammo bor';
        });
        timer.cancel();
      }
    });
  }

  void stopMonitoring() {
    statusCheckTimer?.cancel();
    statusCheckTimer = null;
    closePort();
    addLog('⏹️ Monitoring to\'xtatildi\n');
  }

  // Physical test - qog'ozni tekshirish
  void physicalTest() {
    logs.clear();
    addLog('🧪 Physical Test\n');
    addLog('📋 QADAMLAR:');
    addLog('1️⃣ Printerdan qog\'ozni OLIB TASHLANG');
    addLog('2️⃣ "QOGOZ YOQ - TEST" tugmasini bosing');
    addLog('3️⃣ Printer ERROR berishi kerak (qizil LED)');
    addLog('4️⃣ Qog\'ozni QOYING');
    addLog('5️⃣ "QOGOZ BOR - TEST" tugmasini bosing');
    addLog('6️⃣ Printer ishlashi kerak\n');
    
    setState(() {
      printerStatus = 'Physical test rejimida';
      paperStatus = 'Qadamlarni bajaring';
    });
  }

  // Qog'oz yo'q test
  void testNoPaper() {
    logs.clear();
    addLog('❌ QOGOZ YOQ - TEST\n');

    final ports = SerialPort.availablePorts;
    if (ports.isEmpty) {
      addLog('❌ Port topilmadi!');
      return;
    }

    final port = SerialPort(ports.first);
    final config = SerialPortConfig();
    config.baudRate = 9600;
    config.bits = 8;
    config.parity = SerialPortParity.none;
    config.stopBits = 1;
    config.setFlowControl(SerialPortFlowControl.none);
    port.config = config;

    if (!port.openReadWrite()) {
      addLog('❌ Port ochilmadi');
      port.dispose();
      return;
    }

    activePort = port;
    addLog('📤 Test matn yuborilmoqda...');
    
    // Katta matn - agar qog'oz bo'lmasa, printer xatolik beradi
    final text = 'QOGOZ YOQ TEST\n' * 5;
    port.write(Uint8List.fromList(text.codeUnits));
    
    addLog('✅ Yuborildi');
    addLog('💡 Printer LEDiga qarang:');
    addLog('   🔴 QIZIL LED = Qog\'oz YO\'Q');
    addLog('   🟢 YASHIL LED = Qog\'oz BOR');

    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        paperStatus = 'LED rangini tekshiring';
        printerStatus = 'Printer LEDiga qarang';
      });
      closePort();
    });
  }

  // Qog'oz bor test
  void testHasPaper() {
    logs.clear();
    addLog('✅ QOGOZ BOR - TEST\n');

    final ports = SerialPort.availablePorts;
    if (ports.isEmpty) {
      addLog('❌ Port topilmadi!');
      return;
    }

    final port = SerialPort(ports.first);
    final config = SerialPortConfig();
    config.baudRate = 9600;
    config.bits = 8;
    config.parity = SerialPortParity.none;
    config.stopBits = 1;
    config.setFlowControl(SerialPortFlowControl.none);
    port.config = config;

    if (!port.openReadWrite()) {
      addLog('❌ Port ochilmadi');
      port.dispose();
      return;
    }

    activePort = port;
    addLog('📤 Test matn yuborilmoqda...');
    
    final text = 'QOGOZ BOR TEST\nPrinter ishlayapti!\n\n';
    port.write(Uint8List.fromList(text.codeUnits));
    
    addLog('✅ Yuborildi');
    addLog('💡 Natija:');
    addLog('   ✅ Matn chiqsa = Qog\'oz BOR');
    addLog('   ❌ LED yonsa = Qog\'oz YO\'Q');

    Future.delayed(const Duration(seconds: 3), () {
      setState(() {
        paperStatus = 'Printerdan chiqishni kuting';
        printerStatus = 'Test bajarilmoqda';
      });
      closePort();
    });
  }

  void closePort() {
    try {
      activePort?.close();
      activePort?.dispose();
    } catch (e) {
      addLog('⚠️ Port yopishda xatolik: $e');
    }
    activePort = null;
  }

  @override
  void dispose() {
    stopMonitoring();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Qog\'oz Status Tekshirish'),
        backgroundColor: Colors.deepPurple,
      ),
      body: Column(
        children: [
          // Status Display
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [Colors.deepPurple, Colors.purple],
              ),
            ),
            child: Column(
              children: [
                const Text(
                  '📄 QOG\'OZ STATUS',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  paperStatus,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 10),
                Text(
                  printerStatus,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),

          // Buttons
          Padding(
            padding: const EdgeInsets.all(15),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: startMonitoring,
                        icon: const Icon(Icons.play_arrow),
                        label: const Text('START'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: stopMonitoring,
                        icon: const Icon(Icons.stop),
                        label: const Text('STOP'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          padding: const EdgeInsets.symmetric(vertical: 15),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    onPressed: physicalTest,
                    icon: const Icon(Icons.science),
                    label: const Text('PHYSICAL TEST (Ko\'rsatma)'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.orange,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: ElevatedButton(
                        onPressed: testNoPaper,
                        child: const Text('QOGOZ YOQ\nTEST'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red[700],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: testHasPaper,
                        child: const Text('QOGOZ BOR\nTEST'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green[700],
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),

          // Logs
          Expanded(
            child: Container(
              color: Colors.black,
              child: ListView.builder(
                padding: const EdgeInsets.all(10),
                itemCount: logs.length,
                itemBuilder: (context, index) {
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 1),
                    child: Text(
                      logs[index],
                      style: const TextStyle(
                        color: Colors.greenAccent,
                        fontFamily: 'monospace',
                        fontSize: 11,
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}