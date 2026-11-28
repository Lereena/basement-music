import 'dart:convert';

import 'package:basement_music/bloc/auth_cubit/auth_cubit.dart';
import 'package:basement_music/bloc/track_editor_cubit/track_editor_cubit.dart';
import 'package:basement_music/models/track.dart';
import 'package:basement_music/repositories/artists_repository.dart';
import 'package:basement_music/repositories/lyrics_repository.dart';
import 'package:basement_music/repositories/playlists_repository.dart';
import 'package:basement_music/repositories/tracks_repository.dart';
import 'package:basement_music/widgets/dialogs/base_dialog.dart';
import 'package:basement_music/widgets/dialogs/confirm_action_dialog.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class EditTrack extends StatefulWidget {
  final Track track;

  const EditTrack._({required this.track});

  static Future<void> show({required BuildContext context, required Track track}) => showDialog(
    context: context,
    builder: (_) => BlocProvider(
      create: (_) => TrackEditorCubit(
        context.read<TracksRepository>(),
        context.read<LyricsRepository>(),
        context.read<PlaylistsRepository>(),
        context.read<ArtistsRepository>(),
      ),
      child: BaseDialog(child: EditTrack._(track: track)),
    ),
  );

  @override
  State<EditTrack> createState() => _EditTrackState();
}

class _EditTrackState extends State<EditTrack> {
  final _formKey = GlobalKey<FormState>();

  late final _titleController = TextEditingController(text: widget.track.title);
  late final _artistController = TextEditingController(text: widget.track.artist);

  final _titleFocusNode = FocusNode();

  @override
  Widget build(BuildContext context) {
    final isAdmin = context.select<AuthCubit, bool>((cubit) => cubit.isAdmin);

    return BlocBuilder<TrackEditorCubit, TrackEditorState>(
      builder: (context, state) => state.when(
        loadInProgress: () => const CircularProgressIndicator(),
        success: (message) => Padding(padding: const EdgeInsets.all(8.0), child: Text(message)),
        deleted: () => const Padding(padding: EdgeInsets.all(8.0), child: Text('Track was deleted')),
        error: (message) => Padding(padding: const EdgeInsets.all(8.0), child: Text(message)),
        initial: () => Form(
          key: _formKey,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('Edit track info', style: TextStyle(fontSize: 24)),
              const SizedBox(height: 16),
              TextFormField(
                decoration: const InputDecoration(label: Text('Artist')),
                controller: _artistController,
                autofocus: true,
                onEditingComplete: () => _titleFocusNode.requestFocus(),
                validator: (value) => value?.isNotEmpty != true ? 'Field is required' : null,
              ),
              const SizedBox(height: 8),
              TextFormField(
                decoration: const InputDecoration(label: Text('Title')),
                focusNode: _titleFocusNode,
                controller: _titleController,
                validator: (value) => value?.isNotEmpty != true ? 'Field is required' : null,
                onEditingComplete: _onSave,
              ),
              const SizedBox(height: 16),
              FilledButton(onPressed: _onSave, child: const Text('Submit')),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                icon: const Icon(Icons.lyrics_outlined),
                label: const Text('Upload lyrics file'),
                onPressed: _onUploadLyrics,
              ),
              if (isAdmin) ...[
                const SizedBox(height: 8),
                OutlinedButton.icon(
                  style: OutlinedButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                    side: BorderSide(color: Theme.of(context).colorScheme.error),
                  ),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: const Text('Delete track'),
                  onPressed: _onDelete,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onUploadLyrics() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['lrc', 'txt'],
      withData: true,
    );

    final bytes = result?.files.single.bytes;
    if (bytes == null || !mounted) return;

    context.read<TrackEditorCubit>().uploadLyrics(
      track: widget.track,
      lyricsText: utf8.decode(bytes, allowMalformed: true),
    );
  }

  Future<void> _onDelete() async {
    final confirmed = await ConfirmActionDialog.show(
      context: context,
      title:
          'Delete "${widget.track.title}" for everyone? '
          'It will be removed from all playlists, favourites and listening history. This cannot be undone.',
    );
    if (!confirmed || !mounted) return;

    context.read<TrackEditorCubit>().deleteTrack(widget.track.id);
  }

  void _onSave() {
    final isValid = _formKey.currentState?.validate();

    if (isValid == true) {
      context.read<TrackEditorCubit>().editTrack(
        trackId: widget.track.id,
        title: _titleController.text,
        artist: _artistController.text,
        cover: widget.track.cover,
      );
    }
  }
}
