import 'package:commandvibe/core/forms/field_rules.dart';
import 'package:commandvibe/core/ui/glass_page.dart';
import 'package:commandvibe/features/calendar/data/calendar_models.dart';
import 'package:commandvibe/l10n/generated/app_localizations.dart';
import 'package:flutter/material.dart';

/// Lets the organizer write their own task; returns it once it passes the server's limits.
Future<CustomTask?> showCustomTaskSheet(BuildContext context) =>
    showModalBottomSheet<CustomTask>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => const CustomTaskSheet(),
    );

class CustomTaskSheet extends StatefulWidget {
  const CustomTaskSheet({super.key});

  @override
  State<CustomTaskSheet> createState() => _CustomTaskSheetState();
}

class _CustomTaskSheetState extends State<CustomTaskSheet> {
  final _title = TextEditingController();
  final _description = TextEditingController();
  final _titleEn = TextEditingController();
  final _descriptionEn = TextEditingController();
  FieldProblem? _titleProblem;
  FieldProblem? _descriptionProblem;

  void _save() {
    setState(() {
      _titleProblem = checkText(_title.text, max: CustomTask.maxTitle);
      _descriptionProblem = checkText(
        _description.text,
        max: CustomTask.maxDescription,
      );
    });
    if (_titleProblem != null || _descriptionProblem != null) {
      return;
    }
    final (task, _) = CustomTask.tryCreate(
      title: _title.text,
      description: _description.text,
      titleEn: _titleEn.text,
      descriptionEn: _descriptionEn.text,
    );
    if (task != null) {
      Navigator.of(context).pop(task);
    }
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    _titleEn.dispose();
    _descriptionEn.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    String? problem(FieldProblem? problem, int max) =>
        problem == null ? null : fieldProblemText(l10n, problem, max: max);
    return SafeArea(
      child: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(
          16,
          0,
          16,
          16 + MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 12,
          children: [
            Text(
              l10n.ownTaskTitle,
              style: Theme.of(context).textTheme.titleLarge,
            ),
            TextField(
              key: const Key('own-title'),
              controller: _title,
              maxLength: CustomTask.maxTitle,
              decoration: InputDecoration(
                labelText: l10n.ownTaskNameLabel,
                errorText: problem(_titleProblem, CustomTask.maxTitle),
              ),
            ),
            TextField(
              key: const Key('own-description'),
              controller: _description,
              maxLength: CustomTask.maxDescription,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.ownTaskDescriptionLabel,
                errorText: problem(
                  _descriptionProblem,
                  CustomTask.maxDescription,
                ),
              ),
            ),
            TextField(
              controller: _titleEn,
              maxLength: CustomTask.maxTitle,
              decoration: InputDecoration(labelText: l10n.ownTaskNameEnLabel),
            ),
            TextField(
              controller: _descriptionEn,
              maxLength: CustomTask.maxDescription,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: l10n.ownTaskDescriptionEnLabel,
              ),
            ),
            FilledButton(
              key: const Key('own-save'),
              onPressed: _save,
              child: Text(l10n.saveTask),
            ),
          ],
        ),
      ),
    );
  }
}
