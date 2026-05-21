import 'dart:math';
import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'firebase_options.dart';

const appPrimaryColor = Color(0xFF0D47A1);
const appAccentColor = Color(0xFFB71C1C);
const courseOptions = ['Computer', 'Health', 'English', 'Primary school'];

bool courseMatchesTeacher(User student, User teacher) {
  final studentCourse = student.course ?? '';
  final teacherCourse = teacher.course ?? '';
  if (student.role != UserRole.student || teacher.role != UserRole.teacher) {
    return false;
  }
  if (teacherCourse == 'Primary school') {
    return studentCourse.startsWith('Primary school');
  }
  return studentCourse == teacherCourse;
}

List<User> visibleStudentsFor(User user, List<User> users) {
  final students = users.where((u) => u.role == UserRole.student).toList();
  if (user.role != UserRole.teacher) return students;
  return students
      .where((student) => courseMatchesTeacher(student, user))
      .toList();
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const MyApp());
}

enum UserRole { admin, student, teacher }

enum Permission {
  manageStudents,
  manageAdmins,
  managePermissions,
  sendNotifications,
  assignExams,
  changePasswords,
}

class Exam {
  final String title;
  final String date;
  final String grade;
  final String? studentId;
  final String? id; // Firestore document id

  Exam({
    required this.title,
    required this.date,
    required this.grade,
    this.studentId,
    this.id,
  });

  Map<String, dynamic> toMap() => {
    'title': title,
    'date': date,
    'grade': grade,
    'studentId': studentId,
  };

  factory Exam.fromMap(Map<String, dynamic> map) => Exam(
    title: map['title'] ?? '',
    date: map['date'] ?? '',
    grade: map['grade'] ?? '',
    studentId: map['studentId'],
    id: map['id'],
  );
}

class NotificationItem {
  final String id;
  final String message;
  final String date;
  final String? sender;
  bool read;
  final String? targetId;
  Map<String, List<String>> reactions;

  NotificationItem({
    required this.id,
    required this.message,
    required this.date,
    this.sender,
    this.read = false,
    this.targetId,
    Map<String, List<String>>? reactions,
  }) : reactions = reactions ?? {};

  Map<String, dynamic> toMap() => {
    'message': message,
    'date': date,
    'sender': sender,
    'read': read,
    'targetId': targetId,
    'reactions': reactions.map((k, v) => MapEntry(k, v)),
  };

  factory NotificationItem.fromMap(Map<String, dynamic> map, String docId) =>
      NotificationItem(
        id: docId,
        message: map['message'] ?? '',
        date: map['date'] ?? '',
        sender: map['sender'],
        read: map['read'] ?? false,
        targetId: map['targetId'],
        reactions:
            (map['reactions'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, List<String>.from((v as List?) ?? [])),
            ) ??
            {},
      );
}

class Advertisement {
  final String id;
  final String title;
  final String description;
  final String course;
  final String animationType;
  final String? imageUrl;

  Advertisement({
    required this.id,
    required this.title,
    required this.description,
    required this.course,
    required this.animationType,
    this.imageUrl,
  });

  Map<String, dynamic> toMap() => {
    'id': id,
    'title': title,
    'description': description,
    'course': course,
    'animationType': animationType,
    'imageUrl': imageUrl,
  };

  factory Advertisement.fromMap(Map<String, dynamic> map, String docId) =>
      Advertisement(
        id: docId,
        title: map['title'] ?? '',
        description: map['description'] ?? '',
        course: map['course'] ?? '',
        animationType: map['animationType'] ?? 'fade',
        imageUrl: map['imageUrl'],
      );
}

class FeeRecord {
  final String id;
  final String studentId;
  final String? studentName;
  final double totalAmount;
  final double paidAmount;
  final String date;
  final String status;

  FeeRecord({
    required this.id,
    required this.studentId,
    this.studentName,
    required this.totalAmount,
    required this.paidAmount,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'studentName': studentName,
    'totalAmount': totalAmount,
    'paidAmount': paidAmount,
    'date': date,
    'status': status,
  };

  factory FeeRecord.fromMap(Map<String, dynamic> map, String docId) =>
      FeeRecord(
        id: docId,
        studentId: map['studentId']?.toString() ?? '',
        studentName: map['studentName']?.toString(),
        totalAmount:
            double.tryParse((map['totalAmount'] ?? 0).toString()) ?? 0.0,
        paidAmount: double.tryParse((map['paidAmount'] ?? 0).toString()) ?? 0.0,
        date: map['date']?.toString() ?? '',
        status: map['status']?.toString() ?? 'Unpaid',
      );
}

class AttendanceRecord {
  final String id;
  final String studentId;
  final String date;
  final String status; // 'Present', 'Absent'

  AttendanceRecord({
    required this.id,
    required this.studentId,
    required this.date,
    required this.status,
  });

  Map<String, dynamic> toMap() => {
    'studentId': studentId,
    'date': date,
    'status': status,
  };

  factory AttendanceRecord.fromMap(Map<String, dynamic> map, String docId) =>
      AttendanceRecord(
        id: docId,
        studentId: map['studentId']?.toString() ?? '',
        date: map['date']?.toString() ?? '',
        status: map['status']?.toString() ?? 'Absent',
      );
}

class User {
  final String id;
  final String username;
  String password;
  final UserRole role;
  bool blocked;
  String? displayName;
  String? course;
  String? phone;
  String? gender;
  String? guardianName;
  String? guardianNumber;
  String? address;
  double feeAmount;
  double balance;
  String feeStatus;
  String? paymentDate;
  String? feeMonth;
  Set<Permission> permissions;
  List<Exam> exams;
  List<NotificationItem> notifications;

