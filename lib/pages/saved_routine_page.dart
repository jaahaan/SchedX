import 'package:flutter/material.dart';
import 'package:schedx/utils/saved_routine_service.dart';

class SavedRoutinePage extends StatefulWidget {
  const SavedRoutinePage({super.key});

  @override
  State<SavedRoutinePage> createState() => _SavedRoutinePageState();
}

class _SavedRoutinePageState extends State<SavedRoutinePage> {
  final _service = SavedRoutineService.instance;

  List<SavedRoutine> _routines = [];
  bool _isLoading = true;
  bool _isDeleting = false;
  String? _error;
  int _loadRequest = 0;
  int _selectedTabIndex = 0;

  @override
  void initState() {
    super.initState();
    _service.changes.addListener(_onRoutinesChanged);
    _loadRoutines();
  }

  @override
  void dispose() {
    _service.changes.removeListener(_onRoutinesChanged);
    super.dispose();
  }

  void _onRoutinesChanged() {
    _loadRoutines();
  }

  Future<void> _loadRoutines() async {
    if (!mounted) return;

    final request = ++_loadRequest;

    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final routines = await _service.getSavedRoutines();

      if (!mounted || request != _loadRequest) return;

      setState(() {
        _routines = routines;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted || request != _loadRequest) return;

      setState(() {
        _isLoading = false;
        _error = 'Could not load saved routines.\n$error';
      });
    }
  }

  String _formatSavedAt(DateTime value) {
    final local = value.toLocal();
    final hour =
        local.hour == 0
            ? 12
            : local.hour > 12
            ? local.hour - 12
            : local.hour;
    final minute = local.minute.toString().padLeft(2, '0');
    final period = local.hour >= 12 ? 'PM' : 'AM';

    return '${local.day}/${local.month}/${local.year} • '
        '$hour:$minute $period';
  }

