import 'package:flutter/material.dart';

import '../core/media_picker.dart';

class MediaPickerField extends FormField<PickedMedia> {
  MediaPickerField({
    super.key,
    required String label,
    required String helperText,
    required ValueChanged<PickedMedia?> onChanged,
    PickedMedia? initialValue,
    bool required = false,
    bool enabled = true,
  }) : super(
          initialValue: initialValue,
          validator: required
              ? (value) => value == null ? '$label প্রয়োজন' : null
              : null,
          builder: (state) {
            final value = state.value;
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Material(
                  color: Theme.of(state.context)
                      .colorScheme
                      .primaryContainer
                      .withValues(alpha: .32),
                  borderRadius: BorderRadius.circular(18),
                  child: InkWell(
                    onTap: !enabled
                        ? null
                        : () async {
                            final picked = await MediaPicker.pickImage(
                              state.context,
                              title: label,
                            );
                            if (picked == null) return;
                            state.didChange(picked);
                            onChanged(picked);
                          },
                    borderRadius: BorderRadius.circular(18),
                    child: Padding(
                      padding: const EdgeInsets.all(14),
                      child: Row(
                        children: [
                          CircleAvatar(
                            backgroundColor:
                                Theme.of(state.context).colorScheme.primary,
                            foregroundColor:
                                Theme.of(state.context).colorScheme.onPrimary,
                            child: Icon(
                              value == null
                                  ? Icons.add_a_photo_rounded
                                  : Icons.check_rounded,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  label,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  value?.name ?? helperText,
                                  maxLines: 2,
                                  overflow: TextOverflow.ellipsis,
                                  style: Theme.of(state.context)
                                      .textTheme
                                      .bodySmall,
                                ),
                              ],
                            ),
                          ),
                          if (value != null)
                            IconButton(
                              tooltip: 'সরান',
                              onPressed: !enabled
                                  ? null
                                  : () {
                                      state.didChange(null);
                                      onChanged(null);
                                    },
                              icon: const Icon(Icons.close_rounded),
                            )
                          else
                            const Icon(Icons.chevron_right_rounded),
                        ],
                      ),
                    ),
                  ),
                ),
                if (state.hasError)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(12, 7, 12, 0),
                    child: Text(
                      state.errorText!,
                      style: TextStyle(
                        color: Theme.of(state.context).colorScheme.error,
                        fontSize: 12,
                      ),
                    ),
                  ),
              ],
            );
          },
        );
}

