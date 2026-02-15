import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:infinite_scroll_pagination/infinite_scroll_pagination.dart';
import '../../models/task_model.dart';
import '../../services/task_service.dart';
import '../../widgets/skeleton_loader.dart';

final GlobalKey<_ManageTasksTabState> manageTasksKey = GlobalKey<_ManageTasksTabState>();

class AssignTaskScreen extends StatefulWidget {
  final int initialIndex;
  const AssignTaskScreen({super.key, this.initialIndex = 0});

  @override
  State<AssignTaskScreen> createState() => _AssignTaskScreenState();
}

class _AssignTaskScreenState extends State<AssignTaskScreen> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _taskService = TaskService();
  final _uid = FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this, initialIndex: widget.initialIndex);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      body: NestedScrollView(
        headerSliverBuilder: (context, innerBoxIsScrolled) => [
          SliverAppBar(
            expandedHeight: 200,
            floating: false,
            pinned: true,
            backgroundColor: const Color(0xFF00695C),
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_rounded, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(
                decoration: const BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [Color(0xFF00695C), Color(0xFF00897B), Color(0xFF26A69A)],
                  ),
                ),
                child: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(56, 27, 27, 75),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.end,
                      children: [
                        Text(
                          "Task Management",
                          style: GoogleFonts.outfit(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          "Assign new tasks and manage existing ones",
                          style: GoogleFonts.outfit(fontSize: 13, color: Colors.white70),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            bottom: TabBar(
              controller: _tabController,
              indicatorColor: Colors.white,
              indicatorWeight: 3,
              labelColor: Colors.white,
              unselectedLabelColor: Colors.white60,
              labelStyle: GoogleFonts.outfit(fontWeight: FontWeight.w600),
              tabs: const [
                Tab(text: "ASSIGN NEW", icon: Icon(Icons.add_task_rounded, size: 20)),
                Tab(text: "MANAGE", icon: Icon(Icons.checklist_rounded, size: 20)),
              ],
            ),
          ),
        ],
        body: TabBarView(
          controller: _tabController,
          children: [
            _AssignTaskTab(onTaskCreated: () => manageTasksKey.currentState?.refresh()),
            _ManageTasksTab(key: manageTasksKey, taskService: _taskService, uid: _uid),
          ],
        ),
      ),
    );
  }
}

// ============= ASSIGN TASK TAB =============
class _AssignTaskTab extends StatefulWidget {
  final VoidCallback onTaskCreated;
  const _AssignTaskTab({required this.onTaskCreated});

  @override
  State<_AssignTaskTab> createState() => _AssignTaskTabState();
}

class _AssignTaskTabState extends State<_AssignTaskTab> {
  final _formKey = GlobalKey<FormState>();
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _driveLinkController = TextEditingController();
  
  String _targetType = 'department';
  String _selectedDept = 'CSE';
  String _selectedYear = 'All';
  String _targetId = '';
  DateTime? _deadline;

  final List<String> _departments = ['CSE', 'ECE', 'EEE', 'MECH', 'CIVIL', 'IT', 'AI&DS'];
  final List<String> _years = ['All', '1', '2', '3', '4'];
  bool _isSubmitting = false;

  final _taskService = TaskService();