  User({
    required this.id,
    required this.username,
    required this.password,
    required this.role,
    this.blocked = false,
    this.displayName,
    this.course,
    this.phone,
    this.gender,
    this.guardianName,
    this.guardianNumber,
    this.address,
    this.feeAmount = 0.0,
    this.balance = 0.0,
    this.feeStatus = 'Unpaid',
    this.paymentDate,
    this.feeMonth,
    Set<Permission>? permissions,
    List<Exam>? exams,
    List<NotificationItem>? notifications,
  }) : permissions = permissions ?? {},
       exams = exams ?? [],
       notifications = notifications ?? [];

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'username': username,
      'password': password,
      'role': role.name,
      'blocked': blocked,
      'displayName': displayName,
      'course': course,
      'phone': phone,
      'gender': gender,
      'guardianName': guardianName,
      'guardianNumber': guardianNumber,
      'address': address,
      'feeAmount': feeAmount,
      'balance': balance,
      'feeStatus': feeStatus,
      'paymentDate': paymentDate,
      'feeMonth': feeMonth,
      'monthlyFee': feeAmount,
      'permissions': permissions.map((e) => e.name).toList(),
      // exams and notifications are stored in separate collections
    };
  }

  factory User.fromMap(Map<String, dynamic> map) {
    final parsedFeeAmount =
        double.tryParse(
          (map['feeAmount'] ?? map['monthlyFee'] ?? 0).toString(),
        ) ??
        0.0;
    final parsedBalance =
        double.tryParse((map['balance'] ?? parsedFeeAmount).toString()) ??
        parsedFeeAmount;
    final rawStatus = (map['feeStatus'] as String?)?.trim();
    final parsedStatus = (rawStatus != null && rawStatus.isNotEmpty)
        ? rawStatus
        : (parsedBalance <= 0 ? 'Paid' : 'Unpaid');
    final parsedFeeMonth = (map['feeMonth'] as String?)?.trim();
    return User(
      id: map['id'] ?? '',
      username: map['username'] ?? '',
      password: map['password'] ?? '',
      role: UserRole.values.firstWhere(
        (e) => e.name == map['role'],
        orElse: () => UserRole.student,
      ),
      blocked: map['blocked'] ?? false,
      displayName: map['displayName'],
      course: map['course'],
      phone: map['phone'],
      gender: map['gender'],
      guardianName: map['guardianName'],
      guardianNumber: map['guardianNumber'],
      address: map['address'],
      feeAmount: parsedFeeAmount,
      balance: parsedBalance,
      feeStatus: parsedStatus,
      paymentDate: map['paymentDate'],
      feeMonth: parsedFeeMonth,
      permissions:
          (map['permissions'] as List<dynamic>?)
              ?.map((e) => Permission.values.firstWhere((p) => p.name == e))
              .toSet() ??
          {},
    );
  }
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final Random _random = Random();

  final List<User> _users = [];
  List<Exam> _allExams = [];
  List<NotificationItem> _allAnnouncements = [];
  List<Advertisement> _allAdvertisements = [];
  List<FeeRecord> _allFees = [];
  List<AttendanceRecord> _allAttendance = [];

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  bool _initialAnnouncementsLoaded = false;
  bool _adminsLoaded = false;
  bool _studentsLoaded = false;
  bool _teachersLoaded = false;
  final bool _feesLoaded = false;
  bool _examsLoaded = false;
  bool _attendanceLoaded = false;

  void _loadData() {
    FirebaseFirestore.instance.collection('admins').snapshots().listen((
      snapshot,
    ) {
      if (snapshot.docs.isEmpty) {
        final defaultAdmin = User(
          id: 'ADM001',
          username: 'admin',
          password: '123',
          role: UserRole.admin,
          displayName: 'Main Administrator',
          permissions: Permission.values.toSet(),
        );
        FirebaseFirestore.instance
            .collection('admins')
            .doc(defaultAdmin.username)
            .set(defaultAdmin.toMap());
      } else {
        _adminsLoaded = true;
        _syncUsers(snapshot.docs, UserRole.admin);
      }
    }, onError: (e) => print('Error loading admins: $e'));
    FirebaseFirestore.instance.collection('students').snapshots().listen((
      snapshot,
    ) {
      _studentsLoaded = true;
      _syncUsers(snapshot.docs, UserRole.student);
    }, onError: (e) => print('Error loading students: $e'));
    FirebaseFirestore.instance.collection('exams').snapshots().listen((
      snapshot,
    ) {
      if (!mounted) return;
      setState(() {
        _examsLoaded = true;
        _allExams = snapshot.docs
            .map((doc) => Exam.fromMap({...doc.data(), 'id': doc.id}))
            .toList();
        _rebuildConnections();
      });
    }, onError: (e) => print('Error loading exams: $e'));
    FirebaseFirestore.instance.collection('announcements').snapshots().listen((
      snapshot,
    ) {
      if (!mounted) return;
      setState(() {
        final newAnnouncements = snapshot.docs
            .map((doc) => NotificationItem.fromMap(doc.data(), doc.id))
            .toList();

        // Show banner for genuinely new messages targeting the current user
        if (_initialAnnouncementsLoaded && _currentUser != null) {
          final prevIds = _allAnnouncements.map((n) => n.id).toSet();
          for (final note in newAnnouncements) {
            if (!prevIds.contains(note.id)) {
              final t = note.targetId ?? '';
              if (t == 'all' || t == _currentUser!.username) {
                _showNotificationBanner(note);
                break;
              }
            }
          }
        }

        _allAnnouncements = newAnnouncements;
        _initialAnnouncementsLoaded = true;
        _rebuildConnections();
      });
    }, onError: (e) => print('Error loading announcements: $e'));
    FirebaseFirestore.instance.collection('advertisements').snapshots().listen((
      snapshot,
    ) {
      if (!mounted) return;
      setState(() {
        _allAdvertisements = snapshot.docs
            .map((doc) => Advertisement.fromMap(doc.data(), doc.id))
            .toList();
      });
    }, onError: (e) => print('Error loading ads: $e'));
    FirebaseFirestore.instance.collection('teachers').snapshots().listen((
      snapshot,
    ) {
      _teachersLoaded = true;
      _syncUsers(snapshot.docs, UserRole.teacher);
    }, onError: (e) => print('Error loading teachers: $e'));
    FirebaseFirestore.instance.collection('attendance').snapshots().listen((
      snapshot,
    ) {
      if (!mounted) return;
      setState(() {
        _allAttendance = snapshot.docs
            .map((doc) => AttendanceRecord.fromMap(doc.data(), doc.id))
            .toList();
        _attendanceLoaded = true;
        _rebuildConnections();
      });
    }, onError: (e) => print('Error loading attendance: $e'));
  }

  void _syncUsers(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    UserRole role,
  ) {
    if (!mounted) return;
    setState(() {
      _users.removeWhere((u) => u.role == role);
      for (var doc in docs) {
        final data = doc.data();
        data['role'] = role.name;
        final user = User.fromMap(data);
        _users.add(user);
      }
      _rebuildConnections();

      if (_currentUser != null && _currentUser!.role == role) {
        final updated = _users
            .where((u) => u.username == _currentUser!.username)
            .toList();
        if (updated.isNotEmpty) {
          _currentUser = updated.first;
        } else {
          _currentUser = null;
        }
      }
    });
  }

  void _rebuildConnections() {
    if (!mounted) return;
    for (var user in _users) {
      user.exams = _allExams
          .where((e) => e.studentId == user.username)
          .toList();
      user.notifications = _allAnnouncements
          .where((n) {
            if (user.role == UserRole.admin) return true;
            return n.targetId == 'all' || n.targetId == user.username;
          })
          .map((n) => NotificationItem.fromMap(n.toMap(), n.id))
          .toList();
    }
    _refreshFeeRecords();
  }

  void _refreshFeeRecords() {
    _allFees = _users.where((user) => user.role == UserRole.student).map((
      student,
    ) {
      return FeeRecord(
        id: student.username,
        studentId: student.username,
        studentName: student.displayName,
        totalAmount: student.feeAmount,
        paidAmount: (student.feeAmount - student.balance).clamp(
          0.0,
          double.infinity,
        ),
        date: student.paymentDate ?? DateTime.now().toIso8601String(),
        status: student.feeStatus,
      );
    }).toList();
  }

  bool _darkMode = false;
  User? _currentUser;
  String? _loginError;

  String _nextStudentId() {
    final ids = _users
        .where((user) => user.role == UserRole.student)
        .map(
          (user) =>
              int.tryParse(user.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        )
        .toList();
    final nextNumber = ids.isEmpty
        ? 1
        : ids.reduce((a, b) => a > b ? a : b) + 1;
    return 'STU${nextNumber.toString().padLeft(3, '0')}';
  }

  String _nextAdminId() {
    final ids = _users
        .where((user) => user.role == UserRole.admin)
        .map(
          (user) =>
              int.tryParse(user.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        )
        .toList();
    final nextNumber = ids.isEmpty
        ? 1
        : ids.reduce((a, b) => a > b ? a : b) + 1;
    return 'ADM${nextNumber.toString().padLeft(3, '0')}';
  }

  String _generateRandomPassword(int length) {
    const chars =
        'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    return List.generate(
      length,
      (_) => chars[_random.nextInt(chars.length)],
    ).join();
  }

  void _login(String username, String password) {
    final loginKey = username.trim().toLowerCase();
    final matchingUser = _users.where((user) {
      final usernameMatches = user.username.toLowerCase() == loginKey;
      final displayNameMatches = user.displayName?.toLowerCase() == loginKey;
      return usernameMatches || displayNameMatches;
    }).toList();

    if (matchingUser.isEmpty) {
      setState(() => _loginError = 'Invalid username or password');
      return;
    }

    final user = matchingUser.first;
    if (user.password != password) {
      setState(() => _loginError = 'Invalid username or password');
      return;
    }
    if (user.blocked) {
      setState(() => _loginError = 'This account is blocked. Contact admin.');
      return;
    }

    setState(() {
      _currentUser = user;
      _loginError = null;
    });
  }

  void _logout() {
    setState(() {
      _currentUser = null;
      _loginError = null;
    });
  }

  void _toggleDarkMode(bool enabled) {
    setState(() {
      _darkMode = enabled;
    });
  }

  User? _addStudent(
    String name,
    String course, {
    String? password,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double feeAmount = 0.0,
    String? feeMonth,
  }) {
    final id = _nextStudentId();
    final generatedPassword = password?.trim().isNotEmpty == true
        ? password!.trim()
        : _generateRandomPassword(8);
    final student = User(
      id: id,
      username: id,
      password: generatedPassword,
      role: UserRole.student,
      displayName: name,
      course: course,
      phone: phone,
      gender: gender,
      guardianName: guardianName,
      guardianNumber: guardianNumber,
      address: address,
      feeAmount: feeAmount,
      balance: feeAmount,
      feeStatus: feeAmount > 0 ? 'Unpaid' : 'Paid',
      paymentDate: feeAmount > 0 ? null : DateTime.now().toIso8601String(),
      feeMonth: feeMonth,
    );
    FirebaseFirestore.instance
        .collection('students')
        .doc(student.username)
        .set(student.toMap())
        .then((_) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(
                content: Text('Student and fee saved successfully'),
              ),
            );
          }
        })
        .catchError((e) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text('Error saving student: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });
    if (mounted) {
      setState(() {
        _users.add(student);
        _rebuildConnections();
      });
    }
    return student;
  }

  String _nextTeacherId() {
    final ids = _users
        .where((user) => user.role == UserRole.teacher)
        .map(
          (user) =>
              int.tryParse(user.id.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0,
        )
        .toList();
    final nextNumber = ids.isEmpty
        ? 1
        : ids.reduce((a, b) => a > b ? a : b) + 1;
    return 'TEA${nextNumber.toString().padLeft(3, '0')}';
  }

  User? _addAdmin(
    String username,
    String password, {
    Set<Permission>? permissions,
  }) {
    if (_users.any(
      (user) => user.username.toLowerCase() == username.toLowerCase(),
    )) {
      return null;
    }
    final admin = User(
      id: _nextAdminId(),
      username: username,
      password: password,
      role: UserRole.admin,
      displayName: 'Administrator',
      permissions: permissions ?? {},
    );
    FirebaseFirestore.instance
        .collection('admins')
        .doc(admin.username)
        .set(admin.toMap());
    return admin;
  }

  User? _addTeacher(
    String name, {
    String? course,
    String? phone,
    String? gender,
    String? address,
  }) {
    final teacherId = _nextTeacherId();
    if (_users.any((user) => user.username == teacherId)) {
      return null;
    }

    final teacherNumber =
        int.tryParse(teacherId.replaceAll(RegExp(r'[^0-9]'), '')) ?? 0;
    final newUser = User(
      id: teacherId,
      username: teacherId,
      password: 'WTC${teacherNumber.toString().padLeft(3, '0')}',
      role: UserRole.teacher,
      displayName: name,
      course: course,
      phone: phone,
      gender: gender,
      address: address,
      permissions: {},
    );

    FirebaseFirestore.instance
        .collection('teachers')
        .doc(teacherId)
        .set(newUser.toMap());
    if (mounted) {
      setState(() {
        _users.add(newUser);
        _rebuildConnections();
      });
    }
    return newUser;
  }

  void _updateAdminPermissions(String username, Set<Permission> permissions) {
    FirebaseFirestore.instance.collection('admins').doc(username).update({
      'permissions': permissions.map((e) => e.name).toList(),
    });
  }

  void _updateUser(
    String username, {
    String? displayName,
    String? password,
    String? course,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double? feeAmount,
    String? feeMonth,
  }) {
    final matches = _users
        .where((user) => user.username.toLowerCase() == username.toLowerCase())
        .toList();
    if (matches.isEmpty) return;
    final user = matches.first;
    final collection = user.role == UserRole.admin
        ? 'admins'
        : user.role == UserRole.teacher
        ? 'teachers'
        : 'students';
    final updates = <String, dynamic>{};
    if (displayName != null) updates['displayName'] = displayName;
    if (password != null) updates['password'] = password;
    if (course != null) updates['course'] = course;
    if (phone != null) updates['phone'] = phone;
    if (gender != null) updates['gender'] = gender;
    if (guardianName != null) updates['guardianName'] = guardianName;
    if (guardianNumber != null) updates['guardianNumber'] = guardianNumber;
    if (address != null) updates['address'] = address;
    if (feeAmount != null) {
      final newBalance = (user.balance + (feeAmount - user.feeAmount)).clamp(
        0.0,
        double.infinity,
      );
      updates['feeAmount'] = feeAmount;
      updates['balance'] = newBalance;
      updates['feeStatus'] = newBalance <= 0 ? 'Paid' : 'Unpaid';
      updates['paymentDate'] = newBalance <= 0
          ? DateTime.now().toIso8601String()
          : null;
      updates['monthlyFee'] = feeAmount;
    }
    if (feeMonth != null) {
      updates['feeMonth'] = feeMonth;
    }

    if (updates.isNotEmpty) {
      FirebaseFirestore.instance
          .collection(collection)
          .doc(user.username)
          .update(updates)
          .then((_) {
            if (mounted) {
              setState(() {
                // Update the local user object
                if (displayName != null) user.displayName = displayName;
                if (password != null) user.password = password;
                if (course != null) user.course = course;
                if (phone != null) user.phone = phone;
                if (gender != null) user.gender = gender;
                if (guardianName != null) user.guardianName = guardianName;
                if (guardianNumber != null)
                  user.guardianNumber = guardianNumber;
                if (address != null) user.address = address;
                if (feeAmount != null) {
                  final newBalance =
                      (user.balance + (feeAmount - user.feeAmount)).clamp(
                        0.0,
                        double.infinity,
                      );
                  user.feeAmount = feeAmount;
                  user.balance = newBalance;
                  user.feeStatus = newBalance <= 0 ? 'Paid' : 'Unpaid';
                  user.paymentDate = newBalance <= 0
                      ? DateTime.now().toIso8601String()
                      : null;
                }
                if (feeMonth != null) {
                  user.feeMonth = feeMonth;
                }
                // Update current user if it's the same person
                if (_currentUser != null &&
                    _currentUser!.username == username) {
                  if (displayName != null)
                    _currentUser!.displayName = displayName;
                  if (password != null) _currentUser!.password = password;
                  if (course != null) _currentUser!.course = course;
                  if (phone != null) _currentUser!.phone = phone;
                  if (gender != null) _currentUser!.gender = gender;
                  if (guardianName != null)
                    _currentUser!.guardianName = guardianName;
                  if (guardianNumber != null)
                    _currentUser!.guardianNumber = guardianNumber;
                  if (address != null) _currentUser!.address = address;
                  if (feeAmount != null) {
                    final newBalance =
                        (_currentUser!.balance +
                                (feeAmount - _currentUser!.feeAmount))
                            .clamp(0.0, double.infinity);
                    _currentUser!.feeAmount = feeAmount;
                    _currentUser!.balance = newBalance;
                    _currentUser!.feeStatus = newBalance <= 0
                        ? 'Paid'
                        : 'Unpaid';
                    _currentUser!.paymentDate = newBalance <= 0
                        ? DateTime.now().toIso8601String()
                        : null;
                  }
                  if (feeMonth != null) {
                    _currentUser!.feeMonth = feeMonth;
                  }
                }
                _refreshFeeRecords();
              });
            }
            if (_currentUser != null) {
              _scaffoldMessengerKey.currentState?.showSnackBar(
                const SnackBar(content: Text('Student updated successfully')),
              );
            }
          })
          .catchError((e) {
            if (_currentUser != null) {
              _scaffoldMessengerKey.currentState?.showSnackBar(
                SnackBar(
                  content: Text('Update failed: $e'),
                  backgroundColor: Colors.red,
                ),
              );
            }
          });
    }
  }

  void _setUserBlocked(String username, bool blocked) {
    final matches = _users
        .where((user) => user.username.toLowerCase() == username.toLowerCase())
        .toList();
    if (matches.isEmpty) return;
    final user = matches.first;
    final collection = user.role == UserRole.admin
        ? 'admins'
        : user.role == UserRole.teacher
        ? 'teachers'
        : 'students';
    FirebaseFirestore.instance.collection(collection).doc(user.username).update(
      {'blocked': blocked},
    );
  }

  void _deleteUser(String username) {
    final matches = _users
        .where((user) => user.username.toLowerCase() == username.toLowerCase())
        .toList();
    if (matches.isEmpty) return;
    final user = matches.first;
    final collection = user.role == UserRole.admin
        ? 'admins'
        : user.role == UserRole.teacher
        ? 'teachers'
        : 'students';
    FirebaseFirestore.instance
        .collection(collection)
        .doc(user.username)
        .delete();
    if (_currentUser?.username.toLowerCase() == username.toLowerCase()) {
      setState(() {
        _currentUser = null;
      });
    }
  }

  final GlobalKey<ScaffoldMessengerState> _scaffoldMessengerKey =
      GlobalKey<ScaffoldMessengerState>();

  void _showNotificationBanner(NotificationItem item) {
    if (!mounted) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final overlay = Overlay.maybeOf(context);
      if (overlay == null) return;

      late OverlayEntry entry;
      entry = OverlayEntry(
        builder: (context) => Positioned(
          top: MediaQuery.of(context).padding.top + 10,
          left: 10,
          right: 10,
          child: Material(
            color: Colors.transparent,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: -100.0, end: 0.0),
              duration: const Duration(milliseconds: 600),
              curve: Curves.easeOutBack,
              builder: (context, val, child) =>
                  Transform.translate(offset: Offset(0, val), child: child),
              child: Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(15),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.2),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                  border: Border.all(color: Colors.blue.shade100, width: 2),
                ),
                child: InkWell(
                  onTap: () {
                    entry.remove();
                  },
                  child: Row(
                    children: [
                      const CircleAvatar(
                        backgroundColor: Colors.blue,
                        child: Icon(
                          Icons.notifications_active,
                          color: Colors.white,
                          size: 20,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'NEW NOTICE',
                              style: TextStyle(
                                fontSize: 10,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue,
                              ),
                            ),
                            Text(
                              item.message,
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            Text(
                              item.date,
                              style: const TextStyle(fontSize: 12),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ],
                        ),
                      ),
                      IconButton(
                        icon: const Icon(Icons.close, size: 18),
                        onPressed: () => entry.remove(),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      );

      overlay.insert(entry);
      Future.delayed(const Duration(seconds: 5), () {
        if (entry.mounted) entry.remove();
      });
    });
  }

  void _addFee(
    String studentId,
    double totalAmount,
    double paidAmount,
    String date,
    String status, {
    String? studentName,
  }) {
    final matchingStudent = _users
        .where((u) => u.username == studentId)
        .toList();
    if (matchingStudent.isEmpty) return;
    final student = matchingStudent.first;
    // Determine whether the passed `paidAmount` is a cumulative total or
    // a single transaction. Also avoid overwriting the registered `feeAmount`
    // unless the admin explicitly changed it.
    final existingTotal = student.feeAmount;
    final existingPaid = (existingTotal - student.balance).clamp(
      0.0,
      double.infinity,
    );

    // If the caller passed a paidAmount smaller than what was already paid,
    // treat it as a transaction amount; otherwise treat it as cumulative.
    final computedPaid = (paidAmount < existingPaid)
        ? (existingPaid + paidAmount)
        : paidAmount;

    final finalTotal = (totalAmount != existingTotal && totalAmount > 0)
        ? totalAmount
        : existingTotal;

    var newBalance = (finalTotal - computedPaid).clamp(0.0, double.infinity);
    final normalizedStatus = status.trim().toLowerCase();
    var feeStatus = newBalance <= 0 ? 'Paid' : 'Unpaid';
    String? paymentDate = feeStatus == 'Paid'
        ? DateTime.now().toIso8601String()
        : null;

    if (normalizedStatus == 'paid') {
      feeStatus = 'Paid';
      newBalance = 0.0;
      paymentDate = DateTime.now().toIso8601String();
    } else if (normalizedStatus == 'unpaid') {
      feeStatus = newBalance <= 0 ? 'Paid' : 'Unpaid';
      paymentDate = feeStatus == 'Paid'
          ? DateTime.now().toIso8601String()
          : null;
    }

    final updateData = <String, dynamic>{
      'feeAmount': finalTotal,
      'balance': newBalance,
      'feeStatus': feeStatus,
      'paymentDate': paymentDate,
      'monthlyFee': finalTotal,
    };

    FirebaseFirestore.instance
        .collection('students')
        .doc(student.username)
        .update(updateData)
        .then((_) async {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(content: Text('Fee updated successfully')),
            );
          }
          // Fetch the freshly-updated document to ensure local state matches server
          try {
            final doc = await FirebaseFirestore.instance
                .collection('students')
                .doc(student.username)
                .get();
            final data = doc.data();
            if (mounted && data != null) {
              final updatedUser = User.fromMap({
                ...data,
                'id': data['id'] ?? student.id,
              });
              setState(() {
                // Replace fields on the local user object to keep references stable
                student.feeAmount = updatedUser.feeAmount;
                student.balance = updatedUser.balance;
                student.feeStatus = updatedUser.feeStatus;
                student.paymentDate = updatedUser.paymentDate;
                if (_currentUser != null &&
                    _currentUser!.username == studentId) {
                  _currentUser = updatedUser;
                }
                _refreshFeeRecords();
              });
            }
          } catch (e) {
            // ignore fetch errors; we already updated client state above
          }
        })
        .catchError((e) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text('Error updating fee: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });
  }

  void _deleteFee(String feeId) {
    // Mark the existing fee as fully paid without clearing the original total fee amount.
    final matchingStudent = _users.where((u) => u.username == feeId).toList();
    if (matchingStudent.isEmpty) return;
    final student = matchingStudent.first;
    FirebaseFirestore.instance
        .collection('students')
        .doc(student.username)
        .update({
          'feeAmount': student.feeAmount,
          'balance': 0.0,
          'feeStatus': 'Paid',
          'paymentDate': DateTime.now().toIso8601String(),
          'monthlyFee': student.feeAmount,
        })
        .then((_) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              const SnackBar(content: Text('Student fee reset successfully')),
            );
          }
          if (mounted) {
            setState(() {
              student.balance = 0.0;
              student.feeStatus = 'Paid';
              student.paymentDate = DateTime.now().toIso8601String();
              // Keep the original fee amount on the student record.
              if (_currentUser != null && _currentUser!.username == feeId) {
                _currentUser!.balance = 0.0;
                _currentUser!.feeStatus = 'Paid';
                _currentUser!.paymentDate = DateTime.now().toIso8601String();
              }
              _refreshFeeRecords();
            });
          }
        })
        .catchError((e) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text('Error resetting fee: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });
  }

  void _addAttendance(String studentId, String date, String status) {
    final existingIndex = _allAttendance.indexWhere(
      (r) => r.studentId == studentId && r.date == date,
    );
    final docId = existingIndex != -1
        ? _allAttendance[existingIndex].id
        : 'attendance_${studentId}_$date';

    final newRecord = AttendanceRecord(
      id: docId,
      studentId: studentId,
      date: date,
      status: status,
    );

    FirebaseFirestore.instance
        .collection('attendance')
        .doc(docId)
        .set({'studentId': studentId, 'date': date, 'status': status})
        .then((_) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(content: Text('Attendance for $studentId saved')),
            );
          }
        })
        .catchError((e) {
          if (_currentUser != null) {
            _scaffoldMessengerKey.currentState?.showSnackBar(
              SnackBar(
                content: Text('Attendance Save Error: $e'),
                backgroundColor: Colors.red,
              ),
            );
          }
        });

    if (!mounted) return;
    setState(() {
      _allAttendance.removeWhere(
        (r) => r.studentId == studentId && r.date == date,
      );
      _allAttendance.add(newRecord);
    });
  }

  void _deleteAttendance(String attendanceId) {
    FirebaseFirestore.instance
        .collection('attendance')
        .doc(attendanceId)
        .delete();
  }

  void _sendNotification(
    String username,
    String message,
    String senderUsername,
  ) {
    final now = DateTime.now();
    final note = NotificationItem(
      id: '',
      date:
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}',
      message: message,
      sender: senderUsername,
      read: false,
      targetId: username,
    );
    FirebaseFirestore.instance.collection('announcements').add(note.toMap());
  }

  void _deleteAnnouncement(String id) {
    FirebaseFirestore.instance.collection('announcements').doc(id).delete();
  }

  void _addAdvertisement(
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  }) {
    final ad = Advertisement(
      id: '',
      title: title,
      description: description,
      course: course,
      animationType: animationType,
      imageUrl: imageUrl,
    );
    FirebaseFirestore.instance
        .collection('advertisements')
        .add(ad.toMap())
        .then((_) => print('Ad added successfully'))
        .catchError((e) => print('Error adding ad: $e'));
  }

  void _deleteAdvertisement(String id) {
    FirebaseFirestore.instance.collection('advertisements').doc(id).delete();
  }

  void _updateAdvertisement(
    String id,
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  }) {
    final updates = <String, dynamic>{
      'title': title,
      'description': description,
      'course': course,
      'animationType': animationType,
    };
    if (imageUrl != null) updates['imageUrl'] = imageUrl;
    FirebaseFirestore.instance
        .collection('advertisements')
        .doc(id)
        .update(updates);
  }

  void _assignExam(String username, String title, String date, String grade) {
    final exam = Exam(
      title: title,
      date: date,
      grade: grade,
      studentId: username,
    );
    FirebaseFirestore.instance.collection('exams').add(exam.toMap());
  }

  void _deleteExam(String examId) {
    FirebaseFirestore.instance.collection('exams').doc(examId).delete();
  }

  void _editExamGrade(String examId, String newGrade) {
    FirebaseFirestore.instance.collection('exams').doc(examId).update({
      'grade': newGrade,
    });
  }

  void _changePassword(User user, String newPassword) {
    final collection = user.role == UserRole.admin ? 'admins' : 'students';
    FirebaseFirestore.instance.collection(collection).doc(user.username).update(
      {'password': newPassword},
    );
  }

  ThemeData _lightTheme() {
    return ThemeData(
      useMaterial3: true,
      colorScheme: ColorScheme.fromSeed(
        seedColor: appPrimaryColor,
        primary: appPrimaryColor,
        secondary: appAccentColor,
      ),
      scaffoldBackgroundColor: const Color(0xFFF5F7FB),
      appBarTheme: const AppBarTheme(
        backgroundColor: appPrimaryColor,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: appAccentColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: appPrimaryColor,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }

  ThemeData _darkTheme() {
    return ThemeData.dark().copyWith(
      colorScheme: const ColorScheme.dark(
        primary: appPrimaryColor,
        secondary: appAccentColor,
      ),
      appBarTheme: const AppBarTheme(
        backgroundColor: appPrimaryColor,
        foregroundColor: Colors.white,
      ),
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: ElevatedButton.styleFrom(
          backgroundColor: appAccentColor,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      ),
      bottomNavigationBarTheme: const BottomNavigationBarThemeData(
        backgroundColor: appPrimaryColor,
        selectedItemColor: Colors.white,
        unselectedItemColor: Colors.white70,
        type: BottomNavigationBarType.fixed,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      scaffoldMessengerKey: _scaffoldMessengerKey,
      debugShowCheckedModeBanner: false,
      title: 'Wadajir Tuition Center',
      theme: _lightTheme(),
      darkTheme: _darkTheme(),
      themeMode: _darkMode ? ThemeMode.dark : ThemeMode.light,
      home: _currentUser == null
          ? LoginScreen(onLogin: _login, errorMessage: _loginError)
          : _users.isEmpty
          ? const Scaffold(
              body: Center(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    CircularProgressIndicator(),
                    SizedBox(height: 16),
                    Text('Syncing with database...'),
                  ],
                ),
              ),
            )
          : HomeScreen(
              currentUser: _currentUser!,
              users: _users,
              darkMode: _darkMode,
              onLogout: _logout,
              onToggleDarkMode: _toggleDarkMode,
              onAddStudent: _addStudent,
              onAddAdmin: _addAdmin,
              onAddTeacher: _addTeacher,
              onUpdateAdminPermissions: _updateAdminPermissions,
              onBlockUser: _setUserBlocked,
              onDeleteUser: _deleteUser,
              onSendNotification: _sendNotification,
              onAssignExam: _assignExam,
              onDeleteExam: _deleteExam,
              onEditExamGrade: _editExamGrade,
              onChangePassword: _changePassword,
              onUpdateUser: _updateUser,
              advertisements: _allAdvertisements,
              onAddAdvertisement: _addAdvertisement,
              onUpdateAdvertisement: _updateAdvertisement,
              onDeleteAdvertisement: _deleteAdvertisement,
              onDeleteNotification: _deleteAnnouncement,
              onAddFee: _addFee,
              onDeleteFee: _deleteFee,
              onAddAttendance: _addAttendance,
              onDeleteAttendance: _deleteAttendance,
              fees: _allFees,
              attendance: _allAttendance,
              announcements: _allAnnouncements,
            ),
    );
  }
}

class LoginScreen extends StatefulWidget {
  final void Function(String username, String password) onLogin;
  final String? errorMessage;

  const LoginScreen({super.key, required this.onLogin, this.errorMessage});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen>
    with SingleTickerProviderStateMixin {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showPassword = false;
  late final AnimationController _entranceController;
  late final Animation<double> _backgroundShift;
  late final Animation<double> _cardFade;
  late final Animation<Offset> _cardSlide;
  late final Animation<double> _badgeScale;

  @override
  void initState() {
    super.initState();
    _entranceController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1500),
    )..forward();
    _backgroundShift = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.0, 1.0, curve: Curves.easeInOutCubic),
    );
    _cardFade = CurvedAnimation(
      parent: _entranceController,
      curve: const Interval(0.18, 0.72, curve: Curves.easeOut),
    );
    _cardSlide = Tween<Offset>(begin: const Offset(0, 0.08), end: Offset.zero)
        .animate(
          CurvedAnimation(
            parent: _entranceController,
            curve: const Interval(0.12, 0.7, curve: Curves.easeOutCubic),
          ),
        );
    _badgeScale = Tween<double>(begin: 0.86, end: 1).animate(
      CurvedAnimation(
        parent: _entranceController,
        curve: const Interval(0.25, 0.78, curve: Curves.elasticOut),
      ),
    );
  }

  @override
  void dispose() {
    _entranceController.dispose();
    _usernameController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedBuilder(
        animation: _entranceController,
        builder: (context, child) {
          final shift = _backgroundShift.value;
          return Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                colors: [appPrimaryColor, appAccentColor],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            child: Stack(
              children: [
                Positioned(
                  top: -90 + (24 * shift),
                  right: -40 + (18 * shift),
                  child: _AnimatedBackdropOrb(
                    size: 220,
                    color: Colors.white.withValues(alpha: 0.12),
                  ),
                ),
                Positioned(
                  bottom: -100 + (30 * (1 - shift)),
                  left: -55 + (20 * shift),
                  child: _AnimatedBackdropOrb(
                    size: 260,
                    color: Colors.white.withValues(alpha: 0.08),
                  ),
                ),
                child!,
              ],
            ),
          );
        },
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: FadeTransition(
              opacity: _cardFade,
              child: SlideTransition(
                position: _cardSlide,
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 450),
                  child: Card(
                    elevation: 18,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(28.0),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          ScaleTransition(
                            scale: _badgeScale,
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(20),
                              child: Image.asset(
                                'assets/wadajir main logo.jpg',
                                width: 120,
                                height: 120,
                                fit: BoxFit.cover,
                              ),
                            ),
                          ),
                          const SizedBox(height: 20),
                          TweenAnimationBuilder<double>(
                            tween: Tween(begin: 0.95, end: 1),
                            duration: const Duration(milliseconds: 700),
                            curve: Curves.easeOutCubic,
                            builder: (context, value, child) {
                              return Transform.scale(
                                scale: value,
                                child: Opacity(opacity: value, child: child),
                              );
                            },
                            child: Text(
                              'Wadajir Tuition Center',
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.bold,
                                color: appPrimaryColor,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          const Text(
                            'Secure login for admins, teachers, and registered students.',
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.black54,
                            ),
                          ),
                          const SizedBox(height: 24),
                          TextField(
                            controller: _usernameController,
                            decoration: const InputDecoration(
                              labelText: 'User ID',
                              hintText: 'Enter user ID, student ID, or name',
                              prefixIcon: Icon(Icons.person),
                            ),
                          ),
                          const SizedBox(height: 16),
                          TextField(
                            controller: _passwordController,
                            obscureText: !_showPassword,
                            decoration: InputDecoration(
                              labelText: 'Password',
                              prefixIcon: const Icon(Icons.lock),
                              suffixIcon: AnimatedSwitcher(
                                duration: const Duration(milliseconds: 220),
                                transitionBuilder: (child, animation) {
                                  return RotationTransition(
                                    turns: Tween<double>(
                                      begin: 0.85,
                                      end: 1,
                                    ).animate(animation),
                                    child: FadeTransition(
                                      opacity: animation,
                                      child: child,
                                    ),
                                  );
                                },
                                child: IconButton(
                                  key: ValueKey(_showPassword),
                                  icon: Icon(
                                    _showPassword
                                        ? Icons.visibility
                                        : Icons.visibility_off,
                                  ),
                                  onPressed: () => setState(
                                    () => _showPassword = !_showPassword,
                                  ),
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 28),
                          SizedBox(
                            width: double.infinity,
                            height: 52,
                            child: ElevatedButton(
                              onPressed: () {
                                widget.onLogin(
                                  _usernameController.text.trim(),
                                  _passwordController.text.trim(),
                                );
                              },
                              child: const Text('Login'),
                            ),
                          ),
                          const SizedBox(height: 16),
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 250),
                            switchInCurve: Curves.easeOut,
                            switchOutCurve: Curves.easeIn,
                            transitionBuilder: (child, animation) {
                              return SizeTransition(
                                sizeFactor: animation,
                                axisAlignment: -1,
                                child: FadeTransition(
                                  opacity: animation,
                                  child: child,
                                ),
                              );
                            },
                            child: widget.errorMessage == null
                                ? const SizedBox.shrink()
                                : Container(
                                    key: ValueKey(widget.errorMessage),
                                    width: double.infinity,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 14,
                                      vertical: 12,
                                    ),
                                    decoration: BoxDecoration(
                                      color: Colors.red.withValues(alpha: 0.08),
                                      borderRadius: BorderRadius.circular(14),
                                      border: Border.all(
                                        color: Colors.red.withValues(
                                          alpha: 0.2,
                                        ),
                                      ),
                                    ),
                                    child: Text(
                                      widget.errorMessage!,
                                      style: const TextStyle(color: Colors.red),
                                    ),
                                  ),
                          ),
                        ],
                      ),
                    ),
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

