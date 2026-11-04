import 'package:flutter/material.dart';

/// Placeholder for the chat feature, which lands with Phase 1 completion.
class ChatStubView extends StatelessWidget {
  const ChatStubView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Chat')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Text('Chat is coming soon.'),
        ),
      ),
    );
  }
}