  // Faculty department restriction
  String? _userDept;
  String _userRole = '';
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadUserDept();
  }

  Future<void> _loadUserDept() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    // Check faculty collection first, then hod, then users
    final facultyDoc = await FirebaseFirestore.instance.collection('faculty').doc(uid).get();
    if (facultyDoc.exists) {
      _userDept = (facultyDoc.data()?['department'] ?? facultyDoc.data()?['dept'])?.toString().toUpperCase();
      _userRole = 'faculty';
    } else {
      final hodDoc = await FirebaseFirestore.instance.collection('hpiusers').doc(uid).get();
      if (hodDoc.exists) {
        _userDept = hodDoc.data()?['department']?.toString().toUpperCase();
        _userRole = (hodDoc.data()?['role'] ?? 'hod').toString().toLowerCase();
      } else {
        final userDoc = await FirebaseFirestore.instance.collection('users').doc(uid).get();
        _userRole = (userDoc.data()?['role'] ?? 'faculty').toString().toLowerCase();
        _userDept = (userDoc.data()?['department'] ?? userDoc.data()?['dept'])?.toString().toUpperCase();
      }
    }

    // Lock department for faculty role
    if (_userDept != null && _userRole == 'faculty') {
      _selectedDept = _userDept!;
    }
    if (mounted) setState(() => _isLoading = false);
    debugPrint('📋 [AssignTask] User dept=$_userDept role=$_userRole');
  }

  bool get _isFacultyLocked => _userRole == 'faculty' && _userDept != null;

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator());
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildSectionTitle("Task Details"),
            _buildCard([
              _buildTextField(_titleController, "Task Title", Icons.title_rounded),
              const SizedBox(height: 16),
              _buildTextField(_descController, "Description", Icons.description_outlined, maxLines: 3),
              const SizedBox(height: 16),
              _buildTextField(_driveLinkController, "Drive Link (Optional)", Icons.link_rounded, required: false),
            ]),
            
            const SizedBox(height: 24),
            _buildSectionTitle("Target Audience"),
            _buildCard([
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: Colors.grey.shade50,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: Colors.grey.shade200),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _targetType,
                    isExpanded: true,
                    icon: const Icon(Icons.keyboard_arrow_down_rounded),
                    items: [
                      // Faculty can only assign to their department, not all students
                      if (!_isFacultyLocked)
                        const DropdownMenuItem(value: 'all', child: Text("All Students")),
                      const DropdownMenuItem(value: 'department', child: Text("Specific Department/Year")),
                      const DropdownMenuItem(value: 'individual', child: Text("Individual Student")),
                    ],
                    onChanged: (val) => setState(() => _targetType = val!),
                  ),
                ),
              ),
              if (_targetType == 'department') ...[
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: _isFacultyLocked
                          // Faculty: show locked department
                          ? Container(
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                              decoration: BoxDecoration(
                                color: Colors.grey.shade100,
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(color: Colors.grey.shade300),
                              ),
                              child: Row(
                                children: [
                                  Icon(Icons.lock_rounded, size: 16, color: Colors.grey.shade500),
                                  const SizedBox(width: 8),
                                  Text(_selectedDept, style: GoogleFonts.outfit(fontWeight: FontWeight.w600)),
                                ],
                              ),
                            )
                          // HOD/Principal/Admin: show editable dropdown
                          : _buildDropdown("Department", _selectedDept, _departments, 
                              (val) => setState(() => _selectedDept = val!)),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildDropdown("Year", _selectedYear, _years, 
                          (val) => setState(() => _selectedYear = val!)),
                    ),
                  ],
                ),
              ],
              if (_targetType == 'individual') ...[
                const SizedBox(height: 16),
                _buildTextField(
                  TextEditingController(),
                  "Student Register No. or UID",
                  Icons.person_outline_rounded,
                  onChange: (val) => _targetId = val.trim(),
                ),
              ],
            ]),

            const SizedBox(height: 24),
            _buildSectionTitle("Deadline"),
            Material(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              child: InkWell(
                borderRadius: BorderRadius.circular(16),
                onTap: _pickDeadline,
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(16),
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4)),
                    ],
                  ),
                  child: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF00695C).withOpacity(0.1),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(Icons.calendar_today_rounded, color: const Color(0xFF00695C)),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text("Deadline", style: GoogleFonts.outfit(color: Colors.grey.shade500, fontSize: 12)),
                            Text(
                              _deadline == null 
                                  ? "Tap to set deadline" 
                                  : DateFormat('EEEE, d MMMM yyyy').format(_deadline!),
                              style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 15),
                            ),
                          ],
                        ),
                      ),
                      Icon(Icons.chevron_right_rounded, color: Colors.grey.shade400),
                    ],
                  ),
                ),
              ),
            ),

            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 56,
              child: ElevatedButton(
                onPressed: _isSubmitting ? null : _submitTask,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00695C),
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  elevation: 0,
                ),
                child: _isSubmitting
                    ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.send_rounded, size: 20),
                          const SizedBox(width: 8),
                          Text("Create and Assign Task", style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.w600)),
                        ],
                      ),
              ),
            ),
            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(title, style: GoogleFonts.outfit(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.grey.shade800)),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Column(children: children),
    );
  }

  Widget _buildTextField(TextEditingController controller, String label, IconData icon, {int maxLines = 1, bool required = true, Function(String)? onChange}) {
    return TextFormField(
      controller: controller,
      maxLines: maxLines,
      onChanged: onChange,
      style: GoogleFonts.outfit(),
      decoration: InputDecoration(
        labelText: label,
        labelStyle: GoogleFonts.outfit(color: Colors.grey.shade500),
        prefixIcon: Icon(icon, color: const Color(0xFF00695C)),
        filled: true,
        fillColor: Colors.grey.shade50,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
        enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide(color: Colors.grey.shade200)),
        focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: const BorderSide(color: Color(0xFF00695C), width: 2)),
      ),
      validator: required ? (v) => v!.isEmpty ? "Required" : null : null,
    );
  }

  Widget _buildDropdown(String label, String value, List<String> items, Function(String?) onChanged) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey.shade200),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: items.map((d) => DropdownMenuItem(value: d, child: Text(d, style: GoogleFonts.outfit()))).toList(),
          onChanged: onChanged,
        ),
      ),
    );
  }

  Future<void> _pickDeadline() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime.now().add(const Duration(days: 1)),
      firstDate: DateTime.now(),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) setState(() => _deadline = picked);
  }

  Future<void> _submitTask() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isSubmitting = true);

    try {
      final user = FirebaseAuth.instance.currentUser!;
      final userDoc = await FirebaseFirestore.instance.collection('users').doc(user.uid).get();
      final userData = userDoc.data()!;

      String finalTargetId = _targetId;

      if (_targetType == 'individual') {
        final studentSnap = await FirebaseFirestore.instance
            .collection('students')
            .where('registerNo', isEqualTo: _targetId)
            .limit(1)
            .get();

        if (studentSnap.docs.isNotEmpty) {
          finalTargetId = studentSnap.docs.first.id;
        } else {
          final uidDoc = await FirebaseFirestore.instance.collection('students').doc(_targetId).get();
          if (!uidDoc.exists) throw "Student not found with Register No. or UID: $_targetId";
        }
      }
      
      final task = Task(
        id: '',
        title: _titleController.text.trim(),
        description: _descController.text.trim(),
        driveLink: _driveLinkController.text.trim().isEmpty ? null : _driveLinkController.text.trim(),
        creatorId: user.uid,
        creatorRole: userData['role'] ?? 'faculty',
        creatorName: userData['name'] ?? 'Faculty',
        targetType: _targetType,
        targetDept: _targetType == 'department' ? _selectedDept : null,
        targetYear: _targetType == 'department' ? _selectedYear : null,
        targetId: _targetType == 'individual' ? finalTargetId : null,
        createdAt: DateTime.now(),
        deadline: _deadline,
      );

      await _taskService.createTask(task);
      
      // Notify parent to refresh manage tab
      widget.onTaskCreated();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Text("Task assigned successfully!", style: GoogleFonts.outfit()),
            ]),
            backgroundColor: const Color(0xFF00695C),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
          ),
        );
        _formKey.currentState!.reset();
        _titleController.clear();
        _descController.clear();
        _driveLinkController.clear();
        setState(() => _deadline = null);
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Error: $e"), backgroundColor: Colors.red, behavior: SnackBarBehavior.floating),
        );
      }
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }
}