class _AnimatedBackdropOrb extends StatelessWidget {
  final double size;
  final Color color;

  const _AnimatedBackdropOrb({required this.size, required this.color});

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          boxShadow: [BoxShadow(color: color, blurRadius: 30, spreadRadius: 8)],
        ),
      ),
    );
  }
}

class HomeScreen extends StatefulWidget {
  final User currentUser;
  final List<User> users;
  final bool darkMode;
  final VoidCallback onLogout;
  final void Function(bool enabled) onToggleDarkMode;
  final User? Function(
    String name,
    String course, {
    String? password,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double feeAmount,
    String? feeMonth,
  })
  onAddStudent;
  final User? Function(
    String username,
    String password, {
    Set<Permission>? permissions,
  })
  onAddAdmin;
  final User? Function(
    String name, {
    String? course,
    String? phone,
    String? gender,
    String? address,
  })
  onAddTeacher;
  final void Function(String username, Set<Permission> permissions)
  onUpdateAdminPermissions;
  final void Function(String username, bool blocked) onBlockUser;
  final void Function(String username) onDeleteUser;
  final void Function(String username, String message, String senderUsername)
  onSendNotification;
  final void Function(String username, String title, String date, String grade)
  onAssignExam;
  final void Function(String examId) onDeleteExam;
  final void Function(String examId, String newGrade) onEditExamGrade;
  final void Function(User user, String newPassword) onChangePassword;
  final void Function(
    String username, {
    String? displayName,
    String? password,
    String? course,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double? feeAmount,
    String? feeMonth,
  })
  onUpdateUser;
  final List<Advertisement> advertisements;
  final void Function(
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  })
  onAddAdvertisement;
  final void Function(
    String id,
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  })
  onUpdateAdvertisement;
  final void Function(String id) onDeleteAdvertisement;
  final void Function(String id) onDeleteNotification;
  final void Function(
    String studentId,
    double totalAmount,
    double paidAmount,
    String date,
    String status, {
    String? studentName,
  })
  onAddFee;
  final void Function(String feeId) onDeleteFee;
  final void Function(String studentId, String date, String status)
  onAddAttendance;
  final void Function(String attendanceId) onDeleteAttendance;
  final List<FeeRecord> fees;
  final List<AttendanceRecord> attendance;
  final List<NotificationItem> announcements;

  const HomeScreen({
    super.key,
    required this.currentUser,
    required this.users,
    required this.darkMode,
    required this.onLogout,
    required this.onToggleDarkMode,
    required this.onAddStudent,
    required this.onAddTeacher,
    required this.onAddAdmin,
    required this.onUpdateAdminPermissions,
    required this.onBlockUser,
    required this.onDeleteUser,
    required this.onSendNotification,
    required this.onAssignExam,
    required this.onDeleteExam,
    required this.onEditExamGrade,
    required this.onChangePassword,
    required this.onUpdateUser,
    required this.advertisements,
    required this.onAddAdvertisement,
    required this.onUpdateAdvertisement,
    required this.onDeleteAdvertisement,
    required this.onDeleteNotification,
    required this.onAddFee,
    required this.onDeleteFee,
    required this.onAddAttendance,
    required this.onDeleteAttendance,
    required this.fees,
    required this.attendance,
    required this.announcements,
  });

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _DrawerTile extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _DrawerTile({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ListTile(
      leading: Icon(icon, color: selected ? appPrimaryColor : Colors.grey),
      title: Text(
        title,
        style: TextStyle(
          color: selected ? appPrimaryColor : Colors.black87,
          fontWeight: selected ? FontWeight.bold : FontWeight.normal,
        ),
      ),
      selected: selected,
      onTap: onTap,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
    );
  }
}

class AdminTeacherManagement extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final User? Function(
    String name, {
    String? course,
    String? phone,
    String? gender,
    String? address,
  })
  onAddTeacher;
  final void Function(String username) onDeleteUser;
  final void Function(
    String username, {
    String? displayName,
    String? password,
    String? phone,
    String? gender,
    String? address,
    double? feeAmount,
  })
  onUpdateUser;

  const AdminTeacherManagement({
    super.key,
    required this.users,
    required this.currentUser,
    required this.onAddTeacher,
    required this.onDeleteUser,
    required this.onUpdateUser,
  });

  @override
  State<AdminTeacherManagement> createState() => _AdminTeacherManagementState();
}

class _AdminTeacherManagementState extends State<AdminTeacherManagement> {
  final _nameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _addressController = TextEditingController();
  final _searchController = TextEditingController();
  String _selectedGender = 'Male';
  String _selectedCourse = courseOptions.first;
  String? _message;
  bool _isRegistering = false;
  String _searchQuery = '';

  void _registerTeacher() {
    final name = _nameController.text.trim();
    if (name.isEmpty) {
      setState(() => _message = 'Name is required.');
      return;
    }
    final teacher = widget.onAddTeacher(
      name,
      course: _selectedCourse,
      phone: _phoneController.text.trim().isNotEmpty
          ? _phoneController.text.trim()
          : null,
      gender: _selectedGender,
      address: _addressController.text.trim().isNotEmpty
          ? _addressController.text.trim()
          : null,
    );
    if (teacher != null) {
      _nameController.clear();
      _phoneController.clear();
      _addressController.clear();
      setState(() {
        _message = 'Teacher registered successfully!';
        _isRegistering = false;
      });
    } else {
      setState(() => _message = 'Registration failed.');
    }
  }

