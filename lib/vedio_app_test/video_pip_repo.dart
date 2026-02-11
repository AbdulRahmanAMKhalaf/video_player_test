import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player_pip/video_player_pip.dart';

class VideoScreen extends StatefulWidget {
  const VideoScreen({super.key});

  @override
  State<VideoScreen> createState() => _VideoScreenState();
}

// Added WidgetsBindingObserver to detect when user returns to app
class _VideoScreenState extends State<VideoScreen> with WidgetsBindingObserver {
  late VideoPlayerController _controller;
  final String videoId = "bee_video_001"; // Unique ID for caching

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeVideo();
  }

  Future<void> _initializeVideo() async {
    _controller = VideoPlayerController.networkUrl(
      Uri.parse('https://flutter.github.io/assets-for-api-docs/assets/videos/bee.mp4'),
    );

    await _controller.initialize();
    
    // RETRIEVE PROGRESS: Load saved timestamp from cache
    final prefs = await SharedPreferences.getInstance();
    final savedMs = prefs.getInt('progress_$videoId') ?? 0;
    
    if (savedMs > 0) {
      await _controller.seekTo(Duration(milliseconds: savedMs));
    }

    // SAVE PROGRESS: Listen to video position changes
    _controller.addListener(() {
      if (_controller.value.isPlaying) {
        prefs.setInt('progress_$videoId', _controller.value.position.inMilliseconds);
      }
    });

    setState(() {});
    _controller.play();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // REFRESH ON RETURN: When user comes back from PiP or external background
    if (state == AppLifecycleState.resumed) {
      setState(() {
        // Force UI refresh to sync with current controller state
      });
    }
  }

  void _togglePip() async {
    final isSupported = await VideoPlayerPip.isPipSupported();
    if (isSupported && _controller.value.isInitialized) {
      final aspectRatio = _controller.value.aspectRatio;
      const width = 300;
      final height = (width / aspectRatio).round();

      // Trigger your local package PiP logic
      await _controller.enterPipMode(
        width: width,
        height: height,
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("PiP & Progress Cache"),
        actions: [
          IconButton(
            icon: const Icon(Icons.picture_in_picture),
            onPressed: _togglePip,
          ),
        ],
      ),
      body: Center(
        child: _controller.value.isInitialized
            ? AspectRatio(
                aspectRatio: _controller.value.aspectRatio,
                child: VideoPlayer(_controller),
              )
            : const CircularProgressIndicator(),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          setState(() {
            _controller.value.isPlaying ? _controller.pause() : _controller.play();
          });
        },
        child: Icon(
          _controller.value.isPlaying ? Icons.pause : Icons.play_arrow,
        ),
      ),
    );
  }
}