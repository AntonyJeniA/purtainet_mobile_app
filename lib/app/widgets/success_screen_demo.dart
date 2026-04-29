// Demo page to test the success screen
// You can navigate to this page to see how it looks

import 'package:flutter/material.dart';
import 'success_screen.dart';

class SuccessScreenDemo extends StatelessWidget {
  const SuccessScreenDemo({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Success Screen Demo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text(
                'Reminder Examples',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // CREATE with details
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF00A86B),
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Reminder Created!',
                    subtitle: 'Your reminder has been set',
                    details: [
                      'Date: Dec 25, 2024',
                      'Time: 10:00 AM',
                      'Title: Team Meeting',
                    ],
                  );
                },
                child: const Text('Create Reminder (with details)'),
              ),
              const SizedBox(height: 12),

              // UPDATE with details
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Reminder Updated!',
                    subtitle: 'Changes saved successfully',
                    details: [
                      'New Date: Dec 26, 2024',
                      'New Time: 2:00 PM',
                      'Title: Updated Meeting',
                    ],
                    backgroundColor: Colors.blue,
                  );
                },
                child: const Text('Update Reminder (with details)'),
              ),
              const SizedBox(height: 12),

              // DELETE
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.red.shade400,
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Reminder Deleted!',
                    subtitle: 'The reminder has been removed',
                    details: [
                      'Deleted: Team Meeting',
                      'Time: ${TimeOfDay.now().format(context)}',
                    ],
                    backgroundColor: Colors.red.shade400,
                    icon: Icons.delete_outline,
                  );
                },
                child: const Text('Delete Reminder'),
              ),

              const SizedBox(height: 32),
              const Divider(),
              const SizedBox(height: 16),

              const Text(
                'Other Examples',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),

              // Simple success
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Order Confirmed!',
                    backgroundColor: const Color(0xFF00A86B),
                  );
                },
                child: const Text('Simple Success'),
              ),
              const SizedBox(height: 12),

              // With subtitle only
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Payment Successful!',
                    subtitle: 'Transaction completed',
                    backgroundColor: const Color(0xFF4CAF50),
                  );
                },
                child: const Text('With Subtitle'),
              ),
              const SizedBox(height: 12),

              // Longer duration
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.purple,
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Task Completed!',
                    subtitle: 'Great job!',
                    backgroundColor: Colors.purple,
                    displayDuration: const Duration(seconds: 3),
                  );
                },
                child: const Text('Longer Duration (3s)'),
              ),
              const SizedBox(height: 12),

              // Custom icon
              ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.orange,
                  minimumSize: const Size(250, 50),
                ),
                onPressed: () async {
                  await showSuccessScreen(
                    context: context,
                    title: 'Saved!',
                    subtitle: 'Your changes have been saved',
                    backgroundColor: Colors.orange,
                    icon: Icons.save_outlined,
                  );
                },
                child: const Text('Custom Icon (Save)'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