// ============= MANAGE TASKS TAB =============
class _ManageTasksTab extends StatefulWidget {
  final TaskService taskService;
  final String uid;

  const _ManageTasksTab({super.key, required this.taskService, required this.uid});

  @override
  State<_ManageTasksTab> createState() => _ManageTasksTabState();
}

class _ManageTasksTabState extends State<_ManageTasksTab> {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  static const _pageSize = 10;
  String _selectedTargetType = 'All';
  final List<String> _targetTypes = ['All', 'department', 'individual'];

  final PagingController<DocumentSnapshot?, Task> _pagingController =
      PagingController(firstPageKey: null);

  void refresh() {
    _pagingController.refresh();
  }

  @override
  void initState() {
    super.initState();
    _pagingController.addPageRequestListener((pageKey) {
      _fetchPage(pageKey);
    });
  }

  @override
  void dispose() {
    _pagingController.dispose();
    super.dispose();
  }

  Future<void> _fetchPage(DocumentSnapshot? pageKey) async {
    try {
      final fetchLimit = _pageSize * 3;
      final bool hasTypeFilter = _selectedTargetType != 'All';

      debugPrint('📋 [ManageTasks] _fetchPage | pageKey: ${pageKey != null ? "cursor" : "null"} | type=$_selectedTargetType');

      List<Task> filteredItems = [];
      DocumentSnapshot? currentCursor = pageKey;
      bool isFirestoreExhausted = false;
      int fetchRound = 0;

      while (filteredItems.length < _pageSize && !isFirestoreExhausted) {
        fetchRound++;
        
        // Use creatorId filter at Firestore level
        Query query = _db.collection('tasks')
            .where('creatorId', isEqualTo: widget.uid)
            .orderBy('createdAt', descending: true)
            .limit(fetchLimit);

        if (currentCursor != null) {
          query = query.startAfterDocument(currentCursor);
        }

        final snapshot = await query.get();

        debugPrint('📋 [ManageTasks] Round $fetchRound: fetched ${snapshot.docs.length} docs');

        if (snapshot.docs.isEmpty) {
          isFirestoreExhausted = true;
          break;
        }

        if (snapshot.docs.length < fetchLimit) {
          isFirestoreExhausted = true;
        }

        currentCursor = snapshot.docs.last;

        for (final doc in snapshot.docs) {
          final task = Task.fromMap(doc.id, doc.data() as Map<String, dynamic>);
          
          // Target Type filter (in-memory for re-fetch consistency)
          if (hasTypeFilter) {
            if (task.targetType != _selectedTargetType) continue;
          }

          filteredItems.add(task);
        }

        debugPrint('📋 [ManageTasks] Round $fetchRound: after filter => ${filteredItems.length} matched | exhausted=$isFirestoreExhausted');

        if (!hasTypeFilter) break;

        if (fetchRound >= 5) {
          isFirestoreExhausted = true;
          break;
        }
      }

      if (isFirestoreExhausted) {
        _pagingController.appendLastPage(filteredItems);
      } else {
        final pageItems = filteredItems.length > _pageSize
            ? filteredItems.sublist(0, _pageSize)
            : filteredItems;
        _pagingController.appendPage(pageItems, currentCursor);
      }
    } catch (error) {
      debugPrint('❌ [ManageTasks] Error: $error');
      _pagingController.error = error;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        // Target Type Filter Chips
        Container(
          height: 50,
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _targetTypes.length,
            itemBuilder: (context, index) {
              final type = _targetTypes[index];
              final isSelected = _selectedTargetType == type;
              return Padding(
                padding: const EdgeInsets.only(right: 8),
                child: FilterChip(
                  selected: isSelected,
                  label: Text(
                    type == 'All' ? 'All' : type[0].toUpperCase() + type.substring(1),
                    style: GoogleFonts.outfit(fontSize: 12),
                  ),
                  selectedColor: const Color(0xFF00695C),
                  checkmarkColor: Colors.white,
                  labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.grey.shade700),
                  backgroundColor: Colors.grey.shade100,
                  onSelected: (val) {
                    setState(() => _selectedTargetType = type);
                    debugPrint('🔍 [ManageTasks] Filter changed: $_selectedTargetType');
                    _pagingController.refresh();
                  },
                ),
              );
            },
          ),
        ),