  void _showEditTeacherDialog(User teacher) {
    final nameController = TextEditingController(
      text: teacher.displayName ?? '',
    );
    final phoneController = TextEditingController(text: teacher.phone ?? '');
    final addressController = TextEditingController(
      text: teacher.address ?? '',
    );
    final passwordController = TextEditingController();
    String selectedGender = teacher.gender ?? 'Male';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit Teacher: ${teacher.username}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPrettyField(
                  controller: nameController,
                  label: 'Name',
                  icon: Icons.person,
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: phoneController,
                  label: 'Phone',
                  icon: Icons.phone,
                ),
                const SizedBox(height: 12),
                _buildPrettyDropdown(
                  value: selectedGender,
                  items: const ['Male', 'Female'],
                  label: 'Gender',
                  icon: Icons.wc,
                  onChanged: (value) =>
                      setDialogState(() => selectedGender = value!),
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: addressController,
                  label: 'Address',
                  icon: Icons.location_on,
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: passwordController,
                  label: 'New Password',
                  icon: Icons.lock,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.onUpdateUser(
                  teacher.username,
                  displayName: nameController.text.trim(),
                  phone: phoneController.text.trim(),
                  gender: selectedGender,
                  address: addressController.text.trim(),
                  password: passwordController.text.trim().isNotEmpty
                      ? passwordController.text.trim()
                      : null,
                );
                Navigator.pop(context);
                setState(() {});
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text(
          'Are you sure you want to delete ${user.displayName ?? user.username}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onDeleteUser(user.username);
              Navigator.pop(context);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final teachers = widget.users
        .where(
          (user) =>
              user.role == UserRole.teacher &&
              (user.displayName ?? user.username).toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ),
        )
        .toList();

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.all(16.0),
          child: Row(
            children: [
              Expanded(
                child: _buildPrettyField(
                  controller: _searchController,
                  label: 'Search teachers...',
                  icon: Icons.search,
                ),
              ),
              const SizedBox(width: 12),
              ElevatedButton.icon(
                onPressed: () =>
                    setState(() => _isRegistering = !_isRegistering),
                icon: Icon(_isRegistering ? Icons.close : Icons.add),
                label: Text(_isRegistering ? 'Cancel' : 'Add Teacher'),
              ),
            ],
          ),
        ),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_isRegistering) ...[
                  _buildRegistrationForm(),
                  const SizedBox(height: 24),
                ],
                const Text(
                  'Teachers List',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 12),
                _buildTeacherTable(teachers),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildRegistrationForm() {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: SizedBox(
          width: double.infinity,
          child: Column(
            children: [
              _buildPrettyField(
                controller: _nameController,
                label: 'Full Name',
                icon: Icons.person,
              ),
              const SizedBox(height: 16),
              Row(
                children: [
                  Expanded(
                    child: _buildPrettyField(
                      controller: _phoneController,
                      label: 'Phone',
                      icon: Icons.phone,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: _buildPrettyDropdown(
                      value: _selectedGender,
                      items: const ['Male', 'Female'],
                      label: 'Gender',
                      icon: Icons.wc,
                      onChanged: (v) => setState(() => _selectedGender = v!),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _buildPrettyDropdown(
                value: _selectedCourse,
                items: courseOptions,
                label: 'Subject/Course',
                icon: Icons.book,
                onChanged: (v) => setState(() => _selectedCourse = v!),
              ),
              const SizedBox(height: 16),
              _buildPrettyField(
                controller: _addressController,
                label: 'Address',
                icon: Icons.location_on,
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 50,
                child: ElevatedButton(
                  onPressed: _registerTeacher,
                  child: const Text('Add Teacher'),
                ),
              ),
              if (_message != null) ...[
                const SizedBox(height: 12),
                Text(
                  _message!,
                  style: TextStyle(
                    color: _message!.contains('failed')
                        ? Colors.red
                        : Colors.green,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeacherTable(List<User> teachers) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: DataTable(
          columns: const [
            DataColumn(label: Text('ID')),
            DataColumn(label: Text('Name')),
            DataColumn(label: Text('Subject')),
            DataColumn(label: Text('Phone')),
            DataColumn(label: Text('Actions')),
          ],
          rows: teachers.map((t) {
            return DataRow(
              cells: [
                DataCell(Text(t.username)),
                DataCell(Text(t.displayName ?? '-')),
                DataCell(Text(t.course ?? '-')),
                DataCell(Text(t.phone ?? '-')),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(Icons.edit, color: Colors.blue),
                        onPressed: () => _showEditTeacherDialog(t),
                      ),
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () => _showDeleteConfirmation(t),
                      ),
                    ],
                  ),
                ),
              ],
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildPrettyField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    int maxLines = 1,
  }) {
    return TextField(
      controller: controller,
      maxLines: maxLines,
      onChanged: (v) {
        if (controller == _searchController) setState(() => _searchQuery = v);
      },
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: appPrimaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }

  Widget _buildPrettyDropdown({
    required String value,
    required List<String> items,
    required String label,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(i)))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: appPrimaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.grey.shade50,
      ),
    );
  }
}

class AdminAccountManagement extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final User? Function(
    String username,
    String password, {
    Set<Permission>? permissions,
  })
  onAddAdmin;
  final void Function(String username) onDeleteUser;
  final void Function(String username, Set<Permission> permissions)
  onUpdateAdminPermissions;

  const AdminAccountManagement({
    super.key,
    required this.users,
    required this.currentUser,
    required this.onAddAdmin,
    required this.onDeleteUser,
    required this.onUpdateAdminPermissions,
  });

  @override
  State<AdminAccountManagement> createState() => _AdminAccountManagementState();
}

class _AdminAccountManagementState extends State<AdminAccountManagement> {
  final _usernameController = TextEditingController();
  final _passwordController = TextEditingController();
  String? _message;

  void _registerAdmin() {
    final username = _usernameController.text.trim();
    final password = _passwordController.text.trim();
    if (username.isEmpty || password.isEmpty) {
      setState(() => _message = 'Username and password required.');
      return;
    }
    final admin = widget.onAddAdmin(username, password);
    if (admin != null) {
      _usernameController.clear();
      _passwordController.clear();
      setState(() => _message = 'Admin registered successfully!');
    } else {
      setState(() => _message = 'Username already exists.');
    }
  }

  void _showPermissionsDialog(User admin) {
    final currentPermissions = Set<Permission>.from(admin.permissions);
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Permissions: ${admin.username}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: Permission.values.map((p) {
                return CheckboxListTile(
                  title: Text(p.name.replaceAll(RegExp(r'(?=[A-Z])'), ' ')),
                  value: currentPermissions.contains(p),
                  onChanged: (val) {
                    setDialogState(() {
                      if (val == true) {
                        currentPermissions.add(p);
                      } else {
                        currentPermissions.remove(p);
                      }
                    });
                  },
                );
              }).toList(),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.onUpdateAdminPermissions(
                  admin.username,
                  currentPermissions,
                );
                Navigator.pop(context);
                setState(() {});
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final admins = widget.users.where((u) => u.role == UserRole.admin).toList();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Add New Admin',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  TextField(
                    controller: _usernameController,
                    decoration: const InputDecoration(labelText: 'Username'),
                  ),
                  TextField(
                    controller: _passwordController,
                    obscureText: true,
                    decoration: const InputDecoration(labelText: 'Password'),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _registerAdmin,
                      child: const Text('Add Admin'),
                    ),
                  ),
                  if (_message != null) ...[
                    const SizedBox(height: 12),
                    Text(
                      _message!,
                      style: TextStyle(
                        color: _message!.contains('successfully')
                            ? Colors.green
                            : Colors.red,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const SizedBox(height: 32),
          const Text(
            'Admin Accounts',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ...admins.map(
            (admin) => Card(
              child: ListTile(
                title: Text(admin.username),
                subtitle: Text('Permissions: ${admin.permissions.length}'),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    IconButton(
                      icon: const Icon(Icons.security, color: Colors.blue),
                      onPressed: () => _showPermissionsDialog(admin),
                    ),
                    if (admin.username != widget.currentUser.username)
                      IconButton(
                        icon: const Icon(Icons.delete, color: Colors.red),
                        onPressed: () {
                          widget.onDeleteUser(admin.username);
                          setState(() {});
                        },
                      ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _HomeScreenState extends State<HomeScreen> {
  // New logic below
  @override
  void didUpdateWidget(HomeScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.announcements.length > oldWidget.announcements.length) {
      final oldIds = oldWidget.announcements.map((e) => e.id).toSet();
      for (final note in widget.announcements) {
        if (!oldIds.contains(note.id)) {
          final t = note.targetId ?? '';
          if (t == 'all' || t == widget.currentUser.username) {
            WidgetsBinding.instance.addPostFrameCallback((_) {
              _showNotificationBanner(note);
            });
          }
        }
      }
    }
  }

  void _showNotificationBanner(NotificationItem item) {
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (context) => Positioned(
        top: MediaQuery.of(context).padding.top + 10,
        left: 10,
        right: 10,
        child: Material(
          color: Colors.transparent,
          child: TweenAnimationBuilder<double>(
            tween: Tween(begin: -80.0, end: 0.0),
            duration: const Duration(milliseconds: 600),
            curve: Curves.easeOutBack,
            builder: (context, val, child) =>
                Transform.translate(offset: Offset(0, val), child: child),
            child: Container(
              padding: const EdgeInsets.all(15),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.1),
                    blurRadius: 10,
                    offset: const Offset(0, 4),
                  ),
                ],
                border: Border.all(color: Colors.blue.shade100),
              ),
              child: Row(
                children: [
                  const CircleAvatar(
                    backgroundColor: Colors.blue,
                    child: Icon(Icons.campaign, color: Colors.white, size: 20),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Text(
                          'NEW ANNOUNCEMENT',
                          style: TextStyle(
                            fontSize: 10,
                            fontWeight: FontWeight.bold,
                            color: Colors.blue,
                          ),
                        ),
                        Text(
                          item.message,
                          style: const TextStyle(fontWeight: FontWeight.bold),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close, size: 20),
                    onPressed: () => entry.remove(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );

    overlay.insert(entry);
    Future.delayed(const Duration(seconds: 4), () {
      if (entry.mounted) entry.remove();
    });
  }

  int _selectedIndex = 0;

  int? _getBottomBarIndex(int pageIndex, UserRole role) {
    if (role != UserRole.admin) return pageIndex;
    switch (pageIndex) {
      case 0:
        return 0; // Home
      case 3:
        return 1; // Notify
      case 4:
        return 2; // Exams
      case 5:
        return 3; // Settings
      default:
        return 0; // Highlight Home for sub-pages
    }
  }

  void _onBottomBarTapped(int bottomIndex, UserRole role) {
    setState(() {
      if (role != UserRole.admin) {
        _selectedIndex = bottomIndex;
      } else {
        switch (bottomIndex) {
          case 0:
            _selectedIndex = 0;
            break;
          case 1:
            _selectedIndex = 3;
            break; // Notify
          case 2:
            _selectedIndex = 4;
            break; // Exams
          case 3:
            _selectedIndex = 5;
            break; // Settings
        }
      }
      // Notification read logic
      if (bottomIndex == (role == UserRole.admin ? 1 : 2)) {
        for (final note in widget.currentUser.notifications) {
          note.read = true;
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final currentUser = widget.currentUser;
    List<Widget> pages;
    if (currentUser.role == UserRole.admin) {
      pages = [
        AdminDashboard(
          users: widget.users,
          advertisements: widget.advertisements,
          fees: widget.fees,
          attendance: widget.attendance,
          announcements: widget.announcements,
          onAddAdvertisement: widget.onAddAdvertisement,
          onUpdateAdvertisement: widget.onUpdateAdvertisement,
          onDeleteAdvertisement: widget.onDeleteAdvertisement,
          onDeleteNotification: widget.onDeleteNotification,
          onNavigate: (index) => setState(() => _selectedIndex = index),
        ),
        AdminStudentManagement(
          users: widget.users,
          currentUser: currentUser,
          onAddStudent: widget.onAddStudent,
          onBlockUser: widget.onBlockUser,
          onDeleteUser: widget.onDeleteUser,
          onUpdateUser: widget.onUpdateUser,
          onAddFee: widget.onAddFee,
        ),
        AdminFees(
          users: widget.users,
          currentUser: currentUser,
          fees: widget.fees,
          onAddFee: widget.onAddFee,
          onDeleteFee: widget.onDeleteFee,
        ),
        AdminNotifications(
          users: widget.users,
          currentUser: currentUser,
          onSendNotification: widget.onSendNotification,
          onDeleteNotification: widget.onDeleteNotification,
        ),
        AdminExams(
          users: widget.users,
          currentUser: currentUser,
          onAssignExam: widget.onAssignExam,
          onDeleteExam: widget.onDeleteExam,
          onEditExamGrade: widget.onEditExamGrade,
        ),
        AdminAttendance(
          users: widget.users,
          currentUser: currentUser,
          attendance: widget.attendance,
          onAddAttendance: widget.onAddAttendance,
          onDeleteAttendance: widget.onDeleteAttendance,
        ),
        AdminTeacherManagement(
          users: widget.users,
          currentUser: currentUser,
          onAddTeacher: widget.onAddTeacher,
          onDeleteUser: widget.onDeleteUser,
          onUpdateUser: widget.onUpdateUser,
        ),
        AdminAccountManagement(
          users: widget.users,
          currentUser: currentUser,
          onAddAdmin: widget.onAddAdmin,
          onDeleteUser: widget.onDeleteUser,
          onUpdateAdminPermissions: widget.onUpdateAdminPermissions,
        ),
        SettingsScreen(
          user: currentUser,
          users: widget.users,
          darkMode: widget.darkMode,
          onToggleDarkMode: widget.onToggleDarkMode,
          onChangePassword: widget.onChangePassword,
        ),
      ];
    } else if (currentUser.role == UserRole.teacher) {
      pages = [
        TeacherDashboard(
          currentUser: currentUser,
          users: widget.users,
          onNavigate: (index) => setState(() => _selectedIndex = index),
        ),
        AdminExams(
          users: widget.users,
          currentUser: currentUser,
          onAssignExam: widget.onAssignExam,
          onDeleteExam: widget.onDeleteExam,
          onEditExamGrade: widget.onEditExamGrade,
        ),
        AdminAttendance(
          users: widget.users,
          currentUser: currentUser,
          attendance: widget.attendance,
          onAddAttendance: widget.onAddAttendance,
          onDeleteAttendance: widget.onDeleteAttendance,
        ),
        AdminNotifications(
          users: widget.users,
          currentUser: currentUser,
          onSendNotification: widget.onSendNotification,
          onDeleteNotification: widget.onDeleteNotification,
        ),
        SettingsScreen(
          user: currentUser,
          users: widget.users,
          darkMode: widget.darkMode,
          onToggleDarkMode: widget.onToggleDarkMode,
          onChangePassword: widget.onChangePassword,
        ),
      ];
    } else {
      pages = [
        StudentDashboard(
          currentUser: currentUser,
          advertisements: widget.advertisements,
          attendance: widget.attendance,
          onNavigate: (index) => setState(() => _selectedIndex = index),
        ),
        StudentExams(currentUser: currentUser),
        StudentNotifications(currentUser: currentUser),
        StudentAttendanceHistory(
          currentUser: currentUser,
          attendance: widget.attendance,
        ),
        SettingsScreen(
          user: currentUser,
          users: widget.users,
          darkMode: widget.darkMode,
          onToggleDarkMode: widget.onToggleDarkMode,
          onChangePassword: widget.onChangePassword,
        ),
      ];
    }

    final unreadCount = currentUser.notifications
        .where((note) => !note.read)
        .length;
    final labels = currentUser.role == UserRole.admin
        ? [
            'Home',
            'Notify${unreadCount > 0 ? ' ($unreadCount)' : ''}',
            'Exams',
            'Settings',
          ]
        : currentUser.role == UserRole.teacher
        ? [
            'Home',
            'Exams',
            'Attendance',
            'Notify${unreadCount > 0 ? ' ($unreadCount)' : ''}',
            'Settings',
          ]
        : [
            'Home',
            'Exams',
            'Notifications${unreadCount > 0 ? ' ($unreadCount)' : ''}',
            'Attendance',
            'Settings',
          ];

    final icons = currentUser.role == UserRole.admin
        ? [Icons.dashboard, Icons.notifications, Icons.school, Icons.settings]
        : currentUser.role == UserRole.teacher
        ? [
            Icons.dashboard,
            Icons.quiz,
            Icons.event_available,
            Icons.notifications,
            Icons.settings,
          ]
        : [
            Icons.dashboard,
            Icons.school,
            Icons.notifications,
            Icons.fact_check,
            Icons.settings,
          ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          '${currentUser.role == UserRole.admin
              ? 'Admin'
              : currentUser.role == UserRole.teacher
              ? 'Teacher'
              : 'Student'} Dashboard',
        ),
        actions: [
          if (currentUser.role == UserRole.admin)
            IconButton(
              onPressed: () async {
                await FirebaseFirestore.instance.clearPersistence();
                if (context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'System cache cleared. Please restart the app.',
                      ),
                    ),
                  );
                }
              },
              icon: const Icon(Icons.cleaning_services_rounded),
              tooltip: 'Clear Cache',
            ),
          IconButton(
            onPressed: widget.onLogout,
            icon: const Icon(Icons.logout),
          ),
        ],
      ),
      drawer: currentUser.role == UserRole.admin
          ? Drawer(
              child: ListView(
                padding: EdgeInsets.zero,
                children: [
                  DrawerHeader(
                    decoration: BoxDecoration(color: appPrimaryColor),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const CircleAvatar(
                          radius: 30,
                          backgroundColor: Colors.white,
                          child: Icon(
                            Icons.admin_panel_settings,
                            size: 35,
                            color: Color(0xFF0D47A1),
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          currentUser.displayName ?? 'Administrator',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 18,
                          ),
                        ),
                        Text(
                          currentUser.username,
                          style: const TextStyle(
                            color: Colors.white70,
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                  _DrawerTile(
                    title: 'Dashboard',
                    icon: Icons.dashboard,
                    selected: _selectedIndex == 0,
                    onTap: () {
                      setState(() => _selectedIndex = 0);
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerTile(
                    title: 'Students',
                    icon: Icons.school,
                    selected: _selectedIndex == 1,
                    onTap: () {
                      setState(() => _selectedIndex = 1);
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerTile(
                    title: 'Fees',
                    icon: Icons.attach_money,
                    selected: _selectedIndex == 2,
                    onTap: () {
                      setState(() => _selectedIndex = 2);
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerTile(
                    title: 'Teachers',
                    icon: Icons.person,
                    selected: _selectedIndex == 6,
                    onTap: () {
                      setState(() => _selectedIndex = 6);
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerTile(
                    title: 'Attendance',
                    icon: Icons.fact_check,
                    selected: _selectedIndex == 5,
                    onTap: () {
                      setState(() => _selectedIndex = 5);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(),
                  _DrawerTile(
                    title: 'Notifications',
                    icon: Icons.notifications,
                    selected: _selectedIndex == 3,
                    onTap: () {
                      setState(() => _selectedIndex = 3);
                      Navigator.pop(context);
                    },
                  ),
                  _DrawerTile(
                    title: 'Exams',
                    icon: Icons.quiz,
                    selected: _selectedIndex == 4,
                    onTap: () {
                      setState(() => _selectedIndex = 4);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(),
                  _DrawerTile(
                    title: 'Exams',
                    icon: Icons.quiz,
                    selected: _selectedIndex == 4,
                    onTap: () {
                      setState(() => _selectedIndex = 4);
                      Navigator.pop(context);
                    },
                  ),
                  const Divider(),
                  if (currentUser.permissions.contains(
                        Permission.manageAdmins,
                      ) ||
                      currentUser.username == 'admin')
                    _DrawerTile(
                      title: 'Admin Accounts',
                      icon: Icons.admin_panel_settings,
                      selected: _selectedIndex == 7,
                      onTap: () {
                        setState(() => _selectedIndex = 7);
                        Navigator.pop(context);
                      },
                    ),
                  _DrawerTile(
                    title: 'Settings',
                    icon: Icons.settings,
                    selected: _selectedIndex == 8,
                    onTap: () {
                      setState(() => _selectedIndex = 8);
                      Navigator.pop(context);
                    },
                  ),
                ],
              ),
            )
          : null,
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _getBottomBarIndex(_selectedIndex, currentUser.role) ?? 0,
        onTap: (index) => _onBottomBarTapped(index, currentUser.role),
        items: List.generate(
          labels.length,
          (index) => BottomNavigationBarItem(
            icon: Icon(icons[index]),
            label: labels[index],
          ),
        ),
      ),
    );
  }
}

class InfoCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const InfoCard({
    super.key,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 32, color: color),
            const SizedBox(height: 8),
            Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 4),
            Text(
              value,
              style: TextStyle(
                color: Colors.grey.shade700,
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class TeacherDashboard extends StatelessWidget {
  final User currentUser;
  final List<User> users;
  final Function(int) onNavigate;

  const TeacherDashboard({
    super.key,
    required this.currentUser,
    required this.users,
    required this.onNavigate,
  });

  @override
  Widget build(BuildContext context) {
    final students = visibleStudentsFor(currentUser, users);
    return SingleChildScrollView(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Teacher Portal',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: appPrimaryColor,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Welcome back, ${currentUser.displayName ?? currentUser.username}',
          ),
          Text(
            'Course: ${currentUser.course ?? 'Not assigned'}',
            style: TextStyle(color: Colors.grey.shade700),
          ),
          const SizedBox(height: 20),
          LayoutBuilder(
            builder: (context, constraints) {
              final columns = constraints.maxWidth > 900
                  ? 4
                  : constraints.maxWidth > 520
                  ? 2
                  : 1;
              return GridView.count(
                crossAxisCount: columns,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                mainAxisSpacing: 12,
                crossAxisSpacing: 12,
                childAspectRatio: columns == 1 ? 3.8 : 2.5,
                children: [
                  _buildTeacherActionCard(
                    title: 'My Students',
                    value: students.length.toString(),
                    icon: Icons.groups,
                    color: Colors.blue,
                    onTap: () => _showTeacherStudentsDialog(context, students),
                  ),
                  _buildTeacherActionCard(
                    title: 'Assign Exams',
                    icon: Icons.quiz,
                    color: Colors.purple,
                    onTap: () => onNavigate(1),
                  ),
                  _buildTeacherActionCard(
                    title: 'Attendance',
                    icon: Icons.event_available,
                    color: Colors.green,
                    onTap: () => onNavigate(2),
                  ),
                  _buildTeacherActionCard(
                    title: 'Settings',
                    icon: Icons.settings,
                    color: Colors.blueGrey,
                    onTap: () => onNavigate(4),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 24),
          _buildTeacherStudentList(students),
        ],
      ),
    );
  }

  Widget _buildTeacherActionCard({
    required String title,
    String? value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Card(
        elevation: 4,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              CircleAvatar(
                radius: 20,
                backgroundColor: color.withValues(alpha: 0.12),
                child: Icon(icon, size: 22, color: color),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (value != null)
                      Text(
                        value,
                        style: TextStyle(
                          color: color,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTeacherStudentList(List<User> students) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'My Students',
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            if (students.isEmpty)
              const Text('No students match your assigned course yet.')
            else
              ...students.map(
                (student) => ListTile(
                  dense: true,
                  contentPadding: EdgeInsets.zero,
                  leading: const CircleAvatar(child: Icon(Icons.person)),
                  title: Text(student.displayName ?? student.username),
                  subtitle: Text(
                    '${student.username} - ${student.course ?? '-'}',
                  ),
                  trailing: Text(student.phone ?? '-'),
                ),
              ),
          ],
        ),
      ),
    );
  }

  void _showTeacherStudentsDialog(BuildContext context, List<User> students) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('My Students'),
        content: SizedBox(
          width: 720,
          child: students.isEmpty
              ? const Text('No students match your assigned course yet.')
              : SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: DataTable(
                    columns: const [
                      DataColumn(label: Text('ID')),
                      DataColumn(label: Text('Name')),
                      DataColumn(label: Text('Course')),
                      DataColumn(label: Text('Phone')),
                    ],
                    rows: students
                        .map(
                          (student) => DataRow(
                            cells: [
                              DataCell(Text(student.username)),
                              DataCell(Text(student.displayName ?? '-')),
                              DataCell(Text(student.course ?? '-')),
                              DataCell(Text(student.phone ?? '-')),
                            ],
                          ),
                        )
                        .toList(),
                  ),
                ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Close'),
          ),
        ],
      ),
    );
  }
}

class AdminDashboard extends StatelessWidget {
  final List<User> users;
  final List<Advertisement> advertisements;
  final List<FeeRecord> fees;
  final List<AttendanceRecord> attendance;
  final List<NotificationItem> announcements;
  final void Function(
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  })
  onAddAdvertisement;
  final void Function(
    String id,
    String title,
    String description,
    String course,
    String animationType, {
    String? imageUrl,
  })
  onUpdateAdvertisement;
  final void Function(String id) onDeleteAdvertisement;
  final void Function(String id) onDeleteNotification;
  final void Function(int index) onNavigate;

  AdminDashboard({
    super.key,
    required this.users,
    required this.advertisements,
    required this.fees,
    required this.attendance,
    required this.announcements,
    required this.onAddAdvertisement,
    required this.onUpdateAdvertisement,
    required this.onDeleteAdvertisement,
    required this.onDeleteNotification,
    required this.onNavigate,
  });

  final GlobalKey _adsKey = GlobalKey();

  @override
  Widget build(BuildContext context) {
    final students = users
        .where((user) => user.role == UserRole.student)
        .toList();
    final teachers = users
        .where((user) => user.role == UserRole.teacher)
        .toList();
    final totalStudents = students.length;
    final totalTeachers = teachers.length;
    final totalAdmins = users
        .where((user) => user.role == UserRole.admin)
        .length;
    final compStudents = users
        .where(
          (u) => u.role == UserRole.student && (u.course ?? '') == 'Computer',
        )
        .length;
    final healthStudents = users
        .where(
          (u) =>
              u.role == UserRole.student &&
              (u.course ?? '') != 'Computer' &&
              (u.course ?? '') != 'English',
        )
        .length;
    final engStudents = users
        .where(
          (u) => u.role == UserRole.student && (u.course ?? '') == 'English',
        )
        .length;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome back! 👋',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey.shade800,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            'Here is today\'s overview',
            style: TextStyle(color: Colors.grey.shade600),
          ),
          const SizedBox(height: 24),
          _buildStatGrid(
            totalStudents,
            totalTeachers,
            totalAdmins,
            fees: fees,
            attendance: attendance,
            allUsers: users,
          ),
          const SizedBox(height: 32),
          Container(key: _adsKey, child: _buildAdSection(context)),
          const SizedBox(height: 32),
          const Text(
            'Platform Analytics',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 16),
          _buildCharts(
            totalStudents,
            totalTeachers,
            totalAdmins,
            compStudents,
            healthStudents,
            engStudents,
          ),
        ],
      ),
    );
  }

  Widget _buildAdSection(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Promotions & Ads',
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            ElevatedButton.icon(
              onPressed: () => _showAdDialog(context),
              icon: const Icon(Icons.add),
              label: const Text('New Ad'),
            ),
          ],
        ),
        const SizedBox(height: 16),
        if (advertisements.isEmpty)
          _buildFallbackAds()
        else
          SizedBox(
            height: 180,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: advertisements.length,
              itemBuilder: (context, index) {
                final ad = advertisements[index];
                return _PulseAdCard(
                  ad: ad,
                  onUpdate: () => _showAdDialog(context, ad: ad),
                  onDelete: () => onDeleteAdvertisement(ad.id),
                );
              },
            ),
          ),
      ],
    );
  }

  Widget _buildFallbackAds() {
    final fallbacks = [
      Advertisement(
        id: 'f1',
        title: 'Computer Science',
        description: 'Master IT with our expert courses.',
        course: 'Computer',
        animationType: 'fade',
      ),
      Advertisement(
        id: 'f2',
        title: 'Health & Medical',
        description: 'Healthcare training for the future.',
        course: 'Health',
        animationType: 'fade',
      ),
      Advertisement(
        id: 'f3',
        title: 'English Language',
        description: 'Improve communication & grammar.',
        course: 'English',
        animationType: 'fade',
      ),
      Advertisement(
        id: 'f4',
        title: 'Primary School',
        description: 'Foundational learning for kids.',
        course: 'Primary school',
        animationType: 'fade',
      ),
    ];
    return SizedBox(
      height: 180,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: fallbacks.length,
        itemBuilder: (context, index) {
          final ad = fallbacks[index];
          return _PulseAdCard(ad: ad, isSample: true);
        },
      ),
    );
  }

  void _showAdDialog(BuildContext context, {Advertisement? ad}) {
    final titleC = TextEditingController(text: ad?.title);
    final descC = TextEditingController(text: ad?.description);
    String selectedCourse = ad?.course ?? 'General';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text(ad == null ? 'Add Advertisement' : 'Edit Advertisement'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: titleC,
                  decoration: const InputDecoration(labelText: 'Title'),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: descC,
                  decoration: const InputDecoration(labelText: 'Description'),
                ),
                const SizedBox(height: 8),
                DropdownButtonFormField<String>(
                  initialValue: courseOptions.contains(selectedCourse)
                      ? selectedCourse
                      : (selectedCourse == 'General'
                            ? 'General'
                            : courseOptions.first),
                  decoration: const InputDecoration(labelText: 'Target Course'),
                  items: ['General', ...courseOptions]
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setDialogState(() => selectedCourse = v!),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                if (titleC.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Title is required')),
                  );
                  return;
                }

                if (ad == null) {
                  onAddAdvertisement(
                    titleC.text.trim(),
                    descC.text.trim(),
                    selectedCourse,
                    'fade',
                  );
                } else {
                  onUpdateAdvertisement(
                    ad.id,
                    titleC.text.trim(),
                    descC.text.trim(),
                    selectedCourse,
                    'fade',
                  );
                }
                Navigator.pop(context);
              },
              child: Text(ad == null ? 'Add' : 'Update'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatGrid(
    int students,
    int teachers,
    int admins, {
    required List<FeeRecord> fees,
    required List<AttendanceRecord> attendance,
    required List<User> allUsers,
  }) {
    final totalExams = allUsers.fold<int>(0, (sum, u) => sum + u.exams.length);
    final presentToday = attendance.where((r) {
      final today = DateTime.now().toIso8601String().split('T')[0];
      return r.date == today && r.status == 'Present';
    }).length;
    final latestFeeByStudent = <String, FeeRecord>{};
    for (final fee in fees) {
      final existing = latestFeeByStudent[fee.studentId];
      if (existing == null || fee.date.compareTo(existing.date) > 0) {
        latestFeeByStudent[fee.studentId] = fee;
      }
    }
    final paidStudents = latestFeeByStudent.values
        .where((f) => f.status == 'Paid')
        .length;
    final unpaidStudents = latestFeeByStudent.values
        .where((f) => f.status == 'Unpaid')
        .length;
    final totalNotifications = announcements.length;
    return LayoutBuilder(
      builder: (context, constraints) {
        final crossAxisCount = constraints.maxWidth > 900
            ? 4
            : (constraints.maxWidth > 600 ? 2 : 1);
        return GridView.count(
          crossAxisCount: crossAxisCount,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          childAspectRatio: 1.6,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          children: [
            _buildAnimatedStatCard(
              'Students',
              students.toString(),
              Icons.people,
              Colors.blue,
              0,
              onTap: () => onNavigate(1),
            ),
            _buildAnimatedStatCard(
              'Fees',
              '$paidStudents paid / $unpaidStudents unpaid',
              Icons.payments,
              Colors.teal,
              1,
              onTap: () => onNavigate(2),
            ),
            _buildAnimatedStatCard(
              'Exams',
              totalExams.toString(),
              Icons.quiz,
              Colors.purple,
              2,
              onTap: () => onNavigate(4),
            ),
            _buildAnimatedStatCard(
              'Attendance',
              '$presentToday present today',
              Icons.fact_check,
              Colors.green,
              3,
              onTap: () => onNavigate(5),
            ),
            _buildAnimatedStatCard(
              'Notices',
              totalNotifications.toString(),
              Icons.notifications_active,
              Colors.orange,
              4,
              onTap: () => onNavigate(3),
            ),
            _buildAnimatedStatCard(
              'Teachers',
              teachers.toString(),
              Icons.school,
              Colors.indigo,
              5,
              onTap: () => onNavigate(6),
            ),
            _buildAnimatedStatCard(
              'Admins',
              admins.toString(),
              Icons.admin_panel_settings,
              Colors.red,
              6,
              onTap: () => onNavigate(7),
            ),
            _buildAnimatedStatCard(
              'Ads',
              advertisements.length.toString(),
              Icons.campaign,
              Colors.amber,
              7,
              onTap: () {
                Scrollable.ensureVisible(
                  _adsKey.currentContext!,
                  duration: const Duration(milliseconds: 500),
                  curve: Curves.easeInOut,
                );
              },
            ),
          ],
        );
      },
    );
  }

  Widget _buildAnimatedStatCard(
    String title,
    String value,
    IconData icon,
    Color color,
    int index, {
    VoidCallback? onTap,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.0, end: 1.0),
      duration: Duration(milliseconds: 400 + (index * 100)),
      curve: Curves.easeOutBack,
      builder: (context, val, child) {
        return Transform.scale(
          scale: val,
          child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
        );
      },
      child: _DashboardCard(
        title: title,
        value: value,
        icon: icon,
        color: color,
        onTap: onTap,
      ),
    );
  }

  Widget _buildCharts(
    int totalStudents,
    int totalTeachers,
    int totalAdmins,
    int comp,
    int health,
    int eng,
  ) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const Text(
              'User Distribution',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18),
            ),
            const SizedBox(height: 24),
            SizedBox(
              height: 300,
              child: Row(
                children: [
                  Expanded(
                    flex: 1,
                    child: PieChart(
                      PieChartData(
                        sections: [
                          PieChartSectionData(
                            value: totalStudents.toDouble(),
                            title: 'Students',
                            color: Colors.blue,
                            radius: 60,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PieChartSectionData(
                            value: totalTeachers.toDouble(),
                            title: 'Teachers',
                            color: Colors.green,
                            radius: 60,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          PieChartSectionData(
                            value: totalAdmins.toDouble(),
                            title: 'Admins',
                            color: Colors.red,
                            radius: 60,
                            titleStyle: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                        centerSpaceRadius: 60,
                        sectionsSpace: 4,
                      ),
                    ),
                  ),
                  const SizedBox(width: 32),
                  Expanded(
                    flex: 1,
                    child: BarChart(
                      BarChartData(
                        alignment: BarChartAlignment.spaceAround,
                        maxY:
                            [
                              comp,
                              health,
                              eng,
                            ].reduce((a, b) => a > b ? a : b).toDouble() +
                            5,
                        titlesData: FlTitlesData(
                          bottomTitles: AxisTitles(
                            sideTitles: SideTitles(
                              showTitles: true,
                              getTitlesWidget: (val, meta) {
                                String text = '';
                                switch (val.toInt()) {
                                  case 0:
                                    text = 'Comp';
                                    break;
                                  case 1:
                                    text = 'Health';
                                    break;
                                  case 2:
                                    text = 'Eng';
                                    break;
                                }
                                return Padding(
                                  padding: const EdgeInsets.only(top: 8.0),
                                  child: Text(
                                    text,
                                    style: const TextStyle(
                                      fontSize: 10,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                        ),
                        barGroups: [
                          BarChartGroupData(
                            x: 0,
                            barRods: [
                              BarChartRodData(
                                toY: comp.toDouble(),
                                color: Colors.blue,
                                width: 20,
                              ),
                            ],
                          ),
                          BarChartGroupData(
                            x: 1,
                            barRods: [
                              BarChartRodData(
                                toY: health.toDouble(),
                                color: Colors.pink,
                                width: 20,
                              ),
                            ],
                          ),
                          BarChartGroupData(
                            x: 2,
                            barRods: [
                              BarChartRodData(
                                toY: eng.toDouble(),
                                color: Colors.purple,
                                width: 20,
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
          ],
        ),
      ),
    );
  }
}

class _PulseAdCard extends StatelessWidget {
  final Advertisement ad;
  final bool isSample;
  final VoidCallback? onUpdate;
  final VoidCallback? onDelete;

  const _PulseAdCard({
    required this.ad,
    this.isSample = false,
    this.onUpdate,
    this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0.95, end: 1.0),
      duration: const Duration(seconds: 1),
      curve: Curves.easeInOutSine,
      builder: (context, val, child) {
        return Transform.scale(scale: val, child: child);
      },
      child: Container(
        width: 300,
        margin: const EdgeInsets.only(right: 16),
        child: Card(
          elevation: 4,
          color: isSample ? Colors.blue.shade50 : Colors.amber.shade50,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          child: Padding(
            padding: const EdgeInsets.all(12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(
                      Icons.campaign,
                      color: isSample ? Colors.blue : Colors.orange,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        ad.title,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    if (!isSample) ...[
                      IconButton(
                        icon: const Icon(
                          Icons.edit,
                          size: 18,
                          color: Colors.blue,
                        ),
                        onPressed: onUpdate,
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          size: 18,
                          color: Colors.red,
                        ),
                        onPressed: onDelete,
                      ),
                    ],
                  ],
                ),
                const Divider(),
                Text(
                  ad.description,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const Spacer(),
                Text(
                  isSample ? 'Sample Ad (Default)' : 'Target: ${ad.course}',
                  style: TextStyle(fontSize: 10, color: Colors.grey.shade600),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DashboardCard extends StatelessWidget {
  final String title;
  final String value;
  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  const _DashboardCard({
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        curve: Curves.easeInOut,
        child: Card(
          elevation: 4,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(icon, size: 32, color: color),
                  const SizedBox(height: 8),
                  Text(
                    title,
                    style: const TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(value, style: TextStyle(color: Colors.grey.shade700)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class AdminStudentManagement extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final User? Function(
    String name,
    String course, {
    String? password,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double feeAmount,
    String? feeMonth,
  })
  onAddStudent;
  final void Function(String username, bool blocked) onBlockUser;
  final void Function(String username) onDeleteUser;
  final void Function(
    String username, {
    String? displayName,
    String? password,
    String? course,
    String? phone,
    String? gender,
    String? guardianName,
    String? guardianNumber,
    String? address,
    double? feeAmount,
    String? feeMonth,
  })
  onUpdateUser;
  final void Function(
    String studentId,
    double totalAmount,
    double paidAmount,
    String date,
    String status, {
    String? studentName,
  })
  onAddFee;

  const AdminStudentManagement({
    super.key,
    required this.users,
    required this.currentUser,
    required this.onAddStudent,
    required this.onBlockUser,
    required this.onDeleteUser,
    required this.onUpdateUser,
    required this.onAddFee,
  });

  @override
  State<AdminStudentManagement> createState() => _AdminStudentManagementState();
}

class _AdminStudentManagementState extends State<AdminStudentManagement> {
  final _studentNameController = TextEditingController();
  final _studentPhoneController = TextEditingController();
  final _studentGuardianNameController = TextEditingController();
  final _studentGuardianNumberController = TextEditingController();
  final _studentAddressController = TextEditingController();
  final _studentPasswordController = TextEditingController();
  final _studentInitialFeeController = TextEditingController();
  final _searchController = TextEditingController();
  final List<String> _studentFeeMonthOptions = List.generate(12, (index) {
    final year = DateTime.now().year;
    final month = (index + 1).toString().padLeft(2, '0');
    return '$year-$month';
  });
  String _selectedCourse = courseOptions.first;
  String _selectedClass = 'Class 1';
  String _selectedGender = 'Male';
  String _selectedFeeMonth =
      '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';
  String _selectedPrimaryStudentClass = 'All Primary';
  String? _studentMessage;
  bool _isRegistering = false;
  String _searchQuery = '';
  final Set<String> _visiblePasswords = {};
  final List<String> _primaryClassTabs = [
    'All Primary',
    ...List.generate(12, (index) => 'Class ${index + 1}'),
  ];

  String _nextStudentId() {
    final studentNumbers = widget.users
        .where((user) => user.role == UserRole.student)
        .map((user) {
          final match = RegExp(r'\d+').firstMatch(user.username);
          return match != null ? int.parse(match.group(0)!) : 0;
        })
        .toList();
    final maxNum = studentNumbers.isEmpty
        ? 0
        : studentNumbers.reduce((a, b) => a > b ? a : b);
    return 'STU${(maxNum + 1).toString().padLeft(4, '0')}';
  }

  void _registerStudent() {
    final name = _studentNameController.text.trim();
    final phone = _studentPhoneController.text.trim();
    final gName = _studentGuardianNameController.text.trim();
    final gPhone = _studentGuardianNumberController.text.trim();
    final address = _studentAddressController.text.trim();

    if (name.isEmpty) {
      setState(() => _studentMessage = 'Student name is required.');
      return;
    }

    final password = _studentPasswordController.text.trim();
    final student = widget.onAddStudent(
      name,
      _selectedCourse == 'Primary school'
          ? '$_selectedCourse - $_selectedClass'
          : _selectedCourse,
      password: password.isNotEmpty ? password : null,
      phone: phone.isNotEmpty ? phone : null,
      gender: _selectedGender,
      guardianName: gName.isNotEmpty ? gName : null,
      guardianNumber: gPhone.isNotEmpty ? gPhone : null,
      address: address.isNotEmpty ? address : null,
      feeAmount:
          double.tryParse(_studentInitialFeeController.text.trim()) ?? 0.0,
      feeMonth: _selectedFeeMonth,
    );

    if (student != null) {
      _studentNameController.clear();
      _studentPhoneController.clear();
      _studentGuardianNameController.clear();
      _studentGuardianNumberController.clear();
      _studentAddressController.clear();
      _studentPasswordController.clear();
      _studentInitialFeeController.clear();
      setState(() {
        _studentMessage =
            'Student registered successfully! Password: ${student.password}';
        _isRegistering = false;
      });
    } else {
      setState(() => _studentMessage = 'Registration failed.');
    }
  }

  void _showEditStudentDialog(User student) {
    final nameController = TextEditingController(
      text: student.displayName ?? '',
    );
    final phoneController = TextEditingController(text: student.phone ?? '');
    final guardianNameController = TextEditingController(
      text: student.guardianName ?? '',
    );
    final guardianNumberController = TextEditingController(
      text: student.guardianNumber ?? '',
    );
    final addressController = TextEditingController(
      text: student.address ?? '',
    );
    final passwordController = TextEditingController();
    final monthlyFeeController = TextEditingController(
      text: student.feeAmount.toStringAsFixed(0),
    );

    String baseCourse =
        student.course != null && student.course!.startsWith('Primary school')
        ? 'Primary school'
        : (student.course ?? courseOptions.first);
    String selectedCourse = courseOptions.contains(baseCourse)
        ? baseCourse
        : courseOptions.first;
    String selectedClass =
        student.course != null && student.course!.contains(' - ')
        ? student.course!.split(' - ').last
        : 'Class 1';
    String selectedGender = student.gender ?? 'Male';
    String selectedFeeMonth =
        student.feeMonth ??
        '${DateTime.now().year}-${DateTime.now().month.toString().padLeft(2, '0')}';

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Edit Student: ${student.username}'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildPrettyField(
                  controller: nameController,
                  label: 'Display Name',
                  icon: Icons.person,
                ),
                const SizedBox(height: 12),
                _buildPrettyDropdown(
                  value: selectedCourse,
                  items: courseOptions,
                  label: 'Course',
                  icon: Icons.book,
                  onChanged: (value) =>
                      setDialogState(() => selectedCourse = value!),
                ),
                if (selectedCourse == 'Primary school') ...[
                  const SizedBox(height: 12),
                  _buildPrettyDropdown(
                    value: selectedClass,
                    items: List.generate(12, (i) => 'Class ${i + 1}'),
                    label: 'Class',
                    icon: Icons.class_,
                    onChanged: (value) =>
                        setDialogState(() => selectedClass = value!),
                  ),
                ],
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: phoneController,
                  label: 'Phone',
                  icon: Icons.phone,
                ),
                const SizedBox(height: 12),
                _buildPrettyDropdown(
                  value: selectedGender,
                  items: const ['Male', 'Female'],
                  label: 'Gender',
                  icon: Icons.wc,
                  onChanged: (value) =>
                      setDialogState(() => selectedGender = value!),
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: guardianNameController,
                  label: 'Guardian Name',
                  icon: Icons.family_restroom,
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: guardianNumberController,
                  label: 'Guardian Phone',
                  icon: Icons.contact_phone,
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: monthlyFeeController,
                  label: 'Fee Amount (USD)',
                  icon: Icons.attach_money,
                ),
                const SizedBox(height: 12),
                _buildPrettyDropdown(
                  value: selectedFeeMonth,
                  items: _studentFeeMonthOptions,
                  label: 'Fee Month',
                  icon: Icons.calendar_month,
                  onChanged: (value) =>
                      setDialogState(() => selectedFeeMonth = value!),
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: addressController,
                  label: 'Address',
                  icon: Icons.location_on,
                  maxLines: 2,
                ),
                const SizedBox(height: 12),
                _buildPrettyField(
                  controller: passwordController,
                  label: 'New Password',
                  icon: Icons.lock,
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                widget.onUpdateUser(
                  student.username,
                  displayName: nameController.text.trim(),
                  course: selectedCourse == 'Primary school'
                      ? '$selectedCourse - $selectedClass'
                      : selectedCourse,
                  phone: phoneController.text.trim(),
                  gender: selectedGender,
                  guardianName: guardianNameController.text.trim(),
                  guardianNumber: guardianNumberController.text.trim(),
                  address: addressController.text.trim(),
                  password: passwordController.text.trim().isNotEmpty
                      ? passwordController.text.trim()
                      : null,
                  feeAmount: double.tryParse(monthlyFeeController.text.trim()),
                  feeMonth: selectedFeeMonth,
                );
                Navigator.pop(context);
                setState(() {});
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }

  void _showDeleteConfirmation(User user) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm Delete'),
        content: Text(
          'Are you sure you want to delete ${user.displayName ?? user.username}?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onDeleteUser(user.username);
              Navigator.pop(context);
              setState(() {});
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final students = widget.users
        .where(
          (user) =>
              user.role == UserRole.student &&
              (user.displayName ?? user.username).toLowerCase().contains(
                _searchQuery.toLowerCase(),
              ),
        )
        .toList();

    final studentTabs = <String>['All Students', ...courseOptions];

    final canManageStudents = widget.currentUser.permissions.contains(
      Permission.manageStudents,
    );

    return DefaultTabController(
      length: studentTabs.length,
      child: Builder(
        builder: (context) {
          final tabController = DefaultTabController.of(context);
          return AnimatedBuilder(
            animation: tabController,
            builder: (context, _) {
              final selectedTab = studentTabs[tabController.index];
              final isPrimaryTab = selectedTab == 'Primary school';

              return Column(
                children: [
                  if (canManageStudents)
                    Padding(
                      padding: const EdgeInsets.all(16.0),
                      child: Row(
                        children: [
                          Expanded(
                            child: _buildPrettyField(
                              controller: _searchController,
                              label: 'Search students...',
                              icon: Icons.search,
                            ),
                          ),
                          const SizedBox(width: 12),
                          ElevatedButton.icon(
                            onPressed: () => setState(
                              () => _isRegistering = !_isRegistering,
                            ),
                            icon: Icon(
                              _isRegistering ? Icons.close : Icons.add,
                            ),
                            label: Text(
                              _isRegistering
                                  ? 'Cancel'
                                  : 'Register New Student',
                            ),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: _isRegistering
                                  ? Colors.red.shade100
                                  : null,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 12,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  TabBar(
                    isScrollable: true,
                    labelColor: appPrimaryColor,
                    unselectedLabelColor: Colors.grey,
                    tabs: studentTabs.map((tab) => Tab(text: tab)).toList(),
                  ),
                  if (isPrimaryTab) _buildPrimaryClassSelector(),
                  Expanded(
                    child: TabBarView(
                      children: studentTabs.map((tab) {
                        final filtered = students.where((s) {
                          if (tab == 'All Students') return true;
                          if (tab == 'Primary school') {
                            final isPrimary =
                                s.course?.startsWith('Primary school') ?? false;
                            if (!isPrimary) return false;
                            if (_selectedPrimaryStudentClass == 'All Primary') {
                              return true;
                            }
                            return s.course ==
                                'Primary school - $_selectedPrimaryStudentClass';
                          }
                          return s.course == tab;
                        }).toList();
                        return _buildStudentList(filtered, canManageStudents);
                      }).toList(),
                    ),
                  ),
                ],
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPrimaryClassSelector() {
    return Container(
      width: double.infinity,
      color: Colors.grey.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _primaryClassTabs.map((className) {
            final selected = className == _selectedPrimaryStudentClass;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(className),
                selected: selected,
                onSelected: (_) {
                  setState(() => _selectedPrimaryStudentClass = className);
                },
                selectedColor: appPrimaryColor.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  color: selected ? appPrimaryColor : Colors.grey.shade700,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected ? appPrimaryColor : Colors.grey.shade300,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildStudentList(List<User> students, bool canManageStudents) {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (_isRegistering && canManageStudents) ...[
            _buildPrettyRegistrationForm(),
            const SizedBox(height: 24),
          ],
          const Text(
            'Student Directory',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          Builder(
            builder: (context) {
              final paidCount = students
                  .where((s) => s.feeStatus.toLowerCase() == 'paid')
                  .length;
              final unpaidCount = students
                  .where((s) => s.feeStatus.toLowerCase() == 'unpaid')
                  .length;
              final noFeeCount = students
                  .where((s) => s.feeStatus.trim().isEmpty)
                  .length;
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    elevation: 2,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          _StatusChip(
                            label: 'Paid: $paidCount',
                            color: Colors.green,
                          ),
                          const SizedBox(width: 12),
                          _StatusChip(
                            label: 'Unpaid: $unpaidCount',
                            color: Colors.red,
                          ),
                          const SizedBox(width: 12),
                          _StatusChip(
                            label: 'No Fee: $noFeeCount',
                            color: Colors.grey,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                ],
              );
            },
          ),
          _buildStudentTable(students),
          const SizedBox(height: 32),
        ],
      ),
    );
  }

  Widget _buildPrettyRegistrationForm() {
    return Card(
      elevation: 8,
      shadowColor: Colors.black26,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(24.0),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Colors.white, Colors.blue.shade50],
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.person_add, color: appPrimaryColor, size: 28),
                const SizedBox(width: 12),
                const Text(
                  'New Student Admission',
                  style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                ),
              ],
            ),
            const Divider(height: 32),
            Text(
              'Assigned ID: ${_nextStudentId()}',
              style: TextStyle(
                color: appPrimaryColor,
                fontWeight: FontWeight.bold,
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 20),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: _buildPrettyField(
                    controller: _studentNameController,
                    label: 'Full Name',
                    icon: Icons.person,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildPrettyDropdown(
                        value: _selectedCourse,
                        items: courseOptions,
                        label: 'Course',
                        icon: Icons.book,
                        onChanged: (v) => setState(() => _selectedCourse = v!),
                      ),
                      if (_selectedCourse == 'Primary school') ...[
                        const SizedBox(height: 12),
                        _buildPrettyDropdown(
                          value: _selectedClass,
                          items: List.generate(12, (i) => 'Class ${i + 1}'),
                          label: 'Class',
                          icon: Icons.class_,
                          onChanged: (v) => setState(() => _selectedClass = v!),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildPrettyField(
                    controller: _studentPhoneController,
                    label: 'Phone Number',
                    icon: Icons.phone,
                    keyboardType: TextInputType.phone,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildPrettyDropdown(
                    value: _selectedGender,
                    items: const ['Male', 'Female'],
                    label: 'Gender',
                    icon: Icons.wc,
                    onChanged: (v) => setState(() => _selectedGender = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildPrettyField(
                    controller: _studentInitialFeeController,
                    label: 'Monthly Fee (\$, optional)',
                    icon: Icons.attach_money,
                    keyboardType: TextInputType.number,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: Colors.blue.shade50,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.blue.shade100),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Fee Enrollment',
                          style: TextStyle(
                            color: Colors.blue.shade700,
                            fontWeight: FontWeight.bold,
                            fontSize: 12,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Set the monthly amount this student will be charged.',
                          style: TextStyle(
                            fontSize: 11,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: _buildPrettyDropdown(
                    value: _selectedFeeMonth,
                    items: _studentFeeMonthOptions,
                    label: 'Fee Month',
                    icon: Icons.calendar_month,
                    onChanged: (value) =>
                        setState(() => _selectedFeeMonth = value!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: const SizedBox()),
              ],
            ),
            const SizedBox(height: 24),
            const Text(
              'Guardian Details',
              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: _buildPrettyField(
                    controller: _studentGuardianNameController,
                    label: 'Guardian Name',
                    icon: Icons.family_restroom,
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: _buildPrettyField(
                    controller: _studentGuardianNumberController,
                    label: 'Guardian Phone',
                    icon: Icons.contact_phone,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            _buildPrettyField(
              controller: _studentAddressController,
              label: 'Home Address',
              icon: Icons.location_on,
              maxLines: 2,
            ),
            const SizedBox(height: 16),
            _buildPrettyField(
              controller: _studentPasswordController,
              label: 'Password',
              icon: Icons.lock,
              obscureText: true,
              hintText: 'Leave blank to auto-generate',
            ),
            const SizedBox(height: 32),
            SizedBox(
              width: double.infinity,
              height: 55,
              child: ElevatedButton(
                onPressed: _registerStudent,
                style: ElevatedButton.styleFrom(
                  backgroundColor: appPrimaryColor,
                  foregroundColor: Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(15),
                  ),
                  elevation: 4,
                ),
                child: const Text(
                  'Confirm Registration',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            if (_studentMessage != null) ...[
              const SizedBox(height: 16),
              Center(
                child: Text(
                  _studentMessage!,
                  style: TextStyle(
                    color: _studentMessage!.contains('failed')
                        ? Colors.red
                        : Colors.green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildPrettyField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType keyboardType = TextInputType.text,
    int maxLines = 1,
    bool obscureText = false,
    String? hintText,
  }) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      maxLines: maxLines,
      obscureText: obscureText,
      onChanged: (v) {
        if (controller == _searchController) setState(() => _searchQuery = v);
      },
      decoration: InputDecoration(
        labelText: label,
        hintText: hintText,
        prefixIcon: Icon(icon, color: appPrimaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: Colors.blue.shade100),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: appPrimaryColor, width: 2),
        ),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildPrettyDropdown({
    required String value,
    required List<String> items,
    required String label,
    required IconData icon,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      items: items
          .map((i) => DropdownMenuItem(value: i, child: Text(i)))
          .toList(),
      onChanged: onChanged,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, color: appPrimaryColor),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
        filled: true,
        fillColor: Colors.white,
      ),
    );
  }

  Widget _buildStudentTable(List<User> students) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(8),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.blue.shade50),
            columns: const [
              DataColumn(
                label: Text(
                  'ID',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Name',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Course',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Fee',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Gender',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Phone',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Guardian',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Address',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Password',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Actions',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows: students.asMap().entries.map((entry) {
              final student = entry.value;
              final isPasswordVisible = _visiblePasswords.contains(
                student.username,
              );
              final totalFee = student.feeAmount;
              final balance = student.balance;
              final feeStatus = student.feeStatus;
              return DataRow(
                cells: [
                  DataCell(Text(student.username)),
                  DataCell(Text(student.displayName ?? '-')),
                  DataCell(Text(student.course ?? '-')),
                  DataCell(
                    Text(
                      totalFee > 0 ? '\$${totalFee.toStringAsFixed(0)}' : '-',
                    ),
                  ),
                  DataCell(Text(student.gender ?? '-')),
                  DataCell(Text(student.phone ?? '-')),
                  DataCell(
                    Text(
                      '${student.guardianName ?? "-"}\n${student.guardianNumber ?? ""}',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  DataCell(
                    Text(
                      student.address ?? '-',
                      style: const TextStyle(fontSize: 12),
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(isPasswordVisible ? student.password : '********'),
                        IconButton(
                          icon: Icon(
                            isPasswordVisible
                                ? Icons.visibility_off
                                : Icons.visibility,
                            size: 16,
                          ),
                          onPressed: () {
                            setState(() {
                              if (isPasswordVisible) {
                                _visiblePasswords.remove(student.username);
                              } else {
                                _visiblePasswords.add(student.username);
                              }
                            });
                          },
                        ),
                      ],
                    ),
                  ),
                  DataCell(
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        TextButton(
                          onPressed: () => _showEditStudentDialog(student),
                          child: const Text('Edit'),
                        ),
                        IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => _showDeleteConfirmation(student),
                        ),
                      ],
                    ),
                  ),
                ],
              );
            }).toList(),
          ),
        ),
      ),
    );
  }
}

class AdminNotifications extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final void Function(String username, String message, String senderUsername)
  onSendNotification;

  final void Function(String id) onDeleteNotification;

  const AdminNotifications({
    super.key,
    required this.users,
    required this.currentUser,
    required this.onSendNotification,
    required this.onDeleteNotification,
  });

  @override
  State<AdminNotifications> createState() => _AdminNotificationsState();
}

class _AdminNotificationsState extends State<AdminNotifications> {
  final _messageController = TextEditingController();
  String _selectedStudent = 'all';
  String? _statusMessage;

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.currentUser.role == UserRole.teacher;
    if (!isTeacher &&
        !widget.currentUser.permissions.contains(
          Permission.sendNotifications,
        )) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: Text(
            'You do not have permission to send notifications.',
            style: TextStyle(fontSize: 16, color: Colors.red),
          ),
        ),
      );
    }
    final visibleStudents = visibleStudentsFor(widget.currentUser, widget.users);
    final studentRecipients = visibleStudents
        .map(
          (user) => DropdownMenuItem(
            value: user.username,
            child: Text('${user.username} - ${user.displayName ?? user.username}'),
          ),
        )
        .toList();
    if (_selectedStudent != 'all' &&
        !visibleStudents.any((user) => user.username == _selectedStudent)) {
      _selectedStudent = 'all';
    }
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Send Notification',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: _selectedStudent,
            items: [
              DropdownMenuItem(
                value: 'all',
                child: Text(
                  isTeacher ? 'All My Students' : 'All Students',
                ),
              ),
              ...studentRecipients,
            ],
            onChanged: (value) {
              setState(() {
                _selectedStudent = value ?? 'all';
              });
            },
            decoration: const InputDecoration(labelText: 'Send to'),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _messageController,
            maxLines: 3,
            decoration: const InputDecoration(labelText: 'Message'),
          ),
          const SizedBox(height: 12),
          ElevatedButton(
            onPressed: () {
              final message = _messageController.text.trim();
              if (message.isEmpty) {
                setState(
                  () => _statusMessage = 'Enter a notification message.',
                );
                return;
              }
                widget.onSendNotification(
                  _selectedStudent,
                  message,
                  widget.currentUser.username,
                );
              setState(() {
                _messageController.clear();
                _statusMessage = 'Notification sent successfully.';
              });
            },
            child: const Text('Send Notification'),
          ),
          if (_statusMessage != null) ...[
            const SizedBox(height: 12),
            Text(_statusMessage!, style: const TextStyle(color: Colors.green)),
          ],
          const SizedBox(height: 24),
          const Text(
            'Sent Notifications',
            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (widget.currentUser.notifications.isEmpty)
            const Text('No sent notifications yet.')
          else
            Column(
              children: widget.currentUser.notifications.reversed.map((note) {
                return Card(
                  child: ListTile(
                    title: Text(note.message),
                    subtitle: Text(
                      [
                        note.date,
                        if (note.sender != null &&
                            widget.currentUser.permissions.containsAll(
                              Permission.values.toSet(),
                            ))
                          'From: ${note.sender}',
                      ].where((part) => part.isNotEmpty).join(' • '),
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete, color: Colors.red),
                      onPressed: () {
                        widget.onDeleteNotification(note.id);
                      },
                    ),
                  ),
                );
              }).toList(),
            ),
        ],
      ),
    );
  }
}

class AdminExams extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final void Function(String username, String title, String date, String grade)
  onAssignExam;
  final void Function(String examId) onDeleteExam;
  final void Function(String examId, String newGrade) onEditExamGrade;

  const AdminExams({
    super.key,
    required this.users,
    required this.currentUser,
    required this.onAssignExam,
    required this.onDeleteExam,
    required this.onEditExamGrade,
  });

  @override
  State<AdminExams> createState() => _AdminExamsState();
}

class _AdminExamsState extends State<AdminExams>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final _searchController = TextEditingController();
  String _searchQuery = '';

  final _titleController = TextEditingController();
  final _dateController = TextEditingController();
  final _gradeController = TextEditingController();
  String? _selectedStudent;
  bool _assignToWholeGroup = true;
  String? _statusMessage;
  String _selectedPrimaryExamClass = 'All Primary';
  final List<String> _primaryExamClassTabs = [
    'All Primary',
    ...List.generate(12, (index) => 'Class ${index + 1}'),
  ];

  List<String> get _allTabs {
    if (widget.currentUser.role == UserRole.teacher) {
      final teacherCourse = widget.currentUser.course;
      if (teacherCourse != null && teacherCourse.isNotEmpty) {
        final baseCourse = teacherCourse.startsWith('Primary school')
            ? 'Primary school'
            : teacherCourse;
        return ['All', baseCourse];
      }
    }
    return ['All', ...courseOptions];
  }

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _allTabs.length, vsync: this);
    _tabController.addListener(() {
      if (mounted) {
        setState(() {
          _selectedStudent = null;
          _assignToWholeGroup = true;
        });
      }
    });
    final students = visibleStudentsFor(widget.currentUser, widget.users);
    _selectedStudent = students.isNotEmpty ? students.first.username : null;
  }

  @override
  void dispose() {
    _tabController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isTeacher = widget.currentUser.role == UserRole.teacher;
    if (!isTeacher &&
        !widget.currentUser.permissions.contains(Permission.assignExams)) {
      return const Padding(
        padding: EdgeInsets.all(16),
        child: Center(
          child: Text(
            'You do not have permission to assign exams.',
            style: TextStyle(fontSize: 16, color: Colors.red),
          ),
        ),
      );
    }

    final students = visibleStudentsFor(widget.currentUser, widget.users);

    final currentCourse = _allTabs[_tabController.index];
    final filteredDropdownStudents = students.where((s) {
      return _studentMatchesExamFilter(s, currentCourse);
    }).toList();
    final assigningGroup = _assignToWholeGroup && currentCourse != 'All';
    final canAssignGroup =
        currentCourse != 'All' && filteredDropdownStudents.isNotEmpty;
    final selectedStudentValue =
        filteredDropdownStudents.any(
          (student) => student.username == _selectedStudent,
        )
        ? _selectedStudent
        : null;
    final canSubmitExam = assigningGroup
        ? filteredDropdownStudents.isNotEmpty
        : selectedStudentValue != null;

    return NestedScrollView(
      headerSliverBuilder: (context, innerBoxIsScrolled) => [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Assign Exam Form (Collapsible) ──────────────────────────
              Padding(
                padding: const EdgeInsets.all(12),
                child: Card(
                  elevation: 2,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: ExpansionTile(
                    leading: const Icon(
                      Icons.add_circle,
                      color: appPrimaryColor,
                    ),
                    title: const Text(
                      'Assign New Exam',
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      currentCourse == 'All'
                          ? 'Assign to any student'
                          : _assignmentGroupLabel(currentCourse),
                    ),
                    children: [
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                        child: Column(
                          children: [
                            const Divider(),
                            const SizedBox(height: 12),
                            if (currentCourse != 'All') ...[
                              SwitchListTile(
                                value: _assignToWholeGroup,
                                contentPadding: EdgeInsets.zero,
                                title: Text(
                                  'Assign to ${_assignmentGroupLabel(currentCourse)}',
                                ),
                                subtitle: Text(
                                  '${filteredDropdownStudents.length} students selected',
                                ),
                                onChanged: canAssignGroup
                                    ? (value) {
                                        setState(() {
                                          _assignToWholeGroup = value;
                                          _selectedStudent = null;
                                          _titleController.text =
                                              _assignmentGroupLabel(
                                                currentCourse,
                                              );
                                        });
                                      }
                                    : null,
                              ),
                              const SizedBox(height: 12),
                            ],
                            if (!assigningGroup)
                              DropdownButtonFormField<String>(
                                initialValue: selectedStudentValue,
                                items: filteredDropdownStudents.map((student) {
                                  final label =
                                      '${student.displayName ?? student.username} (${student.course ?? 'N/A'})';
                                  return DropdownMenuItem(
                                    value: student.username,
                                    child: Text(label),
                                  );
                                }).toList(),
                                onChanged: (value) {
                                  setState(() {
                                    _selectedStudent = value;
                                    if (value != null) {
                                      final student = widget.users.firstWhere(
                                        (u) => u.username == value,
                                      );
                                      _titleController.text =
                                          student.course ?? '';
                                    }
                                  });
                                },
                                decoration: const InputDecoration(
                                  labelText: 'Select Student',
                                  prefixIcon: Icon(Icons.person),
                                  border: OutlineInputBorder(),
                                ),
                              )
                            else
                              TextField(
                                readOnly: true,
                                controller: TextEditingController(
                                  text: _assignmentGroupLabel(currentCourse),
                                ),
                                decoration: const InputDecoration(
                                  labelText: 'Exam Target',
                                  prefixIcon: Icon(Icons.groups),
                                  border: OutlineInputBorder(),
                                ),
                              ),
                            const SizedBox(height: 12),
                            TextField(
                              controller: _titleController,
                              decoration: const InputDecoration(
                                labelText: 'Exam Title (Course)',
                                prefixIcon: Icon(Icons.quiz),
                                border: OutlineInputBorder(),
                              ),
                            ),
                            const SizedBox(height: 12),
                            Row(
                              children: [
                                Expanded(
                                  child: TextField(
                                    controller: _dateController,
                                    decoration: const InputDecoration(
                                      labelText: 'Date',
                                      prefixIcon: Icon(Icons.calendar_today),
                                      border: OutlineInputBorder(),
                                    ),
                                    onTap: () async {
                                      final picked = await showDatePicker(
                                        context: context,
                                        initialDate: DateTime.now(),
                                        firstDate: DateTime(2024),
                                        lastDate: DateTime(2030),
                                      );
                                      if (picked != null) {
                                        _dateController.text =
                                            '${picked.year}-${picked.month.toString().padLeft(2, '0')}-${picked.day.toString().padLeft(2, '0')}';
                                      }
                                    },
                                    readOnly: true,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: TextField(
                                    controller: _gradeController,
                                    decoration: const InputDecoration(
                                      labelText: 'Grade',
                                      prefixIcon: Icon(Icons.grade),
                                      border: OutlineInputBorder(),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            SizedBox(
                              width: double.infinity,
                              child: ElevatedButton.icon(
                                onPressed: !canSubmitExam
                                    ? null
                                    : () {
                                        final title = _titleController.text
                                            .trim();
                                        final date = _dateController.text
                                            .trim();
                                        final grade = _gradeController.text
                                            .trim();
                                        if (title.isEmpty ||
                                            date.isEmpty ||
                                            grade.isEmpty) {
                                          setState(
                                            () => _statusMessage =
                                                'All fields are required.',
                                          );
                                          return;
                                        }
                                        if (assigningGroup) {
                                          for (final student
                                              in filteredDropdownStudents) {
                                            widget.onAssignExam(
                                              student.username,
                                              title,
                                              date,
                                              grade,
                                            );
                                          }
                                        } else {
                                          widget.onAssignExam(
                                            selectedStudentValue!,
                                            title,
                                            date,
                                            grade,
                                          );
                                        }
                                        setState(() {
                                          _titleController.clear();
                                          _dateController.clear();
                                          _gradeController.clear();
                                          _statusMessage = assigningGroup
                                              ? 'Exam assigned to ${filteredDropdownStudents.length} students.'
                                              : 'Exam assigned successfully.';
                                        });
                                      },
                                icon: const Icon(Icons.send),
                                label: const Text('Submit Assignment'),
                              ),
                            ),
                            if (_statusMessage != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 10),
                                child: Text(
                                  _statusMessage!,
                                  style: TextStyle(
                                    color: _statusMessage!.contains('required')
                                        ? Colors.red
                                        : Colors.green,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                child: Text(
                  'Assigned Exams History',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: appPrimaryColor,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: TextField(
                  controller: _searchController,
                  onChanged: (value) =>
                      setState(() => _searchQuery = value.toLowerCase()),
                  decoration: InputDecoration(
                    hintText: 'Search by student name or exam title...',
                    prefixIcon: const Icon(Icons.search),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16),
                  ),
                ),
              ),
            ],
          ),
        ),
        SliverPersistentHeader(
          pinned: true,
          delegate: _SliverAppBarDelegate(
            TabBar(
              controller: _tabController,
              isScrollable: true,
              labelColor: appPrimaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorSize: TabBarIndicatorSize.label,
              tabs: _allTabs.map((t) => Tab(text: t)).toList(),
            ),
          ),
        ),
        if (currentCourse == 'Primary school')
          SliverPersistentHeader(
            pinned: true,
            delegate: _SliverAppBarDelegate(
              PreferredSize(
                preferredSize: const Size.fromHeight(60),
                child: _buildExamPrimaryClassSelector(),
              ),
            ),
          ),
      ],
      body: TabBarView(
        controller: _tabController,
        children: _allTabs.map((tab) {
          final filtered = students
              .where((student) => _studentMatchesExamFilter(student, tab))
              .toList();
          return _buildExamTabContent(filtered);
        }).toList(),
      ),
    );
  }

  bool _studentMatchesExamFilter(User student, String tab) {
    if (tab == 'All') return true;
    if (tab == 'Primary school') {
      final isPrimary = student.course?.startsWith('Primary school') ?? false;
      if (!isPrimary) return false;
      if (_selectedPrimaryExamClass == 'All Primary') return true;
      return student.course == 'Primary school - $_selectedPrimaryExamClass';
    }
    return student.course == tab;
  }

  Widget _buildExamPrimaryClassSelector() {
    return Container(
      width: double.infinity,
      color: Colors.grey.shade50,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _primaryExamClassTabs.map((className) {
            final selected = className == _selectedPrimaryExamClass;
            return Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text(className),
                selected: selected,
                onSelected: (_) {
                  setState(() {
                    _selectedPrimaryExamClass = className;
                    _selectedStudent = null;
                    _assignToWholeGroup = true;
                    _titleController.text = _assignmentGroupLabel(
                      'Primary school',
                    );
                  });
                },
                selectedColor: appPrimaryColor.withValues(alpha: 0.14),
                labelStyle: TextStyle(
                  color: selected ? appPrimaryColor : Colors.grey.shade700,
                  fontWeight: selected ? FontWeight.bold : FontWeight.normal,
                ),
                shape: StadiumBorder(
                  side: BorderSide(
                    color: selected ? appPrimaryColor : Colors.grey.shade300,
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  String _assignmentGroupLabel(String course) {
    if (course == 'Primary school' &&
        _selectedPrimaryExamClass != 'All Primary') {
      return 'Primary school - $_selectedPrimaryExamClass';
    }
    return course;
  }

  void _showEditGradeDialog(Exam exam) {
    if (exam.id == null) return;
    final controller = TextEditingController(text: exam.grade);
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Edit Grade: ${exam.title}'),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(
            labelText: 'New Grade',
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              widget.onEditExamGrade(exam.id!, controller.text.trim());
              Navigator.pop(context);
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  Widget _buildExamTabContent(List<User> students) {
    final rows = students.expand((student) {
      if (student.exams.isEmpty) return <DataRow>[];

      // Search filter
      final studentName = (student.displayName ?? student.username)
          .toLowerCase();

      return student.exams
          .where((exam) {
            if (_searchQuery.isEmpty) return true;
            return studentName.contains(_searchQuery) ||
                exam.title.toLowerCase().contains(_searchQuery);
          })
          .map(
            (exam) => DataRow(
              cells: [
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CircleAvatar(
                        radius: 14,
                        backgroundColor: appPrimaryColor.withOpacity(0.15),
                        child: Text(
                          (student.displayName ?? student.username)
                              .substring(0, 1)
                              .toUpperCase(),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                            color: appPrimaryColor,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(
                            student.displayName ?? student.username,
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          Text(
                            student.course ?? '',
                            style: TextStyle(
                              fontSize: 11,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                DataCell(Text(exam.title)),
                DataCell(Text(exam.date)),
                DataCell(
                  Chip(
                    label: Text(
                      exam.grade,
                      style: const TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: 12,
                      ),
                    ),
                    backgroundColor: Colors.purple.shade50,
                    labelStyle: TextStyle(color: Colors.purple.shade700),
                  ),
                ),
                DataCell(
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: const Icon(
                          Icons.edit,
                          size: 20,
                          color: Colors.blue,
                        ),
                        onPressed: () => _showEditGradeDialog(exam),
                      ),
                      IconButton(
                        icon: const Icon(
                          Icons.delete,
                          size: 20,
                          color: Colors.red,
                        ),
                        onPressed: () {
                          if (exam.id != null) {
                            widget.onDeleteExam(exam.id!);
                          }
                        },
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
    }).toList();

    if (rows.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.quiz_outlined, size: 64, color: Colors.grey),
              SizedBox(height: 16),
              Text(
                'No exams assigned yet for this group.',
                style: TextStyle(color: Colors.grey, fontSize: 16),
              ),
            ],
          ),
        ),
      );
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Card(
          elevation: 2,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: DataTable(
            headingRowColor: WidgetStateProperty.all(Colors.purple.shade50),
            columns: const [
              DataColumn(
                label: Text(
                  'Student',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Exam Title',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Date',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Grade',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
              DataColumn(
                label: Text(
                  'Actions',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            ],
            rows: rows,
          ),
        ),
      ),
    );
  }
}

class _SliverAppBarDelegate extends SliverPersistentHeaderDelegate {
  _SliverAppBarDelegate(this._header);

  final PreferredSizeWidget _header;

  @override
  double get minExtent => _header.preferredSize.height;
  @override
  double get maxExtent => _header.preferredSize.height;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return Container(
      color: Theme.of(context).scaffoldBackgroundColor,
      child: _header,
    );
  }

  @override
  bool shouldRebuild(_SliverAppBarDelegate oldDelegate) {
    return false;
  }
}

class SettingsScreen extends StatefulWidget {
  final User user;
  final List<User> users;
  final bool darkMode;
  final void Function(bool enabled) onToggleDarkMode;
  final void Function(User user, String newPassword) onChangePassword;

  const SettingsScreen({
    super.key,
    required this.user,
    required this.users,
    required this.darkMode,
    required this.onToggleDarkMode,
    required this.onChangePassword,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _currentPasswordController = TextEditingController();
  final _passwordController = TextEditingController();
  bool _showCurrentPassword = false;
  bool _showNewPassword = false;
  String? _message;
  String? _selectedUserForPasswordChange;

  @override
  void initState() {
    super.initState();
    _selectedUserForPasswordChange = widget.user.username;
  }

  @override
  Widget build(BuildContext context) {
    final canChangeOtherPasswords =
        widget.user.role == UserRole.admin &&
        widget.user.permissions.contains(Permission.changePasswords);
    final targetUsers = canChangeOtherPasswords
        ? widget.users
        : widget.users
              .where((u) => u.username == widget.user.username)
              .toList();
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          SwitchListTile(
            title: const Text('Dark Mode'),
            value: widget.darkMode,
            onChanged: widget.onToggleDarkMode,
          ),
          const SizedBox(height: 12),
          if (canChangeOtherPasswords) ...[
            DropdownButtonFormField<String>(
              initialValue: _selectedUserForPasswordChange,
              items: targetUsers.map((user) {
                return DropdownMenuItem(
                  value: user.username,
                  child: Text('${user.username} (${user.role.name})'),
                );
              }).toList(),
              onChanged: (value) {
                setState(() {
                  _selectedUserForPasswordChange = value;
                });
              },
              decoration: const InputDecoration(
                labelText: 'Select User to Change Password',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _currentPasswordController,
            obscureText: !_showCurrentPassword,
            decoration: InputDecoration(
              labelText: 'Current Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(
                  _showCurrentPassword
                      ? Icons.visibility
                      : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _showCurrentPassword = !_showCurrentPassword;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _passwordController,
            obscureText: !_showNewPassword,
            decoration: InputDecoration(
              labelText: 'New Password',
              border: const OutlineInputBorder(),
              suffixIcon: IconButton(
                icon: Icon(
                  _showNewPassword ? Icons.visibility : Icons.visibility_off,
                ),
                onPressed: () {
                  setState(() {
                    _showNewPassword = !_showNewPassword;
                  });
                },
              ),
            ),
          ),
          const SizedBox(height: 16),
          ElevatedButton(
            onPressed: () {
              final currentPass = _currentPasswordController.text;
              final newPass = _passwordController.text;
              if (currentPass.isEmpty || newPass.isEmpty) {
                setState(() => _message = 'All fields are required.');
                return;
              }
              final targetUser = targetUsers.firstWhere(
                (u) => u.username == _selectedUserForPasswordChange,
                orElse: () => widget.user,
              );
              widget.onChangePassword(targetUser, newPass);
              setState(() {
                _message = 'Password change requested.';
                _currentPasswordController.clear();
                _passwordController.clear();
              });
            },
            child: const Text('Change Password'),
          ),
          if (_message != null) ...[
            const SizedBox(height: 12),
            Text(_message!, style: const TextStyle(color: Colors.green)),
          ],
          const SizedBox(height: 24),
          Card(
            child: ListTile(
              title: const Text('Logged in as'),
              subtitle: Text(widget.user.username),
            ),
          ),
          if (widget.user.role == UserRole.admin)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text(
                'Admin can also manage student data from Students tab.',
              ),
            ),
          if (widget.user.role == UserRole.student)
            const Padding(
              padding: EdgeInsets.only(top: 16),
              child: Text('Students can only change their own password here.'),
            ),
          const SizedBox(height: 24),
          const Divider(),
          const SizedBox(height: 8),
          ListTile(
            leading: const CircleAvatar(
              backgroundColor: Color(0xFF0D47A1),
              child: Icon(Icons.info_outline, color: Colors.white),
            ),
            title: const Text(
              'About This App',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            subtitle: const Text('School info, contacts & developer'),
            trailing: const Icon(Icons.chevron_right),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
            tileColor: Colors.blue.shade50,
            onTap: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const AboutScreen()),
            ),
          ),
        ],
      ),
    );
  }
}

class StudentDashboard extends StatefulWidget {
  final User currentUser;
  final List<Advertisement> advertisements;
  final List<AttendanceRecord> attendance;
  final void Function(int index) onNavigate;

  const StudentDashboard({
    super.key,
    required this.currentUser,
    required this.advertisements,
    required this.attendance,
    required this.onNavigate,
  });

  @override
  State<StudentDashboard> createState() => _StudentDashboardState();
}

class _StudentDashboardState extends State<StudentDashboard> {
  int _currentAdIndex = 0;

  @override
  Widget build(BuildContext context) {
    final userCourse = widget.currentUser.course?.toLowerCase() ?? '';
    final normalizedUserCourse = userCourse.startsWith('primary school')
        ? 'primary school'
        : userCourse;
    final relevantAds = widget.advertisements.where((ad) {
      final adCourse = ad.course.toLowerCase();
      return adCourse == 'general' || adCourse == normalizedUserCourse;
    }).toList();

    // Fallback ads if none exist
    final displayAds = relevantAds.isEmpty
        ? [
            Advertisement(
              id: 'd1',
              title: 'Computer Science',
              description:
                  'Master Information Technology and Software development with our expert-led computer courses.',
              course: 'Computer',
              animationType: 'fade',
            ),
            Advertisement(
              id: 'd2',
              title: 'Health & Medical',
              description:
                  'Professional healthcare training and medical studies for future healthcare providers.',
              course: 'Health',
              animationType: 'fade',
            ),
            Advertisement(
              id: 'd3',
              title: 'English Language',
              description:
                  'Improve your communication and grammar with our comprehensive English programs.',
              course: 'English',
              animationType: 'fade',
            ),
            Advertisement(
              id: 'd4',
              title: 'Primary Education',
              description:
                  'Foundational learning and support for primary school students in all core subjects.',
              course: 'Primary school',
              animationType: 'fade',
            ),
          ]
        : relevantAds;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Welcome, ${widget.currentUser.displayName ?? widget.currentUser.username}',
            style: const TextStyle(
              fontSize: 26,
              fontWeight: FontWeight.bold,
              color: Colors.blueGrey,
            ),
          ),
          const SizedBox(height: 8),
          const Text('Here is what is happening with your account today.'),
          const SizedBox(height: 32),
          _buildAttendanceCard(),
          const SizedBox(height: 24),
          _buildFeeStatusCard(),
          const SizedBox(height: 32),
          LayoutBuilder(
            builder: (context, constraints) {
              final crossAxisCount = constraints.maxWidth > 500 ? 3 : 2;
              return GridView.count(
                crossAxisCount: crossAxisCount,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                childAspectRatio: 1.4,
                mainAxisSpacing: 20,
                crossAxisSpacing: 20,
                children: [
                  _buildAnimatedCard(
                    title: 'My Exams',
                    value: widget.currentUser.exams.length.toString(),
                    icon: Icons.quiz,
                    color: Colors.purple,
                    index: 0,
                    onTap: () => widget.onNavigate(1),
                  ),
                  _buildAnimatedCard(
                    title: 'Notices',
                    value: widget.currentUser.notifications.length.toString(),
                    icon: Icons.notifications_active,
                    color: Colors.amber,
                    index: 1,
                    onTap: () => widget.onNavigate(2),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 32),
          if (displayAds.isNotEmpty) ...[
            const Text(
              'Promotions & Notices',
              style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 160,
              child: PageView.builder(
                itemCount: displayAds.length,
                onPageChanged: (index) =>
                    setState(() => _currentAdIndex = index),
                itemBuilder: (context, index) {
                  final ad = displayAds[index];
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 500),
                    curve: Curves.easeInOut,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(20),
                      gradient: LinearGradient(
                        colors: [Colors.blue.shade400, Colors.blue.shade700],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.blue.withOpacity(0.3),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: Stack(
                      children: [
                        Positioned(
                          right: -20,
                          top: -20,
                          child: Icon(
                            _getCourseIcon(ad.course),
                            size: 120,
                            color: Colors.white.withOpacity(0.1),
                          ),
                        ),
                        Padding(
                          padding: const EdgeInsets.all(24),
                          child: Row(
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Hero(
                                      tag: 'ad_title_${ad.id}',
                                      child: Material(
                                        color: Colors.transparent,
                                        child: Text(
                                          ad.title,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 22,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 8),
                                    Text(
                                      ad.description,
                                      style: const TextStyle(
                                        color: Colors.white70,
                                        fontSize: 16,
                                      ),
                                      maxLines: 2,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ],
                                ),
                              ),
                              TweenAnimationBuilder<double>(
                                tween: Tween(begin: 0.8, end: 1.0),
                                duration: const Duration(seconds: 2),
                                curve: Curves.easeInOutSine,
                                builder: (context, val, child) {
                                  return Transform.scale(
                                    scale: val,
                                    child: child,
                                  );
                                },
                                onEnd: () {}, // For looping if needed
                                child: Container(
                                  padding: const EdgeInsets.all(12),
                                  decoration: BoxDecoration(
                                    color: Colors.white.withOpacity(0.2),
                                    shape: BoxShape.circle,
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.white.withOpacity(0.1),
                                        blurRadius: 10,
                                        spreadRadius: 2,
                                      ),
                                    ],
                                  ),
                                  child: Icon(
                                    _getCourseIcon(ad.course),
                                    color: Colors.white,
                                    size: 40,
                                  ),
                                ),
                              ),
                              if (ad.imageUrl != null)
                                Padding(
                                  padding: const EdgeInsets.only(left: 12),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Image.network(
                                      ad.imageUrl!,
                                      width: 60,
                                      height: 60,
                                      fit: BoxFit.cover,
                                      errorBuilder:
                                          (context, error, stackTrace) =>
                                              const SizedBox.shrink(),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(displayAds.length, (index) {
                return Container(
                  width: 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: _currentAdIndex == index
                        ? Colors.blue
                        : Colors.grey.shade300,
                  ),
                );
              }),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildAnimatedCard({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required int index,
    required VoidCallback onTap,
  }) {
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + (index * 150)),
      curve: Curves.elasticOut,
      builder: (context, val, child) {
        return Transform.translate(
          offset: Offset(0, 50 * (1 - val)),
          child: Opacity(opacity: val.clamp(0.0, 1.0), child: child),
        );
      },
      child: _DashboardCard(
        title: title,
        value: value,
        icon: icon,
        color: color,
        onTap: onTap,
      ),
    );
  }

  IconData _getCourseIcon(String course) {
    switch (course) {
      case 'Computer':
        return Icons.computer;
      case 'Health':
        return Icons.medical_services;
      case 'English':
        return Icons.translate;
      case 'Primary school':
        return Icons.school;
      default:
        return Icons.campaign;
    }
  }

  Widget _buildSimpleFeeStatusCard() {
    final totalDue = widget.currentUser.balance;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: totalDue > 0
                ? [Colors.orange.shade50, Colors.red.shade50]
                : [Colors.green.shade50, Colors.teal.shade50],
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.5),
                shape: BoxShape.circle,
              ),
              child: Icon(
                totalDue > 0
                    ? Icons.account_balance_wallet
                    : Icons.check_circle,
                size: 40,
                color: totalDue > 0
                    ? Colors.red.shade700
                    : Colors.green.shade700,
              ),
            ),
            const SizedBox(width: 20),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Total Unpaid Balance',
                    style: TextStyle(
                      fontSize: 16,
                      color: Colors.grey.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '\$${totalDue.toStringAsFixed(0)}',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: totalDue > 0
                          ? Colors.red.shade900
                          : Colors.green.shade900,
                    ),
                  ),
                  if (totalDue > 0)
                    Text(
                      'Please clear your dues as soon as possible.',
                      style: TextStyle(
                        color: Colors.red.shade700,
                        fontSize: 12,
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceCard() {
    final myAttendance = widget.attendance
        .where((r) => r.studentId == widget.currentUser.username)
        .toList();

    final today = DateTime.now();
    final todayStr =
        '${today.year}-${today.month.toString().padLeft(2, '0')}-${today.day.toString().padLeft(2, '0')}';
    final todayRecords = myAttendance.where((r) => r.date == todayStr).toList();
    final todayStatus = todayRecords.isNotEmpty
        ? todayRecords.first.status
        : 'Not marked';

    final presentCount = myAttendance
        .where((r) => r.status == 'Present')
        .length;
    final absentCount = myAttendance.where((r) => r.status == 'Absent').length;
    final total = myAttendance.length;

    final presentPercent = total == 0 ? 0.0 : (presentCount / total) * 100;
    final absentPercent = total == 0 ? 0.0 : (absentCount / total) * 100;

    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text(
                  'Attendance Summary',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
                if (total > 0)
                  TextButton(
                    onPressed: () => widget.onNavigate(3),
                    child: const Text('View Full History'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Today: $todayStr',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      todayStatus,
                      style: TextStyle(
                        color: todayStatus == 'Present'
                            ? Colors.green
                            : todayStatus == 'Absent'
                            ? Colors.red
                            : Colors.grey,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                if (total > 0)
                  Chip(
                    label: Text(
                      total == 1 ? '1 record' : '$total records',
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    backgroundColor: Colors.blue.shade50,
                  ),
              ],
            ),
            const SizedBox(height: 16),
            if (total == 0)
              const Center(
                child: Padding(
                  padding: EdgeInsets.all(16.0),
                  child: Text('No attendance records yet.'),
                ),
              )
            else ...[
              SizedBox(
                height: 180,
                child: PieChart(
                  PieChartData(
                    sections: [
                      PieChartSectionData(
                        value: presentPercent,
                        title: '${presentPercent.toStringAsFixed(0)}%',
                        color: Colors.green,
                        radius: 50,
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      PieChartSectionData(
                        value: absentPercent,
                        title: '${absentPercent.toStringAsFixed(0)}%',
                        color: Colors.red,
                        radius: 50,
                        titleStyle: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                    centerSpaceRadius: 40,
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _StatusChip(
                    label: 'Present: $presentCount',
                    color: Colors.green,
                  ),
                  _StatusChip(label: 'Absent: $absentCount', color: Colors.red),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildFeeStatusCard() {
    final feeAmount = widget.currentUser.feeAmount;
    final balance = widget.currentUser.balance;
    final status = widget.currentUser.feeStatus;
    final paymentDate = widget.currentUser.paymentDate;
    final feeMonth = widget.currentUser.feeMonth;
    final paidAmount = (feeAmount - balance).clamp(0.0, double.infinity);

    return Card(
      elevation: 8,
      shadowColor: balance > 0
          ? Colors.red.withOpacity(0.3)
          : Colors.green.withOpacity(0.3),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: balance > 0
                ? [Colors.white, Colors.red.shade50]
                : [Colors.white, Colors.green.shade50],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'Fee Status',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  Chip(
                    label: Text(status),
                    backgroundColor: status == 'Paid'
                        ? Colors.green.shade100
                        : status == 'Unpaid'
                        ? Colors.red.shade100
                        : Colors.grey.shade200,
                    labelStyle: TextStyle(
                      color: status == 'Paid'
                          ? Colors.green.shade900
                          : status == 'Unpaid'
                          ? Colors.red.shade900
                          : Colors.grey.shade800,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _FeeInfoTile(
                    label: 'Fee Amount',
                    value: '\$${feeAmount.toStringAsFixed(0)}',
                    color: Colors.blueGrey,
                  ),
                  _FeeInfoTile(
                    label: 'Paid',
                    value: '\$${paidAmount.toStringAsFixed(0)}',
                    color: Colors.green,
                  ),
                ],
              ),
              const Divider(height: 32),
              Center(
                child: Column(
                  children: [
                    Text(
                      'Outstanding Balance',
                      style: TextStyle(
                        color: Colors.grey.shade700,
                        fontSize: 14,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '\$${balance.toStringAsFixed(0)}',
                      style: TextStyle(
                        fontSize: 42,
                        fontWeight: FontWeight.bold,
                        color: balance > 0 ? Colors.red : Colors.green,
                      ),
                    ),
                    if (paymentDate != null) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Last payment: ${paymentDate.split('T').first}',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ] else if (feeMonth != null && feeMonth.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Fee month: $feeMonth',
                        style: TextStyle(
                          color: Colors.grey.shade600,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StatusChip extends StatelessWidget {
  final String label;
  final Color color;
  const _StatusChip({required this.label, required this.color});
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 8),
        Text(label, style: const TextStyle(fontWeight: FontWeight.bold)),
      ],
    );
  }
}

class _FeeInfoTile extends StatelessWidget {
  final String label;
  final String value;
  final Color? color;

  const _FeeInfoTile({required this.label, required this.value, this.color});

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(
              color: Colors.grey.shade700,
              fontSize: 12,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }
}

class StudentAttendanceHistory extends StatelessWidget {
  final User currentUser;
  final List<AttendanceRecord> attendance;

  const StudentAttendanceHistory({
    super.key,
    required this.currentUser,
    required this.attendance,
  });

  @override
  Widget build(BuildContext context) {
    final myAttendance =
        attendance.where((r) => r.studentId == currentUser.username).toList()
          ..sort((a, b) => b.date.compareTo(a.date));

    final presentCount = myAttendance
        .where((r) => r.status == 'Present')
        .length;
    final absentCount = myAttendance.where((r) => r.status == 'Absent').length;

    return Scaffold(
      appBar: AppBar(title: const Text('My Attendance History')),
      body: myAttendance.isEmpty
          ? const Center(child: Text('No attendance records found.'))
          : SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Card(
                    elevation: 4,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _StatusChip(
                            label: 'Present: $presentCount',
                            color: Colors.green,
                          ),
                          _StatusChip(
                            label: 'Absent: $absentCount',
                            color: Colors.red,
                          ),
                          _StatusChip(
                            label: 'Total: ${myAttendance.length}',
                            color: Colors.blue,
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Attendance Records',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8),
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: myAttendance.length,
                    itemBuilder: (context, index) {
                      final record = myAttendance[index];
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: ListTile(
                          leading: Icon(
                            record.status == 'Present'
                                ? Icons.check_circle
                                : Icons.cancel,
                            color: record.status == 'Present'
                                ? Colors.green
                                : Colors.red,
                          ),
                          title: Text(record.date),
                          subtitle: Text(record.status),
                          trailing: Text(
                            record.status,
                            style: TextStyle(
                              color: record.status == 'Present'
                                  ? Colors.green
                                  : Colors.red,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
    );
  }
}

class StudentExams extends StatelessWidget {
  final User currentUser;

  const StudentExams({super.key, required this.currentUser});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: currentUser.exams.isEmpty
          ? const Center(child: Text('No exams assigned yet.'))
          : ListView.builder(
              itemCount: currentUser.exams.length,
              itemBuilder: (context, index) {
                final exam = currentUser.exams[index];
                return Card(
                  child: ListTile(
                    title: Text(exam.title),
                    subtitle: Text('Date: ${exam.date} • Grade: ${exam.grade}'),
                  ),
                );
              },
            ),
    );
  }
}

class StudentNotifications extends StatelessWidget {
  final User currentUser;
  const StudentNotifications({super.key, required this.currentUser});

  static const _emojis = ['👍', '❤️', '😊', '😮', '🎉'];

  void _toggleReaction(String docId, String emoji) {
    final ref = FirebaseFirestore.instance
        .collection('announcements')
        .doc(docId);
    ref.get().then((doc) {
      if (!doc.exists) return;
      final raw = (doc.data()!['reactions'] as Map<String, dynamic>?) ?? {};
      final reactions = raw.map(
        (k, v) => MapEntry(k, List<String>.from((v as List?) ?? [])),
      );
      final users = List<String>.from(reactions[emoji] ?? []);
      if (users.contains(currentUser.username)) {
        users.remove(currentUser.username);
      } else {
        users.add(currentUser.username);
      }
      reactions[emoji] = users;
      ref.update({'reactions': reactions});
    });
  }

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('announcements')
          .snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator());
        }
        final notes =
            (snapshot.data?.docs ?? [])
                .map(
                  (d) => NotificationItem.fromMap(
                    d.data() as Map<String, dynamic>,
                    d.id,
                  ),
                )
                .where(
                  (n) =>
                      n.targetId == 'all' || n.targetId == currentUser.username,
                )
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));

        if (notes.isEmpty) {
          return const Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.notifications_none, size: 64, color: Colors.grey),
                SizedBox(height: 12),
                Text(
                  'No notifications yet.',
                  style: TextStyle(color: Colors.grey),
                ),
              ],
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: notes.length,
          itemBuilder: (context, i) {
            final note = notes[i];
            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              elevation: 3,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundColor: appPrimaryColor.withValues(
                            alpha: 0.15,
                          ),
                          child: const Icon(
                            Icons.campaign,
                            color: appPrimaryColor,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                note.sender ?? 'Admin',
                                style: const TextStyle(
                                  fontWeight: FontWeight.bold,
                                  color: appPrimaryColor,
                                ),
                              ),
                              Text(
                                note.date,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Text(note.message, style: const TextStyle(fontSize: 15)),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      children: _emojis.map((emoji) {
                        final users = note.reactions[emoji] ?? [];
                        final mine = users.contains(currentUser.username);
                        return GestureDetector(
                          onTap: () => _toggleReaction(note.id, emoji),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 5,
                            ),
                            decoration: BoxDecoration(
                              color: mine
                                  ? appPrimaryColor.withValues(alpha: 0.12)
                                  : Colors.grey.shade100,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(
                                color: mine
                                    ? appPrimaryColor
                                    : Colors.grey.shade300,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  emoji,
                                  style: const TextStyle(fontSize: 16),
                                ),
                                if (users.isNotEmpty) ...[
                                  const SizedBox(width: 4),
                                  Text(
                                    '${users.length}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: mine
                                          ? appPrimaryColor
                                          : Colors.grey,
                                      fontWeight: mine
                                          ? FontWeight.bold
                                          : FontWeight.normal,
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }
}

class CompactInfoCard extends StatelessWidget {
  final String label;
  final String value;

  const CompactInfoCard({super.key, required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        border: Border.all(color: Theme.of(context).colorScheme.primary),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

class AdminAttendance extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final List<AttendanceRecord> attendance;
  final void Function(String studentId, String date, String status)
  onAddAttendance;
  final void Function(String attendanceId) onDeleteAttendance;

  const AdminAttendance({
    super.key,
    required this.users,
    required this.currentUser,
    required this.attendance,
    required this.onAddAttendance,
    required this.onDeleteAttendance,
  });

  @override
  State<AdminAttendance> createState() => _AdminAttendanceState();
}

class _AdminAttendanceState extends State<AdminAttendance> {
  DateTime _selectedDate = DateTime.now();
  String _selectedCourse = 'All';
  final Map<String, String> _localStatus = {};

  @override
  Widget build(BuildContext context) {
    final availableStudents = visibleStudentsFor(
      widget.currentUser,
      widget.users,
    );
    final courseFilters = [
      'All',
      ...availableStudents
          .map((student) => student.course)
          .whereType<String>()
          .toSet()
          .toList()
        ..sort(),
    ];
    final selectedCourseValue = courseFilters.contains(_selectedCourse)
        ? _selectedCourse
        : 'All';
    final students = availableStudents
        .where(
          (u) =>
              selectedCourseValue == 'All' || u.course == selectedCourseValue,
        )
        .toList();
    final dateStr =
        "${_selectedDate.year}-${_selectedDate.month.toString().padLeft(2, '0')}-${_selectedDate.day.toString().padLeft(2, '0')}";

    return Scaffold(
      appBar: AppBar(
        title: Text('Attendance: $dateStr'),
        actions: [
          IconButton(
            icon: const Icon(Icons.history),
            tooltip: 'Attendance History',
            onPressed: () => _showHistoryDialog(),
          ),
          IconButton(
            icon: const Icon(Icons.calendar_today),
            onPressed: () async {
              final picked = await showDatePicker(
                context: context,
                initialDate: _selectedDate,
                firstDate: DateTime(2024),
                lastDate: DateTime.now(),
              );
              if (picked != null) setState(() => _selectedDate = picked);
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: DropdownButtonFormField<String>(
              initialValue: selectedCourseValue,
              decoration: const InputDecoration(labelText: 'Filter by Course'),
              items: courseFilters
                  .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                  .toList(),
              onChanged: (v) => setState(() => _selectedCourse = v!),
            ),
          ),
          Expanded(
            child: ListView.builder(
              itemCount: students.length,
              itemBuilder: (context, index) {
                final student = students[index];
                final records = widget.attendance
                    .where(
                      (r) =>
                          r.studentId == student.username && r.date == dateStr,
                    )
                    .toList();

                final currentStatus =
                    _localStatus["${student.username}-$dateStr"] ??
                    (records.isNotEmpty ? records.first.status : null);

                return Card(
                  margin: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 4,
                  ),
                  child: ListTile(
                    leading: CircleAvatar(
                      backgroundColor: student.blocked
                          ? Colors.red.shade100
                          : Colors.blue.shade100,
                      child: Icon(
                        student.blocked ? Icons.block : Icons.person,
                        size: 20,
                      ),
                    ),
                    title: Text(
                      student.displayName ?? student.username,
                      style: TextStyle(
                        decoration: student.blocked
                            ? TextDecoration.lineThrough
                            : null,
                        color: student.blocked ? Colors.grey : null,
                      ),
                    ),
                    subtitle: Text(student.username),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        ElevatedButton(
                          onPressed: () {
                            final newStatus = 'Present';
                            setState(() {
                              _localStatus["${student.username}-$dateStr"] =
                                  newStatus;
                            });
                            widget.onAddAttendance(
                              student.username,
                              dateStr,
                              newStatus,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: currentStatus == 'Present'
                                ? Colors.green
                                : Colors.grey.shade300,
                            foregroundColor: currentStatus == 'Present'
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('P'),
                        ),
                        const SizedBox(width: 8),
                        ElevatedButton(
                          onPressed: () {
                            final newStatus = 'Absent';
                            setState(() {
                              _localStatus["${student.username}-$dateStr"] =
                                  newStatus;
                            });
                            widget.onAddAttendance(
                              student.username,
                              dateStr,
                              newStatus,
                            );
                          },
                          style: ElevatedButton.styleFrom(
                            backgroundColor: currentStatus == 'Absent'
                                ? Colors.red
                                : Colors.grey.shade300,
                            foregroundColor: currentStatus == 'Absent'
                                ? Colors.white
                                : Colors.black,
                          ),
                          child: const Text('A'),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  void _showHistoryDialog() {
    showDialog(
      context: context,
      builder: (context) {
        final visibleStudentIds = visibleStudentsFor(
          widget.currentUser,
          widget.users,
        ).map((student) => student.username).toSet();
        final sortedRecords =
            List<AttendanceRecord>.from(widget.attendance)
                .where((record) => visibleStudentIds.contains(record.studentId))
                .toList()
              ..sort((a, b) => b.date.compareTo(a.date));

        return AlertDialog(
          title: const Row(
            children: [
              Icon(Icons.history, color: Colors.blue),
              SizedBox(width: 8),
              Text('Attendance Records'),
            ],
          ),
          content: SizedBox(
            width: 600,
            child: sortedRecords.isEmpty
                ? const Center(child: Text('No attendance records found.'))
                : SingleChildScrollView(
                    child: DataTable(
                      columns: const [
                        DataColumn(label: Text('Date')),
                        DataColumn(label: Text('Student ID')),
                        DataColumn(label: Text('Status')),
                      ],
                      rows: sortedRecords.map((r) {
                        return DataRow(
                          cells: [
                            DataCell(Text(r.date)),
                            DataCell(Text(r.studentId)),
                            DataCell(
                              Text(
                                r.status,
                                style: TextStyle(
                                  color: r.status == 'Present'
                                      ? Colors.green
                                      : Colors.red,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        );
                      }).toList(),
                    ),
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Close'),
            ),
            ElevatedButton.icon(
              onPressed: () {
                // Basic web print hint
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text(
                      'Use Browser Print (Ctrl+P) to print this view.',
                    ),
                  ),
                );
              },
              icon: const Icon(Icons.print),
              label: const Text('Print'),
            ),
          ],
        );
      },
    );
  }
}

class AdminFees extends StatefulWidget {
  final List<User> users;
  final User currentUser;
  final List<FeeRecord> fees;
  final void Function(
    String studentId,
    double total,
    double paid,
    String date,
    String status, {
    String? studentName,
  })
  onAddFee;
  final void Function(String feeId) onDeleteFee;

  const AdminFees({
    super.key,
    required this.users,
    required this.currentUser,
    required this.fees,
    required this.onAddFee,
    required this.onDeleteFee,
  });

  @override
  State<AdminFees> createState() => _AdminFeesState();
}

class _AdminFeesState extends State<AdminFees> {
  void _showManageFeeDialog(User student) {
    final currentPaid = (student.feeAmount - student.balance).clamp(
      0.0,
      double.infinity,
    );
    final paymentController = TextEditingController(
      text: student.balance.toStringAsFixed(0),
    );
    final adjustTotalController = TextEditingController(text: '0');

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) {
          final currentTotal = student.feeAmount;
          final currentBalance = student.balance;
          final currentPaid = (currentTotal - currentBalance).clamp(
            0.0,
            double.infinity,
          );
          final payment = double.tryParse(paymentController.text.trim()) ?? 0.0;
          final adjust =
              double.tryParse(adjustTotalController.text.trim()) ?? 0.0;
          final newTotal = (currentTotal + adjust).clamp(0.0, double.infinity);
          final newPaid = (currentPaid + payment).clamp(0.0, newTotal);
          final dueAmount = (newTotal - newPaid).clamp(0.0, double.infinity);
          final newStatus = dueAmount <= 0 ? 'Paid' : 'Unpaid';

          return AlertDialog(
            title: Text(
              'Manage Fee for ${student.displayName ?? student.username}',
            ),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Current Total: \$${currentTotal.toStringAsFixed(0)}'),
                Text('Current Paid: \$${currentPaid.toStringAsFixed(0)}'),
                Text('Remaining Due: \$${currentBalance.toStringAsFixed(0)}'),
                const SizedBox(height: 12),
                TextField(
                  controller: paymentController,
                  decoration: const InputDecoration(
                    labelText: 'Payment Amount',
                    prefixIcon: Icon(Icons.payments),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: adjustTotalController,
                  decoration: const InputDecoration(
                    labelText: 'Adjust Total (Increase/Decrease)',
                    prefixIcon: Icon(Icons.edit),
                    border: OutlineInputBorder(),
                  ),
                  keyboardType: TextInputType.number,
                  onChanged: (_) => setDialogState(() {}),
                ),
                const SizedBox(height: 12),
                Text('Updated Total: \$${newTotal.toStringAsFixed(0)}'),
                Text('Updated Paid: \$${newPaid.toStringAsFixed(0)}'),
                Text('Updated Due: \$${dueAmount.toStringAsFixed(0)}'),
                Text('Status: $newStatus'),
              ],
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: const Text('Cancel'),
              ),
              ElevatedButton(
                onPressed: () {
                  final payment =
                      double.tryParse(paymentController.text.trim()) ?? 0.0;
                  final adjust =
                      double.tryParse(adjustTotalController.text.trim()) ?? 0.0;
                  final totalAmount = (student.feeAmount + adjust).clamp(
                    0.0,
                    double.infinity,
                  );
                  final paidAmount = (currentPaid + payment).clamp(
                    0.0,
                    totalAmount,
                  );
                  final status = paidAmount >= totalAmount ? 'Paid' : 'Unpaid';

                  widget.onAddFee(
                    student.username,
                    totalAmount,
                    paidAmount,
                    DateTime.now().toIso8601String(),
                    status,
                    studentName: student.displayName,
                  );
                  setState(() {});
                  Navigator.pop(context);
                },
                child: const Text('Save Changes'),
              ),
            ],
          );
        },
      ),
    );
  }

  Color _statusColor(String status) {
    switch (status) {
      case 'Paid':
        return Colors.green;
      case 'Unpaid':
        return Colors.red;
      default:
        return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    final students = widget.users
        .where((u) => u.role == UserRole.student)
        .toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Fee Management'), elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Card(
            elevation: 4,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: DataTable(
              headingRowColor: WidgetStateProperty.all(Colors.blue.shade50),
              columns: const [
                DataColumn(
                  label: Text(
                    'Name',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Course',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Class',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Month',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Fee',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Paid',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Balance',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Status',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
                DataColumn(
                  label: Text(
                    'Action',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                ),
              ],
              rows: students.map((student) {
                final totalFee = student.feeAmount;
                final balance = student.balance;
                final paidAmount = (totalFee - balance).clamp(
                  0.0,
                  double.infinity,
                );
                final status = totalFee <= 0
                    ? 'No Fee'
                    : balance <= 0
                    ? 'Paid'
                    : 'Unpaid';
                return DataRow(
                  cells: [
                    DataCell(Text(student.displayName ?? student.username)),
                    DataCell(Text(student.course ?? '-')),
                    DataCell(
                      Text(
                        student.course != null &&
                                student.course!.startsWith('Primary school - ')
                            ? student.course!.split(' - ').last
                            : '-',
                      ),
                    ),
                    DataCell(
                      Text(
                        student.paymentDate != null
                            ? student.paymentDate!.split('T').first
                            : (student.feeMonth ?? '-'),
                      ),
                    ),
                    DataCell(
                      Text(
                        totalFee > 0 ? '\$${totalFee.toStringAsFixed(0)}' : '-',
                      ),
                    ),
                    DataCell(
                      Text(
                        paidAmount > 0
                            ? '\$${paidAmount.toStringAsFixed(0)}'
                            : '-',
                      ),
                    ),
                    DataCell(
                      Text(
                        balance > 0 ? '\$${balance.toStringAsFixed(0)}' : '0',
                      ),
                    ),
                    DataCell(
                      Text(
                        status,
                        style: TextStyle(
                          color: _statusColor(status),
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    DataCell(
                      totalFee <= 0
                          ? ElevatedButton(
                              onPressed: () => _showSetFeeDialog(student),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                              child: const Text('Set Fee'),
                            )
                          : ElevatedButton(
                              onPressed: () => _showManageFeeDialog(student),
                              style: ElevatedButton.styleFrom(
                                backgroundColor: Colors.blue,
                              ),
                              child: const Text('Manage Fee'),
                            ),
                    ),
                  ],
                );
              }).toList(),
            ),
          ),
        ),
      ),
    );
  }

  void _showSetFeeDialog(User student) {
    final totalController = TextEditingController();
    final feeDateOptions = List.generate(12, (index) {
      final year = DateTime.now().year;
      final month = (index + 1).toString().padLeft(2, '0');
      return '$year-$month';
    });
    String selectedFeeMonth = feeDateOptions[DateTime.now().month - 1];
    final monthLabels = const [
      'Jan',
      'Feb',
      'Mar',
      'Apr',
      'May',
      'Jun',
      'Jul',
      'Aug',
      'Sep',
      'Oct',
      'Nov',
      'Dec',
    ];

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text('Set Fee for ${student.displayName ?? student.username}'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: totalController,
                decoration: const InputDecoration(
                  labelText: 'Total Fee Amount (\$)',
                  prefixIcon: Icon(Icons.attach_money),
                  border: OutlineInputBorder(),
                ),
                keyboardType: TextInputType.number,
                autofocus: true,
              ),
              const SizedBox(height: 16),
              DropdownButtonFormField<String>(
                initialValue: selectedFeeMonth,
                items: feeDateOptions
                    .map(
                      (value) => DropdownMenuItem(
                        value: value,
                        child: Text(
                          '${monthLabels[int.parse(value.split('-')[1]) - 1]} ${value.split('-')[0]}',
                        ),
                      ),
                    )
                    .toList(),
                onChanged: (value) {
                  if (value == null) return;
                  setDialogState(() => selectedFeeMonth = value);
                },
                decoration: const InputDecoration(
                  labelText: 'Fee Month',
                  prefixIcon: Icon(Icons.calendar_month),
                  border: OutlineInputBorder(),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () {
                final total = double.tryParse(totalController.text) ?? 0.0;
                if (total <= 0) return;
                final date = '$selectedFeeMonth-01';
                final feeId =
                    'fee_${student.username}_${date.replaceAll('-', '')}';
                widget.onAddFee(
                  student.username,
                  total,
                  0,
                  date,
                  'Unpaid',
                  studentName: student.displayName,
                );
                setState(() {});
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        ),
      ),
    );
  }
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('About')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: Image.asset(
                'assets/wadajir main logo.jpg',
                width: 110,
                height: 110,
                fit: BoxFit.cover,
                errorBuilder: (_, _, _) => const CircleAvatar(
                  radius: 55,
                  backgroundColor: appPrimaryColor,
                  child: Icon(Icons.school, size: 55, color: Colors.white),
                ),
              ),
            ),
            const SizedBox(height: 16),
            const Text(
              'Wadajir Tuition Center',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: appPrimaryColor,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 6),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: appPrimaryColor,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                'School Management Application',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'Designed to simplify attendance, fee management, exam tracking, and communication for schools.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.grey, fontSize: 14),
            ),
            const SizedBox(height: 28),
            _AboutCard(
              icon: Icons.location_on,
              color: Colors.red,
              title: 'School Location',
              items: const [('📍', 'Degmada Balcad')],
            ),
            const SizedBox(height: 14),
            _AboutCard(
              icon: Icons.school,
              color: appPrimaryColor,
              title: 'School Contacts',
              items: const [
                ('📞', '0619279897'),
                ('📞', '0617177211'),
                ('📞', '0616541130'),
                ('☎', 'Landline: 611307'),
                ('📧', 'wadajirtuition6@gmail.com'),
              ],
            ),
            const SizedBox(height: 14),
            _AboutCard(
              icon: Icons.code,
              color: Colors.green,
              title: 'Developer',
              items: const [
                ('👨‍💻', 'Eng. Sarar'),
                ('📞', '0612341014'),
                ('📧', 'liimoha30@gmail.com'),
              ],
            ),
            const SizedBox(height: 28),
            const Divider(),
            const SizedBox(height: 12),
            Text(
              '© ${DateTime.now().year} Wadajir Tuition Center',
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
            const Text(
              'All rights reserved',
              style: TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _AboutCard extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String title;
  final List<(String, String)> items;
  const _AboutCard({
    required this.icon,
    required this.color,
    required this.title,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 3,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundColor: color.withValues(alpha: 0.15),
                  child: Icon(icon, color: color, size: 20),
                ),
                const SizedBox(width: 10),
                Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ],
            ),
            const Divider(height: 20),
            ...items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    Text(item.$1, style: const TextStyle(fontSize: 18)),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        item.$2,
                        style: const TextStyle(fontSize: 14),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
