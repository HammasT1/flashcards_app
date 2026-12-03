import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'flashcard.dart';

/// Colours offered when creating or editing a card.
const List<Color> kCardColors = [
  Colors.indigo,
  Colors.deepOrange,
  Colors.teal,
  Colors.purple,
  Colors.pink,
  Colors.blue,
  Colors.green,
  Colors.amber,
];

/// Opens the add/edit form as a bottom sheet.
///
/// Pass [card] to edit it in place; leave it null to create a new card.
/// Returns the created or edited card, or null if the user cancelled.
Future<Flashcard?> showCardEditorSheet(
  BuildContext context, {
  Flashcard? card,
  required List<String> existingCategories,
  required bool isDarkMode,
}) {
  return showModalBottomSheet<Flashcard>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: isDarkMode ? Colors.grey[900] : Colors.white,
    builder: (context) => Theme(
      data: ThemeData(
        colorSchemeSeed: Colors.indigo,
        useMaterial3: true,
        brightness: isDarkMode ? Brightness.dark : Brightness.light,
        textTheme: GoogleFonts.outfitTextTheme(
          isDarkMode ? ThemeData.dark().textTheme : null,
        ),
      ),
      child: _CardEditorForm(
        card: card,
        existingCategories: existingCategories,
      ),
    ),
  );
}

class _CardEditorForm extends StatefulWidget {
  final Flashcard? card;
  final List<String> existingCategories;

  const _CardEditorForm({this.card, required this.existingCategories});

  @override
  State<_CardEditorForm> createState() => _CardEditorFormState();
}

class _CardEditorFormState extends State<_CardEditorForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _questionController;
  late final TextEditingController _answerController;
  late final TextEditingController _categoryController;
  late Color _color;
  late String _difficulty;

  bool get _isEditing => widget.card != null;

  @override
  void initState() {
    super.initState();
    final card = widget.card;
    _questionController = TextEditingController(text: card?.question ?? '');
    _answerController = TextEditingController(text: card?.answer ?? '');
    _categoryController = TextEditingController(
      text: card?.category ?? 'General',
    );
    _color = card?.accentColor ?? kCardColors.first;
    _difficulty = card?.difficulty ?? 'medium';
  }

  @override
  void dispose() {
    _questionController.dispose();
    _answerController.dispose();
    _categoryController.dispose();
    super.dispose();
  }

  String? _required(String? value, String field) {
    if (value == null || value.trim().isEmpty) return '$field is required';
    return null;
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;

    final question = _questionController.text.trim();
    final answer = _answerController.text.trim();
    final category = _categoryController.text.trim();

    final existing = widget.card;
    if (existing != null) {
      // Edit in place so review stats, rating and favourite are kept.
      existing
        ..question = question
        ..answer = answer
        ..category = category
        ..accentColor = _color
        ..difficulty = _difficulty;
      Navigator.pop(context, existing);
    } else {
      Navigator.pop(
        context,
        Flashcard(
          question: question,
          answer: answer,
          category: category,
          accentColor: _color,
          difficulty: _difficulty,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final categories = widget.existingCategories.toSet().toList()..sort();

    return Padding(
      // Lift the form above the keyboard.
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _isEditing ? 'Edit card' : 'New card',
                style: GoogleFonts.outfit(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 16),
              TextFormField(
                controller: _questionController,
                autofocus: !_isEditing,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Question',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => _required(v, 'Question'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _answerController,
                minLines: 1,
                maxLines: 6,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  labelText: 'Answer',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => _required(v, 'Answer'),
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: _categoryController,
                textCapitalization: TextCapitalization.words,
                decoration: const InputDecoration(
                  labelText: 'Category',
                  border: OutlineInputBorder(),
                ),
                validator: (v) => _required(v, 'Category'),
              ),
              if (categories.isNotEmpty) ...[
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    for (final c in categories)
                      ActionChip(
                        label: Text(c),
                        onPressed: () =>
                            setState(() => _categoryController.text = c),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 16),
              Text('Colour', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  for (final color in kCardColors)
                    GestureDetector(
                      onTap: () => setState(() => _color = color),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 150),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: color,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: _color.toARGB32() == color.toARGB32()
                                ? theme.colorScheme.onSurface
                                : Colors.transparent,
                            width: 3,
                          ),
                        ),
                        child: _color.toARGB32() == color.toARGB32()
                            ? const Icon(
                                Icons.check,
                                size: 18,
                                color: Colors.white,
                              )
                            : null,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Difficulty', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              SegmentedButton<String>(
                segments: const [
                  ButtonSegment(value: 'easy', label: Text('🟢 Easy')),
                  ButtonSegment(value: 'medium', label: Text('🟡 Medium')),
                  ButtonSegment(value: 'hard', label: Text('🔴 Hard')),
                ],
                selected: {_difficulty},
                onSelectionChanged: (s) =>
                    setState(() => _difficulty = s.first),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.pop(context),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: _save,
                      icon: Icon(_isEditing ? Icons.save : Icons.add),
                      label: Text(_isEditing ? 'Save' : 'Add card'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
