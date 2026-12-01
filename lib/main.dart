import 'dart:async';
import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

bool isSupabaseConfigured = false;

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  const supabaseUrl = 'YOUR_SUPABASE_URL';
  const supabaseAnonKey = 'YOUR_SUPABASE_ANON_KEY';

  if (supabaseUrl != 'YOUR_SUPABASE_URL' && supabaseUrl.isNotEmpty) {
    try {
      await Supabase.initialize(
        url: supabaseUrl,
        anonKey: supabaseAnonKey,
      );
      isSupabaseConfigured = true;
    } catch (e) {
      debugPrint('Supabase initialization fallback: $e');
    }
  }
  runApp(const FocusFlowApp());
}

// Data Models
class TaskModel {
  final String id;
  final String title;
  final bool isDone;

  TaskModel({
    required this.id,
    required this.title,
    required this.isDone,
  });

  TaskModel copyWith({String? id, String? title, bool? isDone}) {
    return TaskModel(
      id: id ?? this.id,
      title: title ?? this.title,
      isDone: isDone ?? this.isDone,
    );
  }

  factory TaskModel.fromJson(Map<String, dynamic> json) {
    return TaskModel(
      id: json['id']?.toString() ?? UniqueKey().toString(),
      title: json['title']?.toString() ?? '',
      isDone: json['is_done'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'title': title,
      'is_done': isDone,
    };
  }
}

class SeatModel {
  final String seatNo;
  final bool isBooked;

  SeatModel({
    required this.seatNo,
    required this.isBooked,
  });

  SeatModel copyWith({String? seatNo, bool? isBooked}) {
    return SeatModel(
      seatNo: seatNo ?? this.seatNo,
      isBooked: isBooked ?? this.isBooked,
    );
  }

  factory SeatModel.fromJson(Map<String, dynamic> json) {
    return SeatModel(
      seatNo: json['seat_no']?.toString() ?? 'Seat',
      isBooked: json['is_booked'] == true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'seat_no': seatNo,
      'is_booked': isBooked,
    };
  }
}

class FocusFlowApp extends StatelessWidget {
  const FocusFlowApp({super.key});

  @override
  Widget build(BuildContext context) {
    const obsidianBg = Color(0xFF0A0A0F);
    const electricIndigo = Color(0xFF6366F1);

    return MaterialApp(
      title: 'FocusFlow AI',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: obsidianBg,
        colorScheme: const ColorScheme.dark(
          primary: electricIndigo,
          surface: Color(0xFF13131F),
        ),
      ),
      home: const FocusFlowHomePage(),
    );
  }
}

class FocusFlowHomePage extends StatefulWidget {
  const FocusFlowHomePage({super.key});

  @override
  State<FocusFlowHomePage> createState() => _FocusFlowHomePageState();
}

class _FocusFlowHomePageState extends State<FocusFlowHomePage> {
  // Timer State
  static const int _defaultTimerSeconds = 25 * 60; // 25 minutes
  int _totalTimerDuration = _defaultTimerSeconds;
  int _secondsRemaining = _defaultTimerSeconds;
  Timer? _timer;
  bool _isTimerRunning = false;
  String _activePreset = 'focus'; // 'focus', 'shortBreak', 'longBreak'

  // Task State
  final TextEditingController _taskController = TextEditingController();
  List<TaskModel> _tasks = [
    TaskModel(id: '1', title: 'Design 2026 Dark Bento UI Grid', isDone: true),
    TaskModel(id: '2', title: 'Integrate Supabase tasks & seats API', isDone: true),
    TaskModel(id: '3', title: 'Optimize Pomodoro focus session', isDone: false),
    TaskModel(id: '4', title: 'Deploy FocusFlow AI Web application', isDone: false),
  ];

  // Seat Grid State
  List<SeatModel> _seats = [
    SeatModel(seatNo: 'A1', isBooked: true),
    SeatModel(seatNo: 'A2', isBooked: false),
    SeatModel(seatNo: 'A3', isBooked: false),
    SeatModel(seatNo: 'A4', isBooked: true),
    SeatModel(seatNo: 'B1', isBooked: false),
    SeatModel(seatNo: 'B2', isBooked: true),
    SeatModel(seatNo: 'B3', isBooked: false),
    SeatModel(seatNo: 'B4', isBooked: false),
    SeatModel(seatNo: 'C1', isBooked: false),
    SeatModel(seatNo: 'C2', isBooked: false),
    SeatModel(seatNo: 'C3', isBooked: true),
    SeatModel(seatNo: 'C4', isBooked: false),
  ];

