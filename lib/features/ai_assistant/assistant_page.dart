import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../shared/models/app_project.dart';
import '../../shared/widgets/common.dart';
import 'assistant_engine.dart';

typedef Exchange = ({String question, String answer});

final assistantProvider =
    NotifierProvider.family<AssistantNotifier, List<Exchange>, String>(
      (projectId) => AssistantNotifier(),
    );

class AssistantNotifier extends Notifier<List<Exchange>> {
  @override
  List<Exchange> build() => const [];

  void ask(String question, AppProject project) => state = [
    (question: question, answer: answerQuestion(question, project)),
    ...state,
  ];
}

class AssistantPage extends ConsumerStatefulWidget {
  const AssistantPage({super.key, required this.project});
  final AppProject project;

  @override
  ConsumerState<AssistantPage> createState() => _AssistantPageState();
}

class _AssistantPageState extends ConsumerState<AssistantPage> {
  final _input = TextEditingController();

  @override
  void dispose() {
    _input.dispose();
    super.dispose();
  }

  void _ask(String question) {
    if (question.trim().isEmpty) return;
    ref
        .read(assistantProvider(widget.project.id).notifier)
        .ask(question.trim(), widget.project);
    _input.clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final exchanges = ref.watch(assistantProvider(widget.project.id));
    return PageBody(
      title: 'Assistant',
      intro: 'Ask about signing, testing, store rules or what to do next.',
      children: [
        Panel(
          color: theme.colorScheme.secondaryContainer,
          padding: const EdgeInsets.all(16),
          child: Text(
            'Demo: this assistant is not connected to an AI model. It matches '
            'your question to built-in answers and your project’s checklist.',
            style: TextStyle(color: theme.colorScheme.onSecondaryContainer),
          ),
        ),
        const SizedBox(height: 24),
        TextField(
          controller: _input,
          onSubmitted: _ask,
          textInputAction: TextInputAction.send,
          decoration: InputDecoration(
            labelText: 'Your question',
            suffixIcon: IconButton(
              tooltip: 'Ask',
              icon: const Icon(Icons.send),
              onPressed: () => _ask(_input.text),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final q in suggestedQuestions)
              ActionChip(label: Text(q), onPressed: () => _ask(q)),
          ],
        ),
        const SizedBox(height: 28),
        for (final e in exchanges)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Panel(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(e.question, style: theme.textTheme.titleMedium),
                  const SizedBox(height: 8),
                  SelectableText(e.answer),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