        // Paginated Task List
        Expanded(
          child: PagedListView<DocumentSnapshot?, Task>(
            pagingController: _pagingController,
            padding: const EdgeInsets.all(16),
            builderDelegate: PagedChildBuilderDelegate<Task>(
              itemBuilder: (context, task, index) => _TaskCard(task: task, taskService: widget.taskService),
              firstPageProgressIndicatorBuilder: (_) => Column(
                children: List.generate(3, (_) => const Padding(
                  padding: EdgeInsets.only(bottom: 12),
                  child: SkeletonCard(),
                )),
              ),
              newPageProgressIndicatorBuilder: (_) => const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 16),
                  child: CircularProgressIndicator(),
                ),
              ),
              noItemsFoundIndicatorBuilder: (_) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(24),
                      decoration: BoxDecoration(color: Colors.grey.shade100, shape: BoxShape.circle),
                      child: Icon(Icons.task_alt_rounded, size: 48, color: Colors.grey.shade400),
                    ),
                    const SizedBox(height: 20),
                    Text("No Tasks Found", style: GoogleFonts.outfit(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.grey.shade700)),
                    const SizedBox(height: 8),
                    Text(
                      _selectedTargetType == 'All' 
                        ? "Create your first task in the 'Assign New' tab" 
                        : "No tasks found for category '$_selectedTargetType'",
                      style: GoogleFonts.outfit(color: Colors.grey.shade500),
                    ),
                  ],
                ),
              ),
              firstPageErrorIndicatorBuilder: (_) => Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.error_outline_rounded, size: 48, color: Colors.red.shade300),
                    const SizedBox(height: 16),
                    Text("Error loading tasks", style: GoogleFonts.outfit(color: Colors.red)),
                    const SizedBox(height: 8),
                    TextButton(onPressed: () => _pagingController.retryLastFailedRequest(), child: const Text("Retry")),
                  ],
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TaskCard extends StatelessWidget {
  final Task task;
  final TaskService taskService;

  const _TaskCard({required this.task, required this.taskService});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.04), blurRadius: 10, offset: const Offset(0, 4))],
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          title: Text(task.title, style: GoogleFonts.outfit(fontWeight: FontWeight.bold, fontSize: 16)),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                  decoration: BoxDecoration(
                    color: const Color(0xFF00695C).withOpacity(0.1),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    task.targetType == 'all' ? 'All' : task.targetDept ?? task.targetType,
                    style: GoogleFonts.outfit(fontSize: 11, color: const Color(0xFF00695C), fontWeight: FontWeight.w600),
                  ),
                ),
                if (task.deadline != null) ...[
                  const SizedBox(width: 8),
                  Icon(Icons.schedule_rounded, size: 14, color: Colors.grey.shade500),
                  const SizedBox(width: 4),
                  Text(DateFormat('d MMM').format(task.deadline!), style: GoogleFonts.outfit(fontSize: 12, color: Colors.grey.shade600)),
                ],
              ],
            ),
          ),
          children: [
            Text(task.description, style: GoogleFonts.outfit(color: Colors.grey.shade700, height: 1.5)),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.grey.shade50,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text("Submissions", style: GoogleFonts.outfit(fontWeight: FontWeight.w600, color: Colors.grey.shade800)),
                  const SizedBox(height: 8),
                  StreamBuilder<List<TaskResponse>>(
                    stream: taskService.getTaskResponses(task.id),
                    builder: (context, snap) {
                      if (!snap.hasData) return const Center(child: CircularProgressIndicator(strokeWidth: 2));
                      if (snap.data!.isEmpty) {
                        return Text("No submissions yet", style: GoogleFonts.outfit(fontSize: 13, color: Colors.grey.shade500));
                      }
                      return Column(
                        children: snap.data!.map((res) => Padding(
                          padding: const EdgeInsets.only(bottom: 8),
                          child: Row(
                            children: [
                              CircleAvatar(
                                radius: 16,
                                backgroundColor: const Color(0xFF00695C).withOpacity(0.1),
                                child: Text(res.studentName[0], style: GoogleFonts.outfit(color: const Color(0xFF00695C), fontWeight: FontWeight.bold)),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(res.studentName, style: GoogleFonts.outfit(fontWeight: FontWeight.w600, fontSize: 13)),
                                    Text(res.status.toUpperCase(), style: GoogleFonts.outfit(fontSize: 11, color: _statusColor(res.status))),
                                  ],
                                ),
                              ),
                              if (res.status == 'done')
                                IconButton(
                                  icon: const Icon(Icons.verified_rounded, color: Color(0xFF00695C)),
                                  onPressed: () => _verify(context, res.id),
                                ),
                            ],
                          ),
                        )).toList(),
                      );
                    },
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'done': return Colors.blue;
      case 'verified': return Colors.green;
      case 'pending': return Colors.orange;
      default: return Colors.grey;
    }
  }

  Future<void> _verify(BuildContext context, String responseId) async {
    await taskService.verifyTask(responseId, 'verified');
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text("Task verified!", style: GoogleFonts.outfit()),
          backgroundColor: const Color(0xFF00695C),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }
}
