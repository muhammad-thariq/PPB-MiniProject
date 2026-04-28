import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import '../services/auth_service.dart';
import '../services/database_service.dart';
import '../utils/location_service.dart';
import '../utils/notification_service.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final AuthService _authService = AuthService();
  final DatabaseService _dbService = DatabaseService();
  final TextEditingController _courseController = TextEditingController();

  bool _isAdding = false;

  // --- CREATE ---
  Future<void> _addAttendance() async {
    final courseName = _courseController.text.trim();
    if (courseName.isEmpty) {
      _showSnackBar('Please enter a course name');
      return;
    }

    setState(() => _isAdding = true);

    try {
      // 1. Fetch GPS Location
      Position position = await LocationService.getCurrentLocation();

      // 2. Save to Firestore
      final userId = _authService.currentUserId;
      if (userId != null) {
        await _dbService.addAttendance(
          studentId: userId,
          courseName: courseName,
          latitude: position.latitude,
          longitude: position.longitude,
        );

        // 3. Trigger Notification
        await NotificationService.showNotification(
          title: 'Attendance Saved',
          body: 'Successfully recorded attendance for $courseName.',
        );

        _courseController.clear();
        _showSnackBar('Attendance added successfully!');
      }
    } catch (e) {
      _showSnackBar(e.toString().replaceAll('Exception: ', ''));
    } finally {
      setState(() => _isAdding = false);
    }
  }

  // --- UPDATE ---
  Future<void> _editAttendance(String attendanceId, String currentName) async {
    final TextEditingController editController = TextEditingController(text: currentName);

    await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit Course Name'),
        content: TextField(
          controller: editController,
          decoration: const InputDecoration(border: OutlineInputBorder()),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () async {
              if (editController.text.trim().isNotEmpty) {
                await _dbService.updateAttendanceCourse(attendanceId, editController.text.trim());
                await NotificationService.showNotification(
                  title: 'Attendance Updated',
                  body: 'Course name changed successfully.',
                );
                if (mounted) Navigator.pop(context);
              }
            },
            child: const Text('Save'),
          ),
        ],
      ),
    );
  }

  // --- DELETE ---
  Future<void> _deleteAttendance(String attendanceId) async {
    try {
      await _dbService.deleteAttendance(attendanceId);
      await NotificationService.showNotification(
        title: 'Attendance Deleted',
        body: 'The record was removed from your list.',
      );
    } catch (e) {
      _showSnackBar('Failed to delete: $e');
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final userId = _authService.currentUserId;

    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('My Attendance List', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.blueAccent,
        foregroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () => _authService.signOut(),
          ),
        ],
      ),
      body: Column(
        children: [
          // Input Section
          Container(
            padding: const EdgeInsets.all(16),
            color: Colors.white,
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _courseController,
                    decoration: const InputDecoration(
                      hintText: 'Enter Course Name...',
                      border: OutlineInputBorder(),
                      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                _isAdding
                    ? const CircularProgressIndicator()
                    : ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blueAccent,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 20),
                  ),
                  onPressed: _addAttendance,
                  child: const Text('Add'),
                ),
              ],
            ),
          ),

          // List Section
          Expanded(
            child: userId == null
                ? const Center(child: Text('User not found.'))
                : StreamBuilder<QuerySnapshot>(
              stream: _dbService.getStudentAttendance(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                  return const Center(child: Text('No attendance records yet.', style: TextStyle(color: Colors.grey)));
                }

                final docs = snapshot.data!.docs;

                return ListView.builder(
                  itemCount: docs.length,
                  padding: const EdgeInsets.all(12),
                  itemBuilder: (context, index) {
                    final data = docs[index].data() as Map<String, dynamic>;
                    final docId = docs[index].id;

                    return Card(
                      elevation: 0,
                      margin: const EdgeInsets.only(bottom: 8),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(8),
                        side: BorderSide(color: Colors.grey.shade300),
                      ),
                      child: ListTile(
                        title: Text(data['courseName'] ?? 'Unknown Course', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Builder(
                            builder: (context) {
                              // 1. Safely extract and format the timestamp
                              String formattedDate = 'Syncing time...';
                              if (data['timestamp'] != null) {
                                DateTime dateTime = (data['timestamp'] as Timestamp).toDate();
                                formattedDate = DateFormat('MMM dd, yyyy - hh:mm a').format(dateTime);
                              }

                              // 2. Display Date above the GPS coordinates
                              return Padding(
                                padding: const EdgeInsets.only(top: 4.0),
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      formattedDate,
                                      style: const TextStyle(fontWeight: FontWeight.w500, color: Colors.blueGrey),
                                    ),
                                    const SizedBox(height: 4),
                                    Text(
                                      'Lat: ${data['latitude']?.toStringAsFixed(4)}, Lng: ${data['longitude']?.toStringAsFixed(4)}',
                                      style: const TextStyle(fontSize: 12),
                                    ),
                                  ],
                                ),
                              );
                            }
                        ),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: const Icon(Icons.edit, color: Colors.blue),
                              onPressed: () => _editAttendance(docId, data['courseName']),
                            ),
                            IconButton(
                              icon: const Icon(Icons.delete, color: Colors.red),
                              onPressed: () => _deleteAttendance(docId),
                            ),
                          ],
                        ),
                      ),
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}