  bool _isSyncing = false;

  @override
  void initState() {
    super.initState();
    _fetchTasks();
    _fetchSeats();
  }

  @override
  void dispose() {
    _timer?.cancel();
    _taskController.dispose();
    super.dispose();
  }

  // --- Supabase Async Logic ---
  Future<void> _fetchTasks() async {
    if (!isSupabaseConfigured) return;
    try {
      final response = await Supabase.instance.client
          .from('tasks')
          .select()
          .order('id', ascending: true);
      final list = (response as List)
          .map((e) => TaskModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty && mounted) {
        setState(() {
          _tasks = list;
        });
      }
    } catch (e) {
      debugPrint('Error fetching tasks from Supabase: $e');
    }
  }

  Future<void> _fetchSeats() async {
    if (!isSupabaseConfigured) return;
    try {
      final response = await Supabase.instance.client
          .from('seats')
          .select()
          .order('seat_no', ascending: true);
      final list = (response as List)
          .map((e) => SeatModel.fromJson(e as Map<String, dynamic>))
          .toList();
      if (list.isNotEmpty && mounted) {
        setState(() {
          _seats = list;
        });
      }
    } catch (e) {
      debugPrint('Error fetching seats from Supabase: $e');
    }
  }

  Future<void> _addTask() async {
    final title = _taskController.text.trim();
    if (title.isEmpty) return;
    _taskController.clear();

    final newTask = TaskModel(
      id: DateTime.now().millisecondsSinceEpoch.toString(),
      title: title,
      isDone: false,
    );

    setState(() {
      _tasks.add(newTask);
    });

    if (isSupabaseConfigured) {
      try {
        await Supabase.instance.client.from('tasks').insert(newTask.toJson());
      } catch (e) {
        debugPrint('Error inserting task into Supabase: $e');
      }
    }
  }

  Future<void> _toggleTask(String id) async {
    final index = _tasks.indexWhere((t) => t.id == id);
    if (index == -1) return;
    final updated = _tasks[index].copyWith(isDone: !_tasks[index].isDone);

    setState(() {
      _tasks[index] = updated;
    });

    if (isSupabaseConfigured) {
      try {
        await Supabase.instance.client
            .from('tasks')
            .update({'is_done': updated.isDone})
            .eq('id', id);
      } catch (e) {
        debugPrint('Error updating task in Supabase: $e');
      }
    }
  }

  Future<void> _deleteTask(String id) async {
    setState(() {
      _tasks.removeWhere((t) => t.id == id);
    });

    if (isSupabaseConfigured) {
      try {
        await Supabase.instance.client.from('tasks').delete().eq('id', id);
      } catch (e) {
        debugPrint('Error deleting task in Supabase: $e');
      }
    }
  }

  Future<void> _toggleSeat(String seatNo) async {
    final index = _seats.indexWhere((s) => s.seatNo == seatNo);
    if (index == -1) return;
    final updated = _seats[index].copyWith(isBooked: !_seats[index].isBooked);

    setState(() {
      _seats[index] = updated;
    });

    if (isSupabaseConfigured) {
      try {
        await Supabase.instance.client
            .from('seats')
            .upsert(updated.toJson());
      } catch (e) {
        debugPrint('Error updating seat in Supabase: $e');
      }
    }
  }

