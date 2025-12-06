import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
  } catch (e) {
    print("Firebase already initialized → using existing instance.");
  }

  runApp(const SmartDustbinApp());
}




class SmartDustbinApp extends StatelessWidget {
  const SmartDustbinApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Smart Dustbin (Live Monitor)',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.grey.shade100,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.green),
      ),
      home: const DashboardScreen(),
    );
  }
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen>
    with SingleTickerProviderStateMixin {
  final DatabaseReference _dbRef =
      FirebaseDatabase.instance.ref("bin"); // SAME PATH AS ESP32

  double fillLevel = 0;
  double distance = 0;
  int smokeValue = 0;
  String buzzer = "Off";
  String status = "Idle";

  late AnimationController _animationController;
  late Animation<double> _fillAnimation;

  @override
  void initState() {
    super.initState();

    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fillAnimation =
        Tween<double>(begin: 0, end: 0).animate(_animationController);

    /// REAL-TIME FIREBASE LISTENER
    _dbRef.onValue.listen((DatabaseEvent event) {
      if (event.snapshot.value == null) return;

      final data = Map<String, dynamic>.from(event.snapshot.value as Map);

      setState(() {
        distance = (data["distance"] ?? 0).toDouble();
        fillLevel = (data["fillPercent"] ?? 0).toDouble();
        smokeValue = data["smokeValue"] ?? 0;
        buzzer = data["buzzer"] ?? "Off";
        status = data["status"] ?? "Idle";

        // Animate fill
        _fillAnimation = Tween<double>(
          begin: _fillAnimation.value,
          end: fillLevel,
        ).animate(CurvedAnimation(
          parent: _animationController,
          curve: Curves.easeInOut,
        ));

        _animationController.forward(from: 0);
      });

      debugPrint("🔥 Firebase Data → distance=$distance, fill=$fillLevel smoke=$smokeValue");
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  // FILL COLOR
  Color _getFillColor(double percent) {
    if (percent >= 90) return Colors.red;
    if (percent >= 60) return Colors.orange;
    return Colors.green;
  }

  // SMOKE COLOR
  Color _getSmokeColor() {
    return smokeValue > 3500 ? Colors.red : Colors.grey;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(" Smart Dustbin (Live)",
            style: TextStyle(fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.green,
        foregroundColor: Colors.white,
      ),

      body: AnimatedBuilder(
        animation: _animationController,
        builder: (context, _) {
          final currentFill = _fillAnimation.value.clamp(0.0, 100.0);
          final fillPercent = (currentFill / 100).clamp(0.0, 1.0);
          final fillColor = _getFillColor(currentFill);

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                _buildStatusCard(),
                const SizedBox(height: 20),
                _buildAnimatedBin(fillPercent, fillColor),
                const SizedBox(height: 20),
                _buildSmokeCard(),
                const SizedBox(height: 20),
                _buildInfoCard(),
              ],
            ),
          );
        },
      ),
    );
  }

  // STATUS CARD (OPEN / LOCKED)
  Widget _buildStatusCard() {
    final isLocked = status.contains("Locked");
    final color = isLocked ? Colors.red : Colors.green;
    final icon = isLocked ? Icons.lock_outline : Icons.lock_open_rounded;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: color, size: 50),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Bin Status",
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(
                  status,
                  style: TextStyle(
                      fontSize: 16, color: color, fontWeight: FontWeight.w500),
                ),
              ],
            )
          ],
        ),
      ),
    );
  }

  // ANIMATED FILL LEVEL DISPLAY
  Widget _buildAnimatedBin(double fillPercent, Color fillColor) {
    return Card(
      elevation: 5,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        height: 250,
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.bottomCenter,
          children: [
            // Bin border
            Container(
              decoration: BoxDecoration(
                border: Border.all(color: Colors.grey.shade400, width: 2),
                borderRadius: BorderRadius.circular(16),
              ),
            ),

            // Fill animation
            FractionallySizedBox(
              heightFactor: fillPercent,
              widthFactor: 1,
              alignment: Alignment.bottomCenter,
              child: Container(
                decoration: BoxDecoration(
                  color: fillColor,
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
            ),

            // Fill Text
            Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text("${fillLevel.toStringAsFixed(1)}%",
                      style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.bold,
                          color: Colors.white)),
                  const SizedBox(height: 8),
                  Text(
                    fillLevel >= 90
                        ? "Bin Full"
                        : fillLevel >= 50
                            ? "Half Full"
                            : "Filling...",
                    style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                        color: Colors.white),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // SMOKE CARD — ALERT WHEN >3500
  Widget _buildSmokeCard() {
    final isSmoke = smokeValue > 3500;
    final color = isSmoke ? Colors.red : Colors.grey.shade600;
    final icon =
        isSmoke ? Icons.warning_amber_rounded : Icons.cloud_off_rounded;
    final text =
        isSmoke ? "⚠️ Smoke Detected!" : "No Smoke Detected";

    return Card(
      elevation: 4,
      color: isSmoke ? Colors.red.shade100 : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Row(
          children: [
            Icon(icon, color: color, size: 50),
            const SizedBox(width: 20),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text("Smoke Sensor",
                    style:
                        TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                Text(text,
                    style: TextStyle(
                        fontSize: 16, color: color, fontWeight: FontWeight.w600)),
                Text("Value: $smokeValue",
                    style: const TextStyle(fontSize: 14, color: Colors.black54)),
              ],
            )
          ],
        ),
      ),
    );
  }

  // EXTRA INFO CARD
  Widget _buildInfoCard() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text("Sensor Data (Live)",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 10),

            _buildInfoRow("Distance", "${distance.toStringAsFixed(1)} cm"),
            _buildInfoRow("Fill Level", "${fillLevel.toStringAsFixed(1)}%"),
            _buildInfoRow("Smoke Value", smokeValue.toString()),
            _buildInfoRow("Buzzer", buzzer),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: const TextStyle(fontSize: 16, color: Colors.black54)),
          Text(value,
              style: const TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w500)),
        ],
      ),
    );
  }
}
