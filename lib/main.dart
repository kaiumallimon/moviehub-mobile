import 'package:flutter/material.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';

/// Phase 0 player spike: prove media_kit (libmpv) can stream a Circle FTP
/// file and switch embedded audio/subtitle tracks before building UI.
void main() {
  WidgetsFlutterBinding.ensureInitialized();
  MediaKit.ensureInitialized();
  runApp(const SpikeApp());
}

class SpikeApp extends StatelessWidget {
  const SpikeApp({super.key});
  @override
  Widget build(BuildContext context) => MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: ThemeData.dark().copyWith(
          scaffoldBackgroundColor: const Color(0xFF0A0B10),
        ),
        home: const SpikePage(),
      );
}

class SpikePage extends StatefulWidget {
  const SpikePage({super.key});
  @override
  State<SpikePage> createState() => _SpikePageState();
}

class _SpikePageState extends State<SpikePage> {
  late final player = Player();
  late final controller = VideoController(player);
  final urlController = TextEditingController();

  @override
  void dispose() {
    player.dispose();
    urlController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('MovieHub — Phase 0 spike')),
      body: Column(
        children: [
          AspectRatio(
            aspectRatio: 16 / 9,
            child: Video(controller: controller),
          ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: urlController,
                    decoration: const InputDecoration(
                      hintText: 'Paste a Circle FTP video URL (.mkv/.mp4)',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                FilledButton(
                  onPressed: () =>
                      player.open(Media(urlController.text.trim())),
                  child: const Text('Play'),
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<Tracks>(
              stream: player.stream.tracks,
              builder: (context, snapshot) {
                final tracks = snapshot.data;
                if (tracks == null) {
                  return const Center(child: Text('No tracks yet'));
                }
                return ListView(
                  children: [
                    const ListTile(title: Text('Audio tracks')),
                    for (final t in tracks.audio)
                      ListTile(
                        leading: const Icon(Icons.audiotrack),
                        title: Text(t.title ?? t.language ?? t.id),
                        subtitle: Text('${t.codec ?? ''} ${t.language ?? ''}'),
                        onTap: () => player.setAudioTrack(t),
                      ),
                    const ListTile(title: Text('Subtitle tracks')),
                    for (final t in tracks.subtitle)
                      ListTile(
                        leading: const Icon(Icons.subtitles),
                        title: Text(t.title ?? t.language ?? t.id),
                        subtitle: Text('${t.codec ?? ''} ${t.language ?? ''}'),
                        onTap: () => player.setSubtitleTrack(t),
                      ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
