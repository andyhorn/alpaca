import 'package:chat_domain/chat_domain.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../bloc/chat.dart';
import 'chat_view.dart';

/// Entry point for the chat feature: builds its bloc from [repository].
class ChatScreen extends StatelessWidget {
  const ChatScreen({super.key, required this.repository});

  final ChatRepository repository;

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (context) => ChatBloc(
        listModels: ListModels(repository),
        sendMessage: SendMessage(repository),
        selectModel: SelectModel(repository),
        getSelectedModel: GetSelectedModel(repository),
      )..add(const ChatStarted()),
      child: const ChatView(),
    );
  }
}