  Future<void> _openRoutine(SavedRoutine routine) async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => SavedRoutineDetailPage(routine: routine),
      ),
    );

    if (!mounted) return;
    await _loadRoutines();
  }

  Future<void> _deleteRoutine(SavedRoutine routine) async {
    if (_isDeleting) return;

    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            title: const Text('Delete saved routine?'),
            content: Text(
              '"${routine.title}" will be removed from this device.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.pop(dialogContext, true),
                style: TextButton.styleFrom(foregroundColor: Colors.red),
                child: const Text('Delete'),
              ),
            ],
          ),
    );

    if (confirmed != true || !mounted) return;

    setState(() => _isDeleting = true);

    try {
      await _service.deleteRoutine(routine.id);

      if (!mounted) return;

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text('Routine deleted')));

      // The service notifies this page automatically after the deletion.
    } catch (error) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not delete routine: $error')),
      );
    } finally {
      if (mounted) {
        setState(() => _isDeleting = false);
      }
    }
  }

  Widget _routineCard(SavedRoutine routine) {
    final isFaculty = routine.type.toLowerCase() == 'faculty';
    final isStudent = routine.type.toLowerCase() == 'student';
    final typeLabel =
        isFaculty
            ? 'Faculty routine'
            : isStudent
            ? 'Student routine'
            : 'Routine';

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: ListTile(
        contentPadding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        leading: CircleAvatar(
          backgroundColor: const Color.fromARGB(255, 114, 144, 158),
          foregroundColor: Colors.white,
          child: Icon(isFaculty ? Icons.person : Icons.school),
        ),
        title: Text(
          routine.title,
          style: const TextStyle(fontWeight: FontWeight.w600),
        ),
        subtitle: Text(
          'Saved: ${_formatSavedAt(routine.savedAt)}',
          style: TextStyle(fontSize: 13),
        ),
        onTap: () => _openRoutine(routine),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              tooltip: 'Delete routine',
              onPressed: _isDeleting ? null : () => _deleteRoutine(routine),
              icon: const Icon(Icons.delete_outline, color: Colors.red),
            ),
            const Icon(Icons.chevron_right),
          ],
        ),
      ),
    );
  }

  List<SavedRoutine> get _facultyRoutines =>
      _routines
          .where((routine) => routine.type.toLowerCase() == 'faculty')
          .toList();

  List<SavedRoutine> get _studentRoutines =>
      _routines
          .where((routine) => routine.type.toLowerCase() == 'student')
          .toList();

  Widget _emptyState({
    required IconData icon,
    required String title,
    required String message,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 60, horizontal: 20),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 70, color: Colors.blueGrey),
          const SizedBox(height: 16),
          Text(
            title,
            style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(message, textAlign: TextAlign.center),
        ],
      ),
    );
  }

  Widget _routineListView(
    List<SavedRoutine> routines, {
    required IconData emptyIcon,
    required String emptyTitle,
    required String emptyMessage,
  }) {
    return RefreshIndicator(
      onRefresh: _loadRoutines,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(12),
        children: [
          if (routines.isEmpty)
            _emptyState(
              icon: emptyIcon,
              title: emptyTitle,
              message: emptyMessage,
            )
          else
            ...routines.map(_routineCard),
        ],
      ),
    );
  }

  Widget _body() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline, size: 42),
              const SizedBox(height: 12),
              Text(_error!, textAlign: TextAlign.center),
              const SizedBox(height: 12),
              OutlinedButton(
                onPressed: _loadRoutines,
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      );
    }

    if (_selectedTabIndex == 0) {
      return _routineListView(
        _facultyRoutines,
        emptyIcon: Icons.person_outline,
        emptyTitle: 'No saved faculty routines',
        emptyMessage: 'Generate a faculty routine and tap Save.',
      );
    }

    return _routineListView(
      _studentRoutines,
      emptyIcon: Icons.school_outlined,
      emptyTitle: 'No saved student routines',
      emptyMessage: 'Generate a student routine and tap Save.',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Saved Routines'),
        backgroundColor: Colors.blueGrey,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            tooltip: 'Reload saved routines',
            onPressed: _isLoading ? null : _loadRoutines,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: _body(),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedTabIndex,
        onTap: (index) {
          setState(() {
            _selectedTabIndex = index;
          });
        },

        items: [
          BottomNavigationBarItem(
            icon: const Icon(Icons.person),
            label: 'Faculty (${_facultyRoutines.length})',
          ),
          BottomNavigationBarItem(
            icon: const Icon(Icons.school),
            label: 'Students (${_studentRoutines.length})',
          ),
        ],
      ),
    );
  }
}

/// Displays a saved timetable directly from local storage.
/// No Google Sheets request is needed.
class SavedRoutineDetailPage extends StatelessWidget {
  final SavedRoutine routine;

  const SavedRoutineDetailPage({super.key, required this.routine});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(routine.title), centerTitle: true),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(12),
          child: Center(
            child: Card(
              color: Colors.white,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      DataTable(
                        border: TableBorder.all(color: Colors.grey),
                        headingRowColor: WidgetStateProperty.all(
                          Colors.blueGrey,
                        ),
                        headingTextStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                        dataRowMinHeight: 80,
                        dataRowMaxHeight: double.infinity,
                        horizontalMargin: 12,
                        columnSpacing: 20,
                        columns:
                            routine.timetable
                                .map(
                                  (header) => DataColumn(
                                    label: Text(header, softWrap: true),
                                  ),
                                )
                                .toList(),
                        rows:
                            routine.routineList.entries.map((day) {
                              return DataRow(
                                cells: [
                                  DataCell(
                                    Text(
                                      day.key,
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                        color: Colors.blueGrey,
                                      ),
                                    ),
                                  ),
                                  for (
                                    int slot = 1;
                                    slot < routine.timetable.length;
                                    slot++
                                  )
                                    DataCell(
                                      Center(
                                        child: Text(
                                          day.value[slot] ?? '--',
                                          textAlign: TextAlign.center,
                                          style: const TextStyle(
                                            color: Colors.blueGrey,
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              );
                            }).toList(),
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