  Future<void> _syncCloud() async {
    setState(() {
      _isSyncing = true;
    });
    await Future.wait([
      _fetchTasks(),
      _fetchSeats(),
    ]);
    await Future.delayed(const Duration(milliseconds: 600));
    if (mounted) {
      setState(() {
        _isSyncing = false;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF13131F),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: const Color(0xFF6366F1).withOpacity(0.4)),
          ),
          content: Row(
            children: [
              const Icon(Icons.cloud_done, color: Color(0xFF10B981)),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  isSupabaseConfigured
                      ? 'Successfully synchronized with Supabase Cloud!'
                      : 'Cloud sync complete (Operating with safe offline fallback)',
                  style: const TextStyle(
                      color: Colors.white, fontWeight: FontWeight.w500),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  // --- Timer Controls ---
  void _startTimer() {
    if (_isTimerRunning) return;
    _timer = Timer.periodic(const Duration(seconds: 1), (t) {
      if (_secondsRemaining > 0) {
        setState(() {
          _secondsRemaining--;
        });
      } else {
        t.cancel();
        setState(() {
          _isTimerRunning = false;
        });
        _showTimerCompleteDialog();
      }
    });
    setState(() {
      _isTimerRunning = true;
    });
  }

  void _pauseTimer() {
    _timer?.cancel();
    setState(() {
      _isTimerRunning = false;
    });
  }

  void _resetTimer() {
    _timer?.cancel();
    setState(() {
      _isTimerRunning = false;
      _secondsRemaining = _totalTimerDuration;
    });
  }

  void _setTimerPreset(int seconds, String presetKey) {
    _timer?.cancel();
    setState(() {
      _totalTimerDuration = seconds;
      _secondsRemaining = seconds;
      _isTimerRunning = false;
      _activePreset = presetKey;
    });
  }

  void _showTimerCompleteDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF13131F),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: Colors.white.withOpacity(0.08)),
        ),
        title: const Row(
          children: [
            Icon(Icons.stars, color: Color(0xFF10B981)),
            SizedBox(width: 10),
            Text('Session Complete!', style: TextStyle(color: Colors.white)),
          ],
        ),
        content: const Text(
          'Great job staying focused! Take a short break to refresh your mind.',
          style: TextStyle(color: Color(0xFF9CA3AF)),
        ),
        actions: [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF6366F1),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Awesome', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  String _formatDuration(int seconds) {
    final mins = (seconds ~/ 60).toString().padLeft(2, '0');
    final secs = (seconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SelectionArea(
          child: Column(
            children: [
              _buildTopNavbar(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16.0,
                    vertical: 20.0,
                  ),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1200),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          _buildHeroSection(),
                          const SizedBox(height: 32),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final isDesktop = constraints.maxWidth > 750;
                              if (isDesktop) {
                                return _buildDesktopBentoGrid();
                              } else {
                                return _buildMobileBentoStack();
                              }
                            },
                          ),
                          const SizedBox(height: 40),
                          _buildFooter(),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Top Navbar ---
  Widget _buildTopNavbar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: const Color(0xFF0A0A0F),
        border: Border(
          bottom: BorderSide(
            color: Colors.white.withOpacity(0.08),
            width: 1,
          ),
        ),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 1200),
          child: Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 12,
            children: [
              // Logo
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF6366F1), Color(0xFF818CF8)],
                      ),
                      borderRadius: BorderRadius.circular(10),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF6366F1).withOpacity(0.4),
                          blurRadius: 12,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.auto_awesome,
                      color: Colors.white,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 12),
                  const Text(
                    'FocusFlow AI',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      letterSpacing: -0.5,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                    decoration: BoxDecoration(
                      color: const Color(0xFF6366F1).withOpacity(0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(
                        color: const Color(0xFF6366F1).withOpacity(0.3),
                      ),
                    ),
                    child: const Text(
                      'AI 2026',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF818CF8),
                      ),
                    ),
                  ),
                ],
              ),
              // Cloud Sync Button & Status
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: const Color(0xFF10B981).withOpacity(0.2),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: Color(0xFF10B981),
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          isSupabaseConfigured ? 'Cloud Live' : 'Demo Mode',
                          style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w500,
                            color: Color(0xFF10B981),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  ElevatedButton.icon(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF13131F),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(
                          horizontal: 14, vertical: 10),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                        side: BorderSide(
                          color: Colors.white.withOpacity(0.12),
                        ),
                      ),
                    ),
                    onPressed: _isSyncing ? null : _syncCloud,
                    icon: _isSyncing
                        ? const SizedBox(
                            width: 16,
                            height: 16,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Color(0xFF6366F1),
                            ),
                          )
                        : const Icon(Icons.sync,
                            size: 18, color: Color(0xFF6366F1)),
                    label: Text(
                      _isSyncing ? 'Syncing...' : 'Sync Cloud',
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // --- Hero Section ---
  Widget _buildHeroSection() {
    return Column(
      children: [
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.04),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.bolt, color: Color(0xFF6366F1), size: 16),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Next-Gen Workspace Productivity',
                  style: TextStyle(
                    fontSize: 12,
                    color: Color(0xFF9CA3AF),
                    fontWeight: FontWeight.w500,
                  ),
                  overflow: TextOverflow.ellipsis,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Organize Your Mind.\nMaster Your Workspace.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 34,
            fontWeight: FontWeight.w800,
            height: 1.15,
            letterSpacing: -1.0,
            color: Colors.white,
          ),
        ),
        const SizedBox(height: 12),
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 640),
          child: const Text(
            'Streamline your productivity with real-time AI focus management, smart task tracking, and live workspace seat availability.',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              height: 1.5,
              color: Color(0xFF9CA3AF),
            ),
          ),
        ),
      ],
    );
  }

  // --- Desktop Bento Grid Layout ---
  Widget _buildDesktopBentoGrid() {
    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Left Column: Smart Focus Timer + Live Seat Booking Grid
            Expanded(
              flex: 6,
              child: Column(
                children: [
                  _buildTimerCard(),
                  const SizedBox(height: 20),
                  _buildSeatBookingCard(),
                ],
              ),
            ),
            const SizedBox(width: 20),
            // Right Column: Cloud Task Manager
            Expanded(
              flex: 5,
              child: _buildTaskManagerCard(),
            ),
          ],
        ),
      ],
    );
  }

  // --- Mobile Bento Stack Layout ---
  Widget _buildMobileBentoStack() {
    return Column(
      children: [
        _buildTimerCard(),
        const SizedBox(height: 20),
        _buildTaskManagerCard(),
        const SizedBox(height: 20),
        _buildSeatBookingCard(),
      ],
    );
  }

  // --- Card 1: Smart Focus Timer ---
  Widget _buildTimerCard() {
    final progress = _secondsRemaining / _totalTimerDuration;

    return _buildBentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.timer_outlined,
                      color: Color(0xFF6366F1), size: 22),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Smart Focus Timer',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _isTimerRunning
                      ? const Color(0xFF10B981).withOpacity(0.15)
                      : const Color(0xFF6366F1).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _isTimerRunning
                        ? const Color(0xFF10B981).withOpacity(0.3)
                        : const Color(0xFF6366F1).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  _isTimerRunning ? 'Active Focus' : 'Pomodoro',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: _isTimerRunning
                        ? const Color(0xFF10B981)
                        : const Color(0xFF6366F1),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Preset selector buttons
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 8,
            children: [
              _buildPresetPill('25m Focus', 'focus', 25 * 60),
              _buildPresetPill('5m Break', 'shortBreak', 5 * 60),
              _buildPresetPill('15m Break', 'longBreak', 15 * 60),
            ],
          ),
          const SizedBox(height: 24),
          // Circular progress timer ring
          Center(
            child: SizedBox(
              width: 170,
              height: 170,
              child: Stack(
                alignment: Alignment.center,
                children: [
                  SizedBox(
                    width: 170,
                    height: 170,
                    child: CircularProgressIndicator(
                      value: progress,
                      strokeWidth: 10,
                      backgroundColor: Colors.white.withOpacity(0.06),
                      valueColor: const AlwaysStoppedAnimation<Color>(
                        Color(0xFF6366F1),
                      ),
                    ),
                  ),
                  Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        _formatDuration(_secondsRemaining),
                        style: const TextStyle(
                          fontSize: 38,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -1.0,
                          color: Colors.white,
                          fontFeatures: [FontFeature.tabularFigures()],
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _isTimerRunning
                            ? 'STAY FOCUSED'
                            : (_secondsRemaining == 0
                                ? 'COMPLETED'
                                : 'PAUSED'),
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 1.2,
                          color: Colors.white.withOpacity(0.5),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          // Controls: Start/Pause + Reset
          Wrap(
            alignment: WrapAlignment.center,
            spacing: 12,
            runSpacing: 10,
            children: [
              ElevatedButton.icon(
                style: ElevatedButton.styleFrom(
                  backgroundColor: _isTimerRunning
                      ? const Color(0xFFEF4444)
                      : const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 24, vertical: 12),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  elevation: 6,
                  shadowColor: (_isTimerRunning
                          ? const Color(0xFFEF4444)
                          : const Color(0xFF6366F1))
                      .withOpacity(0.4),
                ),
                onPressed: _isTimerRunning ? _pauseTimer : _startTimer,
                icon: Icon(
                  _isTimerRunning ? Icons.pause : Icons.play_arrow,
                  size: 20,
                ),
                label: Text(
                  _isTimerRunning ? 'Pause' : 'Start Focus',
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                      horizontal: 18, vertical: 12),
                  side: BorderSide(color: Colors.white.withOpacity(0.12)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _resetTimer,
                icon: const Icon(Icons.refresh, size: 18),
                label: const Text(
                  'Reset',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPresetPill(String label, String key, int seconds) {
    final isSelected = _activePreset == key;
    return InkWell(
      onTap: () => _setTimerPreset(seconds, key),
      borderRadius: BorderRadius.circular(20),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        decoration: BoxDecoration(
          color: isSelected
              ? const Color(0xFF6366F1)
              : Colors.white.withOpacity(0.04),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: isSelected
                ? const Color(0xFF6366F1)
                : Colors.white.withOpacity(0.08),
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 12,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            color: isSelected ? Colors.white : const Color(0xFF9CA3AF),
          ),
        ),
      ),
    );
  }

  // --- Card 2: Cloud Task Manager ---
  Widget _buildTaskManagerCard() {
    final completedCount = _tasks.where((t) => t.isDone).length;
    final totalCount = _tasks.length;
    final completionRate =
        totalCount == 0 ? 0.0 : completedCount / totalCount;

    return _buildBentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.task_alt, color: Color(0xFF10B981), size: 22),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Cloud Task Manager',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF10B981).withOpacity(0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFF10B981).withOpacity(0.3),
                  ),
                ),
                child: Text(
                  '$completedCount / $totalCount Done',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF10B981),
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // Progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: completionRate,
              minHeight: 6,
              backgroundColor: Colors.white.withOpacity(0.06),
              valueColor: const AlwaysStoppedAnimation<Color>(
                Color(0xFF10B981),
              ),
            ),
          ),
          const SizedBox(height: 20),
          // Task Add Input Field
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _taskController,
                  style: const TextStyle(color: Colors.white, fontSize: 14),
                  decoration: InputDecoration(
                    hintText: 'Enter a new task...',
                    hintStyle: const TextStyle(color: Color(0xFF6B7280)),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.04),
                    contentPadding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 12,
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.white.withOpacity(0.08),
                      ),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide(
                        color: Colors.white.withOpacity(0.08),
                      ),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: const BorderSide(
                        color: Color(0xFF6366F1),
                      ),
                    ),
                  ),
                  onSubmitted: (_) => _addTask(),
                ),
              ),
              const SizedBox(width: 8),
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF6366F1),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: _addTask,
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.add, size: 18),
                    SizedBox(width: 4),
                    Text('Add', style: TextStyle(fontWeight: FontWeight.bold)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Task checklist
          _tasks.isEmpty
              ? Container(
                  padding: const EdgeInsets.all(24),
                  alignment: Alignment.center,
                  child: const Text(
                    'No tasks added yet. Create one above!',
                    style: TextStyle(color: Color(0xFF6B7280)),
                  ),
                )
              : ListView.separated(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: _tasks.length,
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 8),
                  itemBuilder: (context, index) {
                    final task = _tasks[index];
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: task.isDone
                            ? Colors.white.withOpacity(0.02)
                            : Colors.white.withOpacity(0.05),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: task.isDone
                              ? Colors.white.withOpacity(0.04)
                              : Colors.white.withOpacity(0.08),
                        ),
                      ),
                      child: Row(
                        children: [
                          Checkbox(
                            value: task.isDone,
                            activeColor: const Color(0xFF10B981),
                            checkColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(4),
                            ),
                            onChanged: (_) => _toggleTask(task.id),
                          ),
                          Expanded(
                            child: Text(
                              task.title,
                              style: TextStyle(
                                fontSize: 13,
                                color: task.isDone
                                    ? const Color(0xFF6B7280)
                                    : Colors.white,
                                decoration: task.isDone
                                    ? TextDecoration.lineThrough
                                    : TextDecoration.none,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              size: 18,
                              color: Color(0xFF6B7280),
                            ),
                            onPressed: () => _deleteTask(task.id),
                            tooltip: 'Delete Task',
                          ),
                        ],
                      ),
                    );
                  },
                ),
        ],
      ),
    );
  }

  // --- Card 3: Live Seat Booking Grid ---
  Widget _buildSeatBookingCard() {
    final availableSeats = _seats.where((s) => !s.isBooked).length;
    final bookedSeats = _seats.where((s) => s.isBooked).length;

    return _buildBentoContainer(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Card Header
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            runSpacing: 8,
            children: [
              const Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.event_seat_outlined,
                      color: Color(0xFF818CF8), size: 22),
                  SizedBox(width: 10),
                  Flexible(
                    child: Text(
                      'Live Seat Booking Grid',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                ],
              ),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  _buildLegendDot(
                    color: const Color(0xFF10B981),
                    label: '$availableSeats Available',
                  ),
                  const SizedBox(width: 12),
                  _buildLegendDot(
                    color: const Color(0xFFEF4444),
                    label: '$bookedSeats Booked',
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 20),
          // Interactive Seat Grid (Responsive 3, 4 or 6 columns)
          LayoutBuilder(
            builder: (context, constraints) {
              int crossAxisCount = 4;
              if (constraints.maxWidth > 500) {
                crossAxisCount = 6;
              } else if (constraints.maxWidth < 360) {
                crossAxisCount = 3;
              }
              return GridView.builder(
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: crossAxisCount,
                  crossAxisSpacing: 8,
                  mainAxisSpacing: 8,
                  childAspectRatio: 1.4,
                ),
                itemCount: _seats.length,
                itemBuilder: (context, index) {
                  final seat = _seats[index];
                  final isBooked = seat.isBooked;

                  return InkWell(
                    onTap: () => _toggleSeat(seat.seatNo),
                    borderRadius: BorderRadius.circular(10),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: isBooked
                            ? const Color(0xFFEF4444).withOpacity(0.12)
                            : const Color(0xFF10B981).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: isBooked
                              ? const Color(0xFFEF4444).withOpacity(0.4)
                              : const Color(0xFF10B981).withOpacity(0.4),
                          width: 1.2,
                        ),
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Padding(
                          padding: const EdgeInsets.all(4.0),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                Icons.event_seat,
                                size: 18,
                                color: isBooked
                                    ? const Color(0xFFEF4444)
                                    : const Color(0xFF10B981),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                seat.seatNo,
                                style: const TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                              Text(
                                isBooked ? 'Booked' : 'Available',
                                style: TextStyle(
                                  fontSize: 8,
                                  fontWeight: FontWeight.w600,
                                  color: isBooked
                                      ? const Color(0xFFEF4444)
                                      : const Color(0xFF10B981),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  );
                },
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildLegendDot({required Color color, required String label}) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(
            color: color,
            shape: BoxShape.circle,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF9CA3AF),
            fontWeight: FontWeight.w500,
          ),
        ),
      ],
    );
  }

  // --- Base Bento Card Container ---
  Widget _buildBentoContainer({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF13131F), // Dark Glass
        borderRadius: BorderRadius.circular(16), // 16px radius
        border: Border.all(
          color: Colors.white.withOpacity(0.08), // Subtle 1px white border
          width: 1,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.3),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: child,
    );
  }

  // --- Footer ---
  Widget _buildFooter() {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20.0),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 8,
        children: [
          const Text(
            '© 2026 FocusFlow AI Inc. All rights reserved.',
            style: TextStyle(fontSize: 12, color: Color(0xFF6B7280)),
          ),
          Text(
            'Powered by Supabase & Flutter Web',
            style: TextStyle(
              fontSize: 12,
              color: Colors.white.withOpacity(0.4),
            ),
          ),
        ],
      ),
    );
  }
}
