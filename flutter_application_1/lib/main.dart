import 'package:flutter/material.dart';
import 'dart:async';
import 'package:image_picker/image_picker.dart';
import 'dart:io';

void main() {
  runApp(CabinCheckApp());
}

class CabinCheckApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'CabinCheck',
      theme: ThemeData(
        primaryColor: const Color.fromARGB(255, 60, 68, 128),
      ),
      home: LoginPage(state: AppState()),
    );
  }
}

// ---------------- Safe async helper ----------------
void safeAsync(Future<void> future) {
  future.catchError((e) {
    print("Async error ignored: $e");
  });
}

// ---------------- Shared State ----------------
class AppState extends ChangeNotifier {
  String facultyStatus = "🟡 Expected in Cabin"; // current statu
  String lastUpdated = ""; // timestamp
  bool emergency = false; // emergency override
  String cabinInfo = "Block B – 2nd Floor – Cabin 214";
  String lastStudentRequest = "";
  String predictedTime = "3:00 – 4:00 PM (Past 15 days)";
  Timer? autoResetTimer;
  Map<String, String> timetable = {
    "Monday": "10:00 – 11:00",
    "Tuesday": "11:00 – 12:00",
    "Wednesday": "09:00 – 10:00",
    "Thursday": "14:00 – 15:00",
    "Friday": "10:00 – 11:00"
  };
  String facultyMessage = ""; // messages from faculty
  List<DateTime> pastStatuses = []; // track past 15 days status
  String? timetableImagePath; // path to uploaded timetable image

  // Faculty updates status manually
  void updateStatus(String status) {
    facultyStatus = status;
    lastUpdated =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
    emergency = false; // reset emergency if it was on

    // Record timestamp for past 15 days log
    pastStatuses.add(DateTime.now());
    pastStatuses = pastStatuses
        .where((d) => d.isAfter(DateTime.now().subtract(Duration(days: 15))))
        .toList();

    // Update predicted time
    _updatePredictedTime();

    notifyListeners();
  }

  // Emergency override
  void setEmergency() {
    facultyStatus = "🚫 Unavailable (Emergency)";
    lastUpdated =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
    emergency = true;
    notifyListeners();
  }

  // Auto reset to "Expected in Cabin" based on timetable (simulated)
  Future<void> scheduleAutoReset(Duration duration) async {
    autoResetTimer?.cancel();
    autoResetTimer = Timer(duration, () {
      if (!emergency) {
        facultyStatus = "🟡 Expected in Cabin";
        lastUpdated =
            "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
        notifyListeners();
      }
    });
  }

  // Student sends availability request
  void studentRequest() {
    lastStudentRequest =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
    notifyListeners();
  }

  // Faculty responds with expected return time
  void respondWithReturnTime(String time) {
    facultyStatus = "🔴 Not Available";
    lastUpdated =
        "${DateTime.now().hour.toString().padLeft(2, '0')}:${DateTime.now().minute.toString().padLeft(2, '0')}";
    predictedTime = time;
    notifyListeners();
  }

  // Update faculty profile
  void updateProfile({Map<String, String>? newTimetable, String? cabin, String? message}) {
    if (newTimetable != null) timetable = newTimetable;
    if (cabin != null) cabinInfo = cabin;
    if (message != null) facultyMessage = message;
    notifyListeners();
  }

  // Update timetable image path
  void updateTimetableImage(String? imagePath) {
    timetableImagePath = imagePath;
    notifyListeners();
  }

  // Calculate predicted time based on past 15 days
  void _updatePredictedTime() {
    if (pastStatuses.isEmpty) {
      predictedTime = "No data yet";
      return;
    }

    Map<int, int> hourCount = {};
    for (var dt in pastStatuses) {
      hourCount[dt.hour] = (hourCount[dt.hour] ?? 0) + 1;
    }

    int mostCommonHour =
        hourCount.entries.reduce((a, b) => a.value > b.value ? a : b).key;

    predictedTime = "${mostCommonHour}:00 – ${mostCommonHour + 1}:00 (Past 15 days)";
  }
  
  void saveLoginInfo({required String role, required String email, required String phone, required String id}) {}
}

class LoginPage extends StatefulWidget {
  final AppState state;
  LoginPage({required this.state});
  @override
  _LoginPageState createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  String role = "Faculty";
  final _formKey = GlobalKey<FormState>();
  final TextEditingController emailController = TextEditingController();
  final TextEditingController phoneController = TextEditingController();
  final TextEditingController idController = TextEditingController();

  @override
  void dispose() {
    emailController.dispose();
    phoneController.dispose();
    idController.dispose();
    super.dispose();
  }

