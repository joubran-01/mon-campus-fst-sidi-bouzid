import 'package:flutter/material.dart';
import '../services/assistant_service.dart';
import '../services/auth_service.dart';
import '../theme/app_colors.dart';
import '../widgets/common_widgets.dart';

class AssistantScreen extends StatefulWidget {
  final AppUser? user;
  const AssistantScreen({super.key, this.user});

  @override
  State<AssistantScreen> createState() => _AssistantScreenState();
}

class _ChatMessage {
  final String text;
  final bool fromUser;
  const _ChatMessage(this.text, this.fromUser);
}

class _AssistantScreenState extends State<AssistantScreen> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<_ChatMessage> _messages = [];
  bool _typing = false;

  final _suggestions = const [
    'Quel est mon prochain cours ?',
    "Mon planning d'aujourd'hui",
    'Où est mon examen de demain ?',
    'Quelles salles sont libres ?',
    'Quelle est la dernière annonce ?',
  ];

  @override
  void initState() {
    super.initState();
    final name = widget.user?.name.split(' ').first ?? '';
    _messages.add(_ChatMessage(
      'Bonjour${name.isNotEmpty ? ' $name' : ''} ! Je suis l’assistant Mon Campus. Je peux t’aider avec ton planning, tes examens, les salles libres, les annonces et les infos utiles de la FST.',
      false,
    ));
  }

  @override
  void dispose() {
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _send([String? preset]) async {
    final text = (preset ?? _controller.text).trim();
    if (text.isEmpty || _typing) return;
    setState(() {
      _messages.add(_ChatMessage(text, true));
      _typing = true;
      _controller.clear();
    });
    _scrollDown();
    final answer = await AssistantService.answer(text, groupName: widget.user?.groupName);
    if (!mounted) return;
    setState(() {
      _typing = false;
      _messages.add(_ChatMessage(answer, false));
    });
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scrollController.hasClients) return;
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent + 140,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Expanded(
          child: ListView(
            controller: _scrollController,
            padding: const EdgeInsets.all(16),
            children: [
              const SectionTitle(
                title: 'Assistant campus',
                subtitle: 'Pose ta question naturellement, je te réponds clairement',
              ),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _suggestions
                    .map((s) => ActionChip(label: Text(s), onPressed: () => _send(s)))
                    .toList(),
              ),
              const SizedBox(height: 16),
              ..._messages.map(_bubble),
              if (_typing)
                const Align(
                  alignment: Alignment.centerLeft,
                  child: Padding(
                    padding: EdgeInsets.all(8),
                    child: Text('L’assistant écrit...', style: TextStyle(color: AppColors.muted)),
                  ),
                ),
            ],
          ),
        ),
        SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textInputAction: TextInputAction.send,
                    onSubmitted: (_) => _send(),
                    decoration: const InputDecoration(hintText: 'Pose ta question...'),
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _send,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppColors.blue,
                    padding: const EdgeInsets.all(14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                  child: const Icon(Icons.send),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _bubble(_ChatMessage m) {
    final align = m.fromUser ? Alignment.centerRight : Alignment.centerLeft;
    final bg = m.fromUser ? AppColors.blue : Colors.white;
    final fg = m.fromUser ? Colors.white : AppColors.black;
    return Align(
      alignment: align,
      child: Container(
        constraints: const BoxConstraints(maxWidth: 320),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(16),
          border: m.fromUser ? null : Border.all(color: const Color(0xFFE5E5E5)),
        ),
        child: Text(m.text, style: TextStyle(color: fg, height: 1.35)),
      ),
    );
  }
}
