import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ==========================================
  // 1. STUDENTS COLLECTION
  // ==========================================

  /// Creates a student profile in the database after successful registration.
  /// The document ID will match the Firebase Auth UID (studentId).
  Future<void> createStudentProfile(String studentId, String email, String name) async {
    try {
      await _db.collection('students').doc(studentId).set({
        'studentId': studentId,
        'email': email,
        'name': name,
      });
    } catch (e) {
      print("Error creating student profile: $e");
      rethrow;
    }
  }

  // ==========================================
  // 2. ATTENDANCE COLLECTION (CRUD)
  // ==========================================

  /// CREATE: Add a new attendance record
  Future<void> addAttendance({
    required String studentId,
    required String courseName,
    required double latitude,
    required double longitude,
  }) async {
    try {
      // Create a reference to a new document with an auto-generated ID
      DocumentReference docRef = _db.collection('attendance').doc();

      await docRef.set({
        'attendanceId': docRef.id, // Save the ID inside the document as requested
        'studentId': studentId,    // Foreign key linking to the students collection
        'courseName': courseName,
        'timestamp': FieldValue.serverTimestamp(), // Let Firebase handle exact server time
        'latitude': latitude,
        'longitude': longitude,
      });
    } catch (e) {
      print("Error adding attendance: $e");
      rethrow;
    }
  }

  /// READ: Fetch attendance records for a specific student as a real-time stream
  Stream<QuerySnapshot> getStudentAttendance(String studentId) {
    return _db
        .collection('attendance')
        .where('studentId', isEqualTo: studentId)
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  /// UPDATE: Edit an existing attendance record (e.g., fixing a typo)
  Future<void> updateAttendanceCourse(String attendanceId, String newCourseName) async {
    try {
      await _db.collection('attendance').doc(attendanceId).update({
        'courseName': newCourseName,
      });
    } catch (e) {
      print("Error updating attendance: $e");
      rethrow;
    }
  }

  /// DELETE: Remove an attendance record
  Future<void> deleteAttendance(String attendanceId) async {
    try {
      await _db.collection('attendance').doc(attendanceId).delete();
    } catch (e) {
      print("Error deleting attendance: $e");
      rethrow;
    }
  }
}