  Widget _buildInputField(
      {required String label,
      required TextEditingController controller,
      TextInputType keyboardType = TextInputType.text}) {
    return TextFormField(
      controller: controller,
      keyboardType: keyboardType,
      validator: (v) {
        if (v == null || v.trim().isEmpty) return "Required";
        if (label == "Email" && !v.contains('@')) return "Invalid email";
        if (label == "Phone" && v.trim().length < 7) return "Invalid phone";
        return null;
      },
      decoration: InputDecoration(
          labelText: label,
          border: OutlineInputBorder(),
          contentPadding: EdgeInsets.symmetric(horizontal: 12, vertical: 14)),
    );
  }

  void _attemptLogin() {
    if (!_formKey.currentState!.validate()) return;
    widget.state.saveLoginInfo(
        role: role,
        email: emailController.text.trim(),
        phone: phoneController.text.trim(),
        id: idController.text.trim());
    if (role == "Faculty") {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => FacultyDashboard(state: widget.state)));
    } else {
      Navigator.push(context,
          MaterialPageRoute(builder: (_) => StudentDashboard(state: widget.state)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final maxWidth = mq.size.width > 800 ? 600.0 : mq.size.width * 0.95;
    return Scaffold(
      appBar: AppBar(title: Text("CabinCheck Login")),
      body: Center(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(16),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: maxWidth),
            child: Card(
              elevation: 6,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: Padding(
                padding: EdgeInsets.all(18),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text("Welcome to CabinCheck",
                          style: TextStyle(
                              fontSize: 22, fontWeight: FontWeight.bold, color: Colors.indigo)),
                      SizedBox(height: 8),
                      Text(
                        "Select role and enter basic details to continue",
                        style: TextStyle(color: Colors.grey[700]),
                      ),
                      SizedBox(height: 16),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          ChoiceChip(
                            label: Text("Faculty"),
                            selected: role == "Faculty",
                            onSelected: (s) => setState(() => role = "Faculty"),
                          ),
                          SizedBox(width: 10),
                          ChoiceChip(
                            label: Text("Student"),
                            selected: role == "Student",
                            onSelected: (s) => setState(() => role = "Student"),
                          ),
                        ],
                      ),
                      SizedBox(height: 16),
                      _buildInputField(label: "Email", controller: emailController, keyboardType: TextInputType.emailAddress),
                      SizedBox(height: 12),
                      _buildInputField(label: "Phone", controller: phoneController, keyboardType: TextInputType.phone),
                      SizedBox(height: 12),
                      _buildInputField(
                          label: role == "Faculty" ? "Faculty ID" : "Student ID",
                          controller: idController),
                      SizedBox(height: 16),
                      ElevatedButton(
                        style: ElevatedButton.styleFrom(padding: EdgeInsets.symmetric(vertical: 14)),
                        onPressed: _attemptLogin,
                        child: Text("Login as $role", style: TextStyle(fontSize: 16)),
                      ),
                      SizedBox(height: 12),
                      TextButton(
                        onPressed: () {
                          // quick demo fill
                          setState(() {
                            if (role == "Faculty") {
                              emailController.text = "prof@example.com";
                              phoneController.text = "9999999999";
                              idController.text = "FAC123";
                            } else {
                              emailController.text = "student@example.com";
                              phoneController.text = "8888888888";
                              idController.text = "STU456";
                            }
                          });
                        },
                        child: Text("Fill demo data"),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

// ---------------- Faculty Dashboard ----------------
class FacultyDashboard extends StatefulWidget {
  final AppState state;
  FacultyDashboard({required this.state});
  @override
  _FacultyDashboardState createState() => _FacultyDashboardState();
}

class _FacultyDashboardState extends State<FacultyDashboard>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _fadeAnimation;
  final TextEditingController cabinController = TextEditingController();
  final TextEditingController messageController = TextEditingController();
  XFile? timetableImage;

  @override
  void initState() {
    super.initState();
    _controller =
        AnimationController(vsync: this, duration: Duration(seconds: 1));
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(_controller);
    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    cabinController.dispose();
    messageController.dispose();
    super.dispose();
  }

  // Pick timetable image (Web compatible)
  Future<void> pickTimetableImage() async {
    try {
      final ImagePicker picker = ImagePicker();
      final XFile? picked = await picker.pickImage(source: ImageSource.gallery);
      if (picked != null) {
        widget.state.updateTimetableImage(picked.path);
        setState(() {
          timetableImage = picked;
        });
      }
    } catch (e) {
      print("Image pick error ignored: $e");
    }
  }

  Widget buildTimetableTable() {
    return DataTable(
      columns: const [
        DataColumn(
            label: Text("Day", style: TextStyle(fontWeight: FontWeight.bold))),
        DataColumn(
            label: Text("Time", style: TextStyle(fontWeight: FontWeight.bold))),
      ],
      rows: widget.state.timetable.entries
          .map(
            (e) => DataRow(cells: [
              DataCell(Text(e.key)),
              DataCell(Text(e.value)),
            ]),
          )
          .toList(),
    );
  }

  // ---------- NEW: Past 15 Days Visual ----------
  Widget buildPast15DaysActivity() {
    if (widget.state.pastStatuses.isEmpty) {
      return Text("No activity in past 15 days.");
    }

    Map<String, int> dayCount = {};
    for (var dt in widget.state.pastStatuses) {
      String day = "${dt.month}/${dt.day}";
      dayCount[day] = (dayCount[day] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text("Past 15 Days Activity",
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        SizedBox(height: 10),
        Column(
          children: dayCount.entries.map((e) {
            return Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  SizedBox(width: 60, child: Text(e.key)),
                  SizedBox(width: 10),
                  Expanded(
                    child: LinearProgressIndicator(
                      value: (e.value / 10).clamp(0.0, 1.0),
                      backgroundColor: Colors.grey[300],
                      color: const Color.fromARGB(255, 191, 195, 214),
                      minHeight: 14,
                    ),
                  ),
                  SizedBox(width: 10),
                  Text("${e.value} updates"),
                ],
              ),
            );
          }).toList(),
        ),
        SizedBox(height: 10),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text("Faculty Dashboard"),
        backgroundColor: const Color.fromARGB(255, 58, 90, 67),
      ),
      body: AnimatedBuilder(
        animation: widget.state,
        builder: (context, _) {
          return FadeTransition(
            opacity: _fadeAnimation,
            child: SingleChildScrollView(
              padding: EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text("Profile & Timetable",
                      style:
                          TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Card(
                    elevation: 5,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    color: Colors.orange[50],
                    child: Padding(
                      padding: EdgeInsets.all(15),
                      child: Column(
                        children: [
                          TextField(
                            controller: cabinController,
                            decoration: InputDecoration(labelText: "Cabin/Floor Info"),
                          ),
                          SizedBox(height: 10),
                          TextField(
                            controller: messageController,
                            decoration: InputDecoration(labelText: "Message to Students"),
                          ),
                          SizedBox(height: 10),
                          ElevatedButton.icon(
                            icon: Icon(Icons.send),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.deepOrange,
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10))),
                            onPressed: () {
                              widget.state.updateProfile(
                                  cabin: cabinController.text.isNotEmpty
                                      ? cabinController.text
                                      : null,
                                  message: messageController.text.isNotEmpty
                                      ? messageController.text
                                      : null);
                              cabinController.clear();
                              messageController.clear();
                            },
                            label: Text("Update Profile / Send Message"),
                          ),
                          SizedBox(height: 10),
                          buildTimetableTable(),
                          SizedBox(height: 10),
                          buildPast15DaysActivity(), // <-- NEW FEATURE
                          ElevatedButton.icon(
                            icon: Icon(Icons.upload_file),
                            style: ElevatedButton.styleFrom(
                                backgroundColor: const Color.fromARGB(255, 154, 85, 146),
                                shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(10))),
                            onPressed: () {
                              safeAsync(pickTimetableImage());
                            },
                            label: Text("Upload Timetable Image"),
                          ),
                          if (widget.state.timetableImagePath != null)
                            Padding(
                              padding: const EdgeInsets.only(top: 10),
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(8),
                                child: Image.file(
                                  File(widget.state.timetableImagePath!),
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  Text("Update Status",
                      style:
                          TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    children: [
                      ElevatedButton.icon(
                        icon: Icon(Icons.check_circle),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.green.shade600),
                        onPressed: () =>
                            widget.state.updateStatus("🟢 In Cabin"),
                        label: Text("In Cabin"),
                      ),
                      ElevatedButton.icon(
                        icon: Icon(Icons.work),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber.shade700),
                        onPressed: () =>
                            widget.state.updateStatus("🟡 Busy/Meeting"),
                        label: Text("Busy/Meeting"),
                      ),
                      ElevatedButton.icon(
                        icon: Icon(Icons.block),
                        style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red.shade400),
                        onPressed: () =>
                            widget.state.updateStatus("🔴 Not Available"),
                        label: Text("Not Available"),
                      ),
                      ElevatedButton.icon(
                        icon: Icon(Icons.warning),
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
                        onPressed: () => widget.state.setEmergency(),
                        label: Text("Emergency"),
                      ),
                    ],
                  ),
                  SizedBox(height: 20),
                  Card(
                    color: Colors.white,
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text("Current Status: ${widget.state.facultyStatus}",
                              style: TextStyle(
                                  fontSize: 18, color: const Color.fromARGB(255, 216, 214, 219))),
                          SizedBox(height: 10),
                          Text("Cabin Info: ${widget.state.cabinInfo}",
                              style: TextStyle(fontSize: 16)),
                          SizedBox(height: 10),
                          Text("Predicted Availability: ${widget.state.predictedTime}",
                              style: TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.green[700])),
                        ],
                      ),
                    ),
                  ),
                  SizedBox(height: 20),
                  // -------- STUDENT REQUEST SECTION --------
if (widget.state.lastStudentRequest.isNotEmpty)
  Card(
    color: Colors.orange[100],
    elevation: 4,
    shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12)),
    child: Padding(
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "📩 Student Request",
            style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: Colors.black),
          ),
          SizedBox(height: 8),
          Text(
            "Requested at: ${widget.state.lastStudentRequest}",
            style: TextStyle(fontSize: 16, color: Colors.black),
          ),
          SizedBox(height: 12),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.lightBlue[300],
              foregroundColor: Colors.black,
            ),
            onPressed: () {
              widget.state.respondWithReturnTime(
                  "Will be available shortly");
            },
            child: Text("Respond to Student"),
          )
        ],
      ),
    ),
  ),

