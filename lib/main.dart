import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart'; // ✅ make sure this file exists

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // ✅ Initialize Firebase only once
  try {
    if (Firebase.apps.isEmpty) {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.android,
      );
    } else {
      Firebase.app(); // Use existing instance
    }
  } catch (e) {
    print('⚠️ Firebase init error: $e');
  }

  runApp(const SmartBinApp());
}


class SmartBinApp extends StatelessWidget {
  const SmartBinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Bin',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorSchemeSeed: Colors.green,
        useMaterial3: true,
      ),
      home: const SmartBinHome(),
    );
  }
}

class SmartBinHome extends StatefulWidget {
  const SmartBinHome({super.key});

  @override
  State<SmartBinHome> createState() => _SmartBinHomeState();
}

class _SmartBinHomeState extends State<SmartBinHome> {
  final DatabaseReference _dbRef = FirebaseDatabase.instance.ref('bin');

  int distance = 0;
  int fillLevel = 0;
  int mq2Value = 0;
  bool smokeDetected = false;
  String status = "Normal";

  @override
  void initState() {
    super.initState();

    // ✅ Listen to live Firebase updates
    _dbRef.onValue.listen((DatabaseEvent event) {
      print("🔥 Firebase data: ${event.snapshot.value}");

      final data = event.snapshot.value as Map?;
      if (data != null) {
        setState(() {
          distance = data['distance'] ?? 0;
          fillLevel = data['fillLevel'] ?? 0;
          mq2Value = data['mq2Value'] ?? 0;
          smokeDetected = data['smokeDetected'] ?? false;
          status = data['status'] ?? "Normal";
        });
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    int litLeds = (fillLevel / 20).ceil();
    bool isFull = fillLevel >= 80;

    return Scaffold(
      appBar: AppBar(
        title: const Text("Smart Bin Dashboard"),
        centerTitle: true,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                "Smart Dustbin Live Monitor",
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 30),

              // LED Display
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(5, (index) {
                  bool isOn = index < litLeds;
                  Color ledColor;
                  if (isFull) {
                    ledColor = Colors.red;
                  } else if (fillLevel >= 40 && fillLevel < 80) {
                    ledColor = Colors.orange;
                  } else {
                    ledColor = Colors.green;
                  }
                  return Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                    child: Container(
                      width: 35,
                      height: 35,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: isOn ? ledColor : Colors.grey.shade300,
                        boxShadow: isOn
                            ? [
                                BoxShadow(
                                  color: ledColor.withOpacity(0.6),
                                  blurRadius: 10,
                                  spreadRadius: 3,
                                ),
                              ]
                            : [],
                      ),
                    ),
                  );
                }),
              ),

              const SizedBox(height: 40),

              // Sensor Data
              Text("Distance: $distance cm",
                  style: const TextStyle(fontSize: 18)),
              Text("Fill Level: $fillLevel%",
                  style: const TextStyle(fontSize: 18)),
              Text("Space Left: ${100 - fillLevel}%",
                  style: const TextStyle(fontSize: 18)),
              Text("MQ2 Value: $mq2Value",
                  style: const TextStyle(fontSize: 18)),

              const SizedBox(height: 40),

              // Smoke Alert
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    smokeDetected ? Icons.warning : Icons.cloud_done,
                    color: smokeDetected ? Colors.red : Colors.green,
                    size: 30,
                  ),
                  const SizedBox(width: 10),
                  Text(
                    smokeDetected ? "Smoke Detected!" : "No Smoke Detected",
                    style: TextStyle(
                      color: smokeDetected ? Colors.red : Colors.green,
                      fontWeight: FontWeight.bold,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 40),

              // Status Display
              Text(
                "Status: $status",
                style: TextStyle(
                  color: isFull ? Colors.red : Colors.green,
                  fontWeight: FontWeight.bold,
                  fontSize: 20,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
