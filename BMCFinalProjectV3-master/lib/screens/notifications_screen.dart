import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen({super.key});

  Future<void> _markAsRead(String docId) async {
    await FirebaseFirestore.instance
        .collection('notifications')
        .doc(docId)
        .update({'isRead': true});
  }

  @override
  Widget build(BuildContext context) {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return const Scaffold(
        body: Center(child: Text("Please log in to view notifications")),
      );
    }

    print('Current user UID: ${user.uid}'); // Debug

    return Scaffold(
      appBar: AppBar(
        //  UI CHANGE: Set AppBar background color to greenAccent
        backgroundColor: Colors.greenAccent,
        title: const Text(
          'Notifications',
          // ️ UI CHANGE: Set title text color to white for contrast
          style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
        ),
        //  UI CHANGE: Set back button color to white
        iconTheme: const IconThemeData(color: Colors.black),
        elevation: 0, // Optional: remove shadow
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('notifications')
            .where('userId', isEqualTo: user.uid)
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          // Debug prints removed for cleaner production code, but left here for now
          /*
          print('Stream state: ${snapshot.connectionState}');
          print('Has data: ${snapshot.hasData}');
          print('Has error: ${snapshot.hasError}');
          if (snapshot.hasError) {
            print('Stream error: ${snapshot.error}');
          }
          if (snapshot.hasData) {
            print('Number of docs: ${snapshot.data!.docs.length}');
            for (var doc in snapshot.data!.docs) {
              print('Doc data: ${doc.data()}');
            }
          }
          */

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}'),
            );
          }

          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text('No notifications yet.'));
          }

          final notifications = snapshot.data!.docs;

          return ListView.builder(
            itemCount: notifications.length,
            itemBuilder: (context, index) {
              final notif = notifications[index];
              final data = notif.data() as Map<String, dynamic>;

              final isRead = data['isRead'] ?? false;
              final title = data['title'] ?? 'No Title';
              final body = data['body'] ?? 'No Body';
              final createdAt = (data['createdAt'] as Timestamp?)?.toDate();

              return InkWell(
                onTap: () async {
                  if (!isRead) {
                    await _markAsRead(notif.id);
                  }
                  // Optional: Add navigation here to the related order or screen
                },
                child: Container(
                  //  UI REMAINS: Blue tint for unread notifications
                  color: isRead ? Colors.white : Colors.blue.withOpacity(0.1),
                  padding: const EdgeInsets.all(12.0),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                fontWeight: isRead ? FontWeight.normal : FontWeight.bold,
                                fontSize: 16,
                              ),
                            ),
                          ),
                          //  UI REMAINS: Blue circle for unread
                          if (!isRead)
                            const Icon(Icons.circle, color: Colors.blue, size: 8),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(body),
                      if (createdAt != null)
                        Text(
                          // Optional: Format the date more nicely here
                          '${createdAt.toLocal()}',
                          style: const TextStyle(
                            color: Colors.grey,
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}