SizedBox(height: 20),
                  if (widget.state.facultyMessage.isNotEmpty)
                    Card(
                      color: Colors.lightBlue[50],
                      child: Padding(
                        padding: EdgeInsets.all(10),
                        child: Text(
                            "Message to Students: ${widget.state.facultyMessage}",
                            style: TextStyle(fontSize: 16)),
                      ),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

// ---------------- Student Dashboard ----------------
class StudentDashboard extends StatelessWidget {
  final AppState state;
  XFile? timetableImage;

  StudentDashboard({required this.state});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text("Student Dashboard"), backgroundColor: const Color.fromARGB(255, 130, 135, 167)),
      body: AnimatedBuilder(
        animation: state,
        builder: (context, _) {
          return SingleChildScrollView(
            padding: EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text("Faculty Status:", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                SizedBox(height: 10),
                Card(
                  color: Colors.white,
                  elevation: 4,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  child: Padding(
                    padding: EdgeInsets.all(15),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(state.facultyStatus,
                            style: TextStyle(fontSize: 18, color: Colors.deepPurple)),
                        SizedBox(height: 5),
                        if (state.lastUpdated.isNotEmpty)
                          Text("Updated at: ${state.lastUpdated}",
                              style: TextStyle(fontSize: 16, color: Colors.grey)),
                        SizedBox(height: 5),
                        if (!state.emergency)
                          Text("Predicted Availability: ${state.predictedTime}",
                              style: TextStyle(fontSize: 16, color: Colors.green[700])),
                        SizedBox(height: 10),
                        Text("Cabin Info: ${state.cabinInfo}", style: TextStyle(fontSize: 16)),
                        SizedBox(height: 10),
                        if (state.facultyMessage.isNotEmpty)
                          Card(
                            color: Colors.yellow[50],
                            child: Padding(
                              padding: EdgeInsets.all(10),
                              child: Text("Message from Faculty: ${state.facultyMessage}",
                                  style: TextStyle(fontSize: 16)),
                            ),
                          ),
                        SizedBox(height: 10),
                        ElevatedButton(
                            style: ElevatedButton.styleFrom(backgroundColor: Colors.indigo.shade400),
                            onPressed: () => state.studentRequest(),
                            child: Text("Check Availability (Send Request)")),
                        SizedBox(height: 10),
                        Text("Faculty Timetable:",
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                        SizedBox(height: 10),
                        DataTable(
                          columns: const [
                            DataColumn(
                                label: Text("Day",
                                    style: TextStyle(fontWeight: FontWeight.bold))),
                            DataColumn(
                                label: Text("Time",
                                    style: TextStyle(fontWeight: FontWeight.bold))),
                          ],
                          rows: state.timetable.entries
                              .map(
                                (e) => DataRow(cells: [
                                  DataCell(Text(e.key)),
                                  DataCell(Text(e.value)),
                                ]),
                              )
                              .toList(),
                        )
                      ],
                    ),
                  ),
                )
              ],
            ),
          );
        },
      ),
    );
  }
}