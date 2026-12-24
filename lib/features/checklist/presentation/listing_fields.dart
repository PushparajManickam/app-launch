import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/store_limits.dart';
import '../../../core/widgets/labelled_field.dart';
import '../../project/domain/project.dart';
import '../../project/presentation/project_cubit.dart';
import '../../project/presentation/save_project.dart';
import '../domain/listing_items.dart';

/// The listing text for one store, counted and saved while you type.
class ListingFields extends StatefulWidget {
  const ListingFields({super.key, required this.store});

  final Store store;

  @override
  State<ListingFields> createState() => _ListingFieldsState();
}

class _ListingFieldsState extends State<ListingFields> {
  late final Project _initial = context.read<ProjectCubit>().state!;
  late final _name = TextEditingController(text: _initial.name);
  late final _shortDescription = TextEditingController(
    text: _initial.shortDescription,
  );
  late final _subtitle = TextEditingController(text: _initial.subtitle);
  late final _keywords = TextEditingController(text: _initial.keywords);

  @override
  void dispose() {
    _name.dispose();
    _shortDescription.dispose();
    _subtitle.dispose();
    _keywords.dispose();
    super.dispose();
  }

  void _save(Project Function(Project project) change) {
    setState(() {});
    unawaited(context.saveProject(change(context.read<ProjectCubit>().state!)));
  }

  @override
  Widget build(BuildContext context) {
    final play = widget.store == Store.googlePlay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 20,
      children: [
        _field(
          label: 'App name',
          controller: _name,
          limit: PlayLimits.appName.value,
          // Same rule as setup: a project always has a name.
          error: _name.text.trim().isEmpty ? 'Enter a name.' : null,
          formatters: [
            LengthLimitingTextInputFormatter(PlayLimits.appName.value),
          ],
          onChanged: (text) {
            final name = text.trim();
            _save((p) => name.isEmpty ? p : p.copyWith(name: name));
          },
        ),
        if (play)
          _field(
            label: 'Short description',
            controller: _shortDescription,
            limit: PlayLimits.shortDescription.value,
            onChanged: (text) =>
                _save((p) => p.copyWith(shortDescription: text)),
          )
        else ...[
          _field(
            label: 'Subtitle',
            controller: _subtitle,
            limit: AppStoreLimits.subtitle.value,
            onChanged: (text) => _save((p) => p.copyWith(subtitle: text)),
          ),
          _field(
            label: 'Keywords',
            controller: _keywords,
            limit: AppStoreLimits.keywordBytes.value,
            bytes: true,
            onChanged: (text) => _save((p) => p.copyWith(keywords: text)),
          ),
        ],
      ],
    );
  }

  Widget _field({
    required String label,
    required TextEditingController controller,
    required int limit,
    required ValueChanged<String> onChanged,
    String? error,
    List<TextInputFormatter>? formatters,
    bool bytes = false,
  }) {
    final count = bytes
        ? byteCount(controller.text)
        : characterCount(controller.text);
    final over = tooLong(count, limit, bytes ? 'byte' : 'character');
    return LabelledField(
      label: label,
      controller: controller,
      onChanged: onChanged,
      formatters: formatters,
      wraps: true,
      help: bytes
          ? '$count of $limit bytes. Put commas between keywords. Accented '
                'letters and emoji use more than one byte.'
          : '$count of $limit characters',
      error: error ?? over,
    );
  }
}
