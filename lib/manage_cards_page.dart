import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';

import 'card_editor_sheet.dart';
import 'flashcard.dart';
import 'page_theme.dart';

/// Lists every card so the user can add, edit and delete them.
///
/// Changes are made directly to [cards], the list owned by the home page;
/// [onChanged] is called after each change so the home page can refresh;
/// [onCardAdded] additionally when a new card is created.
class ManageCardsPage extends StatefulWidget {
  final List<Flashcard> cards;
  final bool isDarkMode;
  final VoidCallback onChanged;
  final VoidCallback? onCardAdded;

  const ManageCardsPage({
    super.key,
    required this.cards,
    required this.isDarkMode,
    required this.onChanged,
    this.onCardAdded,
  });

  @override
  State<ManageCardsPage> createState() => _ManageCardsPageState();
}

class _ManageCardsPageState extends State<ManageCardsPage> {
  List<String> get _categories => widget.cards.map((c) => c.category).toList();

  Future<void> _addCard() async {
    final card = await showCardEditorSheet(
      context,
      existingCategories: _categories,
      isDarkMode: widget.isDarkMode,
    );
    if (card == null) return;
    setState(() => widget.cards.add(card));
    widget.onCardAdded?.call();
    widget.onChanged();
  }

  Future<void> _editCard(Flashcard card) async {
    final edited = await showCardEditorSheet(
      context,
      card: card,
      existingCategories: _categories,
      isDarkMode: widget.isDarkMode,
    );
    if (edited == null) return;
    setState(() {});
    widget.onChanged();
  }

  void _deleteCard(Flashcard card) {
    final index = widget.cards.indexOf(card);
    if (index < 0) return;
    setState(() => widget.cards.removeAt(index));
    widget.onChanged();

    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: const Text('Card deleted'),
        action: SnackBarAction(
          label: 'Undo',
          onPressed: () {
            if (!mounted) return;
            setState(
              () => widget.cards.insert(
                index.clamp(0, widget.cards.length),
                card,
              ),
            );
            widget.onChanged();
          },
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final dark = widget.isDarkMode;
    return PageShell(
      dark: dark,
      seed: Colors.indigo,
      child: Builder(
        builder: (context) {
          final scheme = Theme.of(context).colorScheme;
          return Scaffold(
            appBar: AppBar(
              title: Text('Manage cards (${widget.cards.length})'),
            ),
            floatingActionButton: FloatingActionButton.extended(
              onPressed: _addCard,
              icon: const Icon(Icons.add),
              label: const Text('Add card'),
            ),
            body: widget.cards.isEmpty
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(32),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.style_outlined,
                            size: 64,
                            color: scheme.outline,
                          ),
                          const SizedBox(height: 12),
                          Text(
                            'No cards yet',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Tap "Add card" to create your first one.',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: scheme.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  )
                : ListView.separated(
                    padding: const EdgeInsets.fromLTRB(12, 12, 12, 96),
                    itemCount: widget.cards.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, i) {
                      final card = widget.cards[i];
                      return Dismissible(
                            key: ObjectKey(card),
                            direction: DismissDirection.endToStart,
                            onDismissed: (_) => _deleteCard(card),
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Colors.red.shade400,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.delete,
                                color: Colors.white,
                              ),
                            ),
                            child: Card(
                              margin: EdgeInsets.zero,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                                side: BorderSide(
                                  color: card.accentColor.withValues(
                                    alpha: 0.4,
                                  ),
                                ),
                              ),
                              child: ListTile(
                                onTap: () => _editCard(card),
                                leading: CircleAvatar(
                                  backgroundColor: card.accentColor.withValues(
                                    alpha: 0.18,
                                  ),
                                  child: Text(
                                    card.category.isEmpty
                                        ? '?'
                                        : card.category[0].toUpperCase(),
                                    style: TextStyle(
                                      color: card.accentColor,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                                title: Text(
                                  card.question,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                subtitle: Text(
                                  '${card.answer}\n${card.category}',
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                isThreeLine: true,
                                trailing: IconButton(
                                  tooltip: 'Edit',
                                  icon: const Icon(Icons.edit_outlined),
                                  onPressed: () => _editCard(card),
                                ),
                              ),
                            ),
                          )
                          .animate()
                          .fadeIn(delay: (min(i, 10) * 50).ms, duration: 300.ms)
                          .slideX(begin: 0.15, curve: Curves.easeOutCubic);
                    },
                  ),
          );
        },
      ),
    );
  }
}
