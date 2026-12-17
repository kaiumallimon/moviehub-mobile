import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:media_kit/media_kit.dart';
import 'package:media_kit_video/media_kit_video.dart';
import 'package:screen_brightness/screen_brightness.dart';
import 'package:volume_controller/volume_controller.dart';

import '../../../core/di/injection.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/widgets/app_loader.dart';
import '../../details/data/post_details.dart';
import '../../my_list/data/my_list_store.dart';
import '../../../core/widgets/app_haptics.dart';

class PlayerArgs {
  const PlayerArgs({
    required this.title,
    required this.url,
    required this.postId,
    this.episodes = const [],
    this.episodeIndex = 0,
  });

  final String title;
  final String url;
  final int postId;
  final List<EpisodeItem> episodes;
  final int episodeIndex;
}

/// Netflix-style player, always landscape fullscreen.
class PlayerPage extends StatefulWidget {
  const PlayerPage({super.key, required this.args});

  final PlayerArgs args;

  @override
  State<PlayerPage> createState() => _PlayerPageState();
}

class _PlayerPageState extends State<PlayerPage> {
  late Player _player;
  late VideoController _controller;
  late int _index;
  bool _controls = true;
  bool _playing = false;
  bool _buffering = true;
  Duration _position = Duration.zero;
  Duration _duration = Duration.zero;
  Duration _buffered = Duration.zero;
  Tracks _tracks = const Tracks();
  Track _track = const Track();
  Timer? _hideTimer;
  Timer? _saveTimer;
  bool _softwareFallback = false;
  double _rate = 1.0;
  double _subDelay = 0;
  double _brightness = .5;
  double _volume = .5;
  Timer? _gestureTimer;
  bool _zoomFill = false;
  String? _zoomLabel;
  Timer? _zoomTimer;
  int _seekSplash = 0;
  int _seekDir = 1;
  bool _seeking = false;
  Timer? _seekTimer;
  final List<StreamSubscription<dynamic>> _subs = [];
  bool _disposed = false;
  bool _loadFailed = false;
  Timer? _loadTimer;

  String get _url => widget.args.episodes.isNotEmpty
      ? widget.args.episodes[_index].link
      : widget.args.url;

  String get _title => widget.args.episodes.length > 1
      ? '${widget.args.title}  ·  E${_index + 1}'
      : widget.args.title;

  @override
  void initState() {
    super.initState();
    _index = widget.args.episodeIndex;
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
    _createPlayer(software: false);
    _open(resume: true);
    _saveTimer = Timer.periodic(const Duration(seconds: 5), (_) => _save());
    ScreenBrightness.instance.application
        .then((v) {
          if (mounted) setState(() => _brightness = v);
        })
        .catchError((_) {});
    VolumeController.instance.showSystemUI = false;
    VolumeController.instance
        .getVolume()
        .then((v) {
          if (mounted) setState(() => _volume = v);
        })
        .catchError((_) {});
    _scheduleHide();
  }

  void _createPlayer({required bool software}) {
    _player = Player();
    // Preload ahead: keep ~3 minutes buffered so playback rides out
    // network dips and short seeks land instantly.
    final native = _player.platform;
    if (native is NativePlayer) {
      native.setProperty('cache', 'yes');
      native.setProperty('cache-secs', '300');
      native.setProperty('demuxer-max-bytes', '536870912');
      native.setProperty('demuxer-max-back-bytes', '134217728');
      native.setProperty('cache-pause-initial', 'no');
    }
    _controller = VideoController(
      _player,
      configuration: VideoControllerConfiguration(
        hwdec: software ? 'no' : 'auto',
      ),
    );
    _subs.addAll([
      _player.stream.playing.listen((v) {
        if (mounted) setState(() => _playing = v);
      }),
      _player.stream.buffering.listen((v) {
        if (mounted) setState(() => _buffering = v);
      }),
      _player.stream.position.listen((v) {
        if (mounted) setState(() => _position = v);
      }),
      _player.stream.duration.listen((v) {
        if (mounted) setState(() => _duration = v);
      }),
      _player.stream.buffer.listen((v) {
        if (mounted) setState(() => _buffered = v);
      }),
      _player.stream.tracks.listen((v) {
        if (mounted) setState(() => _tracks = v);
      }),
      _player.stream.track.listen((v) {
        if (mounted) setState(() => _track = v);
      }),
      _player.stream.error.listen((e) {
        if (_disposed || !mounted) return;
        if (!_softwareFallback) {
          _softwareFallback = true;
          final pos = _position;
          _player.dispose();
          _createPlayer(software: true);
          _open(resume: false, startAt: pos);
        }
      }),
    ]);
  }

  Future<void> _open({required bool resume, Duration? startAt}) async {
    if (_disposed) return;
    if (mounted) setState(() => _loadFailed = false);
    final saved = resume
        ? sl<MyListStore>().progress(widget.args.postId, episodeKey: _url)
        : null;
    var target =
        startAt ??
        (saved != null ? Duration(seconds: saved.seconds) : Duration.zero);
    if (saved != null && saved.total > 0 && saved.seconds >= saved.total - 10) {
      target = Duration.zero;
    }
    if (target <= const Duration(seconds: 5)) target = Duration.zero;
    _loadTimer?.cancel();
    _seekTimer?.cancel();
    _loadTimer = Timer(const Duration(seconds: 25), () {
      if (!_disposed && mounted && _duration == Duration.zero) {
        setState(() => _loadFailed = true);
      }
    });
    try {
      await _player.open(Media(_url, start: target));
    } catch (_) {
      if (!_disposed && mounted) setState(() => _loadFailed = true);
    }
  }

  void _save() {
    if (_duration.inSeconds <= 0) return;
    try {
      sl<MyListStore>().saveProgress(
        widget.args.postId,
        _position.inSeconds,
        _duration.inSeconds,
        episodeKey: _url,
      );
    } catch (_) {
      // Progress saving must never break playback or the UI.
    }
  }

  void _scheduleHide() {
    _hideTimer?.cancel();
    _hideTimer = Timer(const Duration(seconds: 3), () {
      if (mounted && _playing) setState(() => _controls = false);
    });
  }

  void _toggleControls() {
    setState(() => _controls = !_controls);
    if (_controls) _scheduleHide();
  }

  Future<void> _seekBy(int seconds) async {
    // Netflix-style splash: rapid same-direction seeks stack up.
    setState(() {
      _seekDir = seconds.sign;
      _seekSplash = (_seekSplash.sign == seconds.sign)
          ? _seekSplash + seconds
          : seconds;
    });
    _seekTimer?.cancel();
    _seekTimer = Timer(const Duration(milliseconds: 750), () {
      if (mounted) setState(() => _seekSplash = 0);
    });
    final target = _position + Duration(seconds: seconds);
    await _seekTo(target);
    _scheduleHide();
  }

  Future<void> _seekTo(Duration target) async {
    // Seeking before the stream is ready can crash the native player.
    if (_disposed || _duration == Duration.zero || _seeking) return;
    _seeking = true;
    try {
      final clamped = target < Duration.zero
          ? Duration.zero
          : (target > _duration - const Duration(seconds: 2)
                ? _duration - const Duration(seconds: 2)
                : target);
      await _player.seek(clamped);
    } catch (_) {
      // Ignore seek failures; playback continues.
    } finally {
      _seeking = false;
    }
  }

  Future<void> _playEpisode(int i) async {
    setState(() {
      _index = i;
      _position = Duration.zero;
      _controls = true;
    });
    await _open(resume: false);
    if (!_disposed) _scheduleHide();
  }

  String _fmt(Duration d) {
    final h = d.inHours;
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return h > 0 ? '$h:$m:$s' : '$m:$s';
  }

  void _onScaleUpdate(ScaleUpdateDetails d) {
    // Pinch only here. Brightness/volume live on the side bars, so a
    // two-finger gesture can never change them.
    if (d.pointerCount < 2) return;
    if (d.scale > 1.15 && !_zoomFill) {
      setState(() {
        _zoomFill = true;
        _zoomLabel = 'Zoomed to fill';
      });
    } else if (d.scale < .85 && _zoomFill) {
      setState(() {
        _zoomFill = false;
        _zoomLabel = 'Original';
      });
    } else {
      return;
    }
    _zoomTimer?.cancel();
    _zoomTimer = Timer(const Duration(milliseconds: 1200), () {
      if (mounted) setState(() => _zoomLabel = null);
    });
  }

  Widget _sideBar({
    required bool isBrightness,
    required double value,
    required ValueChanged<double> onChanged,
    required bool visible,
  }) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragUpdate: (d) {
        final h = MediaQuery.sizeOf(context).height;
        onChanged((value - d.delta.dy / (h * .8)).clamp(0.0, 1.0));
      },
      child: Container(
        width: double.infinity,
        height: double.infinity,
        alignment: isBrightness ? Alignment.centerLeft : Alignment.centerRight,
        padding: EdgeInsets.only(
          left: isBrightness ? 48 : 0,
          right: isBrightness ? 0 : 48,
        ),
        child: Opacity(
          opacity: visible ? 1 : 0,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                isBrightness
                    ? Icons.brightness_6_outlined
                    : (value == 0
                          ? Icons.volume_off_outlined
                          : Icons.volume_up_outlined),
                color: Colors.white,
                size: 20,
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 120,
                width: 6,
                child: Stack(
                  alignment: Alignment.bottomCenter,
                  children: [
                    Container(
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: .22),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween(end: value.clamp(0.0, 1.0)),
                      duration: const Duration(milliseconds: 120),
                      curve: Curves.easeOut,
                      builder: (_, v, child) =>
                          FractionallySizedBox(heightFactor: v, child: child),
                      child: Container(
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            begin: Alignment.bottomCenter,
                            end: Alignment.topCenter,
                            colors: [AppColors.brand, Color(0xFFFF6B5E)],
                          ),
                          borderRadius: BorderRadius.circular(999),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.brand.withValues(alpha: .55),
                              blurRadius: 10,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _disposed = true;
    _save();
    _hideTimer?.cancel();
    _gestureTimer?.cancel();
    _zoomTimer?.cancel();
    _loadTimer?.cancel();
    _saveTimer?.cancel();
    for (final s in _subs) {
      s.cancel();
    }
    ScreenBrightness.instance.resetApplicationScreenBrightness();
    _player.dispose();
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final remaining = _duration - _position;
    final size = MediaQuery.sizeOf(context);
    return Scaffold(
      backgroundColor: Colors.black,
      body: GestureDetector(
        onTap: _toggleControls,
        onDoubleTapDown: (d) {
          final w = MediaQuery.sizeOf(context).width;
          _seekBy(d.globalPosition.dx < w / 2 ? -10 : 10);
        },
        onScaleUpdate: _onScaleUpdate,
        child: Stack(
          fit: StackFit.expand,
          children: [
            Video(
              controller: _controller,
              controls: NoVideoControls,
              fit: _zoomFill ? BoxFit.cover : BoxFit.contain,
              subtitleViewConfiguration: const SubtitleViewConfiguration(
                visible: true,
              ),
            ),
            if (_loadFailed)
              Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.wifi_off, color: Colors.white, size: 44),
                    const SizedBox(height: 12),
                    const Text(
                      'Could not load this video',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    const Text(
                      'Check your connection and try again',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: () => _open(resume: true),
                      icon: const Icon(Icons.refresh),
                      label: const Text('Retry'),
                      style: FilledButton.styleFrom(
                        backgroundColor: AppColors.brand,
                      ),
                    ),
                  ],
                ),
              )
            else if (_buffering && (_playing || _duration == Duration.zero))
              const Center(child: AppLoader(radius: 20)),
            Positioned(
              left: _seekDir < 0 ? 0 : size.width / 2,
              width: size.width / 2,
              top: 0,
              bottom: 0,
              child: AnimatedOpacity(
                opacity: _seekSplash != 0 ? 1 : 0,
                duration: const Duration(milliseconds: 300),
                curve: Curves.easeOut,
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: .10),
                    borderRadius: BorderRadius.horizontal(
                      left: _seekDir > 0
                          ? const Radius.circular(999)
                          : Radius.zero,
                      right: _seekDir < 0
                          ? const Radius.circular(999)
                          : Radius.zero,
                    ),
                  ),
                  child: Center(
                    child: TweenAnimationBuilder<double>(
                      key: ValueKey(_seekSplash),
                      tween: Tween(begin: .75, end: 1),
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOutCubic,
                      builder: (_, scale, child) =>
                          Transform.scale(scale: scale, child: child),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            _seekDir > 0 ? Icons.forward_10 : Icons.replay_10,
                            color: Colors.white,
                            size: 54,
                          ),
                          const SizedBox(height: 8),
                          Text(
                            '${_seekDir > 0 ? '+' : ''}$_seekSplash seconds',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (_zoomLabel != null)
              Positioned(
                top: 64,
                left: 0,
                right: 0,
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: .65),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      _zoomLabel!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ),
              ),
            AnimatedOpacity(
              opacity: _controls ? 1 : 0,
              duration: const Duration(milliseconds: 250),
              child: IgnorePointer(
                ignoring: !_controls,
                child: Container(
                  color: Colors.black.withValues(alpha: .35),
                  child: SafeArea(
                    child: Column(
                      children: [
                        // Top bar: back, title
                        Padding(
                          padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                          child: Row(
                            children: [
                              IconButton(
                                onPressed: () => context.pop(),
                                icon: const Icon(
                                  Icons.arrow_back,
                                  color: Colors.white,
                                  size: 28,
                                ),
                              ),
                              Expanded(
                                child: Text(
                                  _title,
                                  textAlign: TextAlign.center,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 16,
                                    fontWeight: FontWeight.w600,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 48),
                            ],
                          ),
                        ),
                        const Spacer(),
                        // Center: -10, play/pause, +10
                        Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            _skipButton(-10),
                            const SizedBox(width: 56),
                            IconButton(
                              onPressed: () {
                                AppHaptics.medium();
                                _player.playOrPause();
                                _scheduleHide();
                              },
                              icon: Icon(
                                _playing ? Icons.pause : Icons.play_arrow,
                                color: Colors.white,
                                size: 72,
                              ),
                            ),
                            const SizedBox(width: 56),
                            _skipButton(10),
                          ],
                        ),
                        const Spacer(),
                        // Seek bar + remaining time
                        Padding(
                          padding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                          child: Row(
                            children: [
                              Expanded(
                                child: SliderTheme(
                                  data: SliderTheme.of(context).copyWith(
                                    trackHeight: 3,
                                    thumbShape: const RoundSliderThumbShape(
                                      enabledThumbRadius: 9,
                                    ),
                                    overlayShape: const RoundSliderOverlayShape(
                                      overlayRadius: 16,
                                    ),
                                    activeTrackColor: AppColors.brand,
                                    inactiveTrackColor: Colors.white.withValues(
                                      alpha: .25,
                                    ),
                                    secondaryActiveTrackColor: Colors.white
                                        .withValues(alpha: .55),
                                    thumbColor: AppColors.brand,
                                  ),
                                  child: Slider(
                                    secondaryTrackValue:
                                        _duration.inMilliseconds == 0
                                        ? 0
                                        : (_buffered.inMilliseconds /
                                                  _duration.inMilliseconds)
                                              .clamp(0.0, 1.0),
                                    value: _duration.inMilliseconds == 0
                                        ? 0
                                        : (_position.inMilliseconds /
                                                  _duration.inMilliseconds)
                                              .clamp(0.0, 1.0),
                                    onChanged: (v) {
                                      setState(
                                        () => _position = Duration(
                                          milliseconds:
                                              (v * _duration.inMilliseconds)
                                                  .round(),
                                        ),
                                      );
                                    },
                                    onChangeEnd: (v) {
                                      _seekTo(
                                        Duration(
                                          milliseconds:
                                              (v * _duration.inMilliseconds)
                                                  .round(),
                                        ),
                                      );
                                      _scheduleHide();
                                    },
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Text(
                                _fmt(
                                  remaining < Duration.zero
                                      ? Duration.zero
                                      : remaining,
                                ),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        // Bottom row: Episodes, Audio & Subtitles, Next episode
                        Padding(
                          padding: const EdgeInsets.fromLTRB(12, 4, 12, 16),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                              children: [
                                if (widget.args.episodes.length > 1)
                                  _bottomAction(
                                    Icons.layers_outlined,
                                    'Episodes',
                                    _showEpisodes,
                                  ),
                                _bottomAction(
                                  Icons.subtitles_outlined,
                                  'Audio & Subtitles',
                                  _showTracks,
                                ),
                                _bottomAction(
                                  Icons.speed,
                                  'Speed (${_rate == 1.0 ? '1x' : '${_rate}x'})',
                                  _showSpeed,
                                ),
                                if (_index + 1 < widget.args.episodes.length)
                                  _bottomAction(
                                    Icons.skip_next,
                                    'Next episode',
                                    () => _playEpisode(_index + 1),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            ...[
              Positioned(
                left: 0,
                top: size.height * .2,
                bottom: size.height * .2,
                width: size.width * .2,
                child: Center(
                  child: _sideBar(
                    isBrightness: true,
                    value: _brightness,
                    visible: _controls,
                    onChanged: (v) {
                      setState(() => _brightness = v);
                      ScreenBrightness.instance
                          .setApplicationScreenBrightness(v)
                          .catchError((_) {});
                      _scheduleHide();
                    },
                  ),
                ),
              ),
              Positioned(
                right: 0,
                top: size.height * .2,
                bottom: size.height * .2,
                width: size.width * .2,
                child: Center(
                  child: _sideBar(
                    isBrightness: false,
                    value: _volume,
                    visible: _controls,
                    onChanged: (v) {
                      setState(() => _volume = v);
                      VolumeController.instance.setVolume(v);
                      _scheduleHide();
                    },
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _skipButton(int seconds) {
    return IconButton(
      onPressed: () {
        AppHaptics.light();
        _seekBy(seconds);
      },
      iconSize: 52,
      icon: Icon(
        seconds < 0 ? Icons.replay_10 : Icons.forward_10,
        color: Colors.white,
      ),
    );
  }

  Widget _bottomAction(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(width: 8),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 14,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showEpisodes() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => ListView.builder(
        shrinkWrap: true,
        itemCount: widget.args.episodes.length,
        itemBuilder: (_, i) => ListTile(
          leading: Text(
            '${i + 1}',
            style: const TextStyle(color: AppColors.textSecondary),
          ),
          title: Text(
            widget.args.episodes[i].title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontWeight: i == _index ? FontWeight.w800 : FontWeight.w500,
              color: i == _index ? Colors.white : AppColors.textSecondary,
            ),
          ),
          trailing: i == _index
              ? const Icon(Icons.play_arrow, color: AppColors.brand)
              : null,
          onTap: () {
            Navigator.pop(context);
            _playEpisode(i);
          },
        ),
      ),
    );
  }

  void _showSpeed() {
    const speeds = [0.5, 0.75, 1.0, 1.25, 1.5];
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (_, setSheet) => Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'Playback speed',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 8),
              Text(
                _rate == 1.0 ? 'Normal' : '${_rate}x',
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                  color: AppColors.brand,
                ),
              ),
              const SizedBox(height: 8),
              SliderTheme(
                data: SliderTheme.of(context).copyWith(
                  trackHeight: 4,
                  thumbShape: const RoundSliderThumbShape(
                    enabledThumbRadius: 11,
                  ),
                  overlayShape: const RoundSliderOverlayShape(
                    overlayRadius: 20,
                  ),
                  activeTrackColor: AppColors.brand,
                  inactiveTrackColor: Colors.white.withValues(alpha: .25),
                  thumbColor: AppColors.brand,
                  tickMarkShape: const RoundSliderTickMarkShape(
                    tickMarkRadius: 3,
                  ),
                  activeTickMarkColor: Colors.white,
                  inactiveTickMarkColor: Colors.white54,
                ),
                child: Slider(
                  value: _rate,
                  min: speeds.first,
                  max: speeds.last,
                  divisions: speeds.length - 1,
                  onChanged: (v) {
                    setSheet(() {});
                    setState(() => _rate = v);
                    _player.setRate(v);
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final s in speeds)
                    Text(
                      s == 1.0 ? '1x' : '${s}x',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: _rate == s
                            ? FontWeight.w800
                            : FontWeight.w500,
                        color: _rate == s
                            ? Colors.white
                            : AppColors.textSecondary,
                      ),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    ).whenComplete(_scheduleHide);
  }

  static const _languages = {
    'hin': 'Hindi',
    'hi': 'Hindi',
    'eng': 'English',
    'en': 'English',
    'ben': 'Bengali',
    'bn': 'Bengali',
    'tam': 'Tamil',
    'ta': 'Tamil',
    'tel': 'Telugu',
    'te': 'Telugu',
    'mal': 'Malayalam',
    'ml': 'Malayalam',
    'kan': 'Kannada',
    'kn': 'Kannada',
    'mar': 'Marathi',
    'mr': 'Marathi',
    'pan': 'Punjabi',
    'pa': 'Punjabi',
    'urd': 'Urdu',
    'ur': 'Urdu',
    'kor': 'Korean',
    'ko': 'Korean',
    'jpn': 'Japanese',
    'ja': 'Japanese',
    'spa': 'Spanish',
    'es': 'Spanish',
    'fra': 'French',
    'fr': 'French',
    'deu': 'German',
    'ger': 'German',
    'de': 'German',
    'ara': 'Arabic',
    'ar': 'Arabic',
    'zho': 'Chinese',
    'chi': 'Chinese',
    'zh': 'Chinese',
    'rus': 'Russian',
    'ru': 'Russian',
    'ita': 'Italian',
    'it': 'Italian',
    'por': 'Portuguese',
    'pt': 'Portuguese',
  };

  String _trackLabel(String? title, String? language, String fallback) {
    final lang = language?.toLowerCase().trim();
    var base =
        _languages[lang] ??
        (lang != null && lang.isNotEmpty && lang != 'und'
            ? lang.toUpperCase()
            : null);
    final t = title?.trim() ?? '';
    if (base == null) {
      // Use the title unless it's a raw code / placeholder.
      base = (t.isEmpty || t.length <= 3) ? fallback : t;
    }
    final lower = t.toLowerCase();
    if (lower.contains('sdh')) return '$base (SDH)';
    if (lower.contains('forced')) return '$base (Forced)';
    return base;
  }

  void _showTracks() {
    final audios = _tracks.audio
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList();
    final subtitles = _tracks.subtitle
        .where((t) => t.id != 'auto' && t.id != 'no')
        .toList();
    var selAudio = _track.audio.id;
    var selSub = _track.subtitle.id;
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.surface,
      isScrollControlled: true,
      enableDrag: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(16)),
      ),
      builder: (_) => StatefulBuilder(
        builder: (_, setSheet) => SizedBox(
          height: MediaQuery.sizeOf(context).height,
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 28),
              child: Column(
                children: [
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Audio',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            if (audios.isEmpty)
                              const Text(
                                'No audio tracks',
                                style: TextStyle(
                                  color: AppColors.textSecondary,
                                ),
                              ),
                            for (var i = 0; i < audios.length; i++)
                              _trackTile(
                                _trackLabel(
                                  audios[i].title,
                                  audios[i].language,
                                  'Audio ${i + 1}',
                                ),
                                selected: selAudio == audios[i].id,
                                onTap: () async {
                                  selAudio = audios[i].id;
                                  setSheet(() {});
                                  await _player.setAudioTrack(audios[i]);
                                },
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 32),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Text(
                              'Subtitles',
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 8),
                            _trackTile(
                              'Off',
                              selected: selSub == 'no',
                              onTap: () async {
                                selSub = 'no';
                                setSheet(() {});
                                await _player.setSubtitleTrack(
                                  SubtitleTrack.no(),
                                );
                              },
                            ),
                            for (var i = 0; i < subtitles.length; i++)
                              _trackTile(
                                _trackLabel(
                                  subtitles[i].title,
                                  subtitles[i].language,
                                  'Subtitle ${i + 1}',
                                ),
                                selected: selSub == subtitles[i].id,
                                onTap: () async {
                                  selSub = subtitles[i].id;
                                  setSheet(() {});
                                  await _player.setSubtitleTrack(subtitles[i]);
                                  final platform = _player.platform;
                                  if (platform is NativePlayer) {
                                    await platform.setProperty(
                                      'sub-visibility',
                                      'yes',
                                    );
                                    await platform.setProperty(
                                      'sub-delay',
                                      _subDelay.toString(),
                                    );
                                  }
                                },
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 24),
                  Row(
                    children: [
                      const Expanded(
                        child: Text(
                          'Subtitle timing',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _adjustSubDelay(-0.5, setSheet),
                        icon: const Icon(
                          Icons.remove_circle_outline,
                          color: Colors.white,
                        ),
                      ),
                      SizedBox(
                        width: 64,
                        child: Text(
                          _subDelay == 0
                              ? 'In sync'
                              : '${_subDelay > 0 ? '+' : ''}${_subDelay.toStringAsFixed(1)}s',
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.white70),
                        ),
                      ),
                      IconButton(
                        onPressed: () => _adjustSubDelay(0.5, setSheet),
                        icon: const Icon(
                          Icons.add_circle_outline,
                          color: Colors.white,
                        ),
                      ),
                    ],
                  ),
                  const Text(
                    'Subtitles early? Tap +. Subtitles late? Tap -.',
                    style: TextStyle(color: Colors.white38, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ).whenComplete(_scheduleHide);
  }

  Future<void> _adjustSubDelay(
    double delta,
    void Function(void Function()) setSheet,
  ) async {
    _subDelay = ((_subDelay + delta) * 2).round() / 2;
    final platform = _player.platform;
    if (platform is NativePlayer) {
      await platform.setProperty('sub-delay', _subDelay.toString());
    }
    setSheet(() {});
    if (mounted) setState(() {});
  }

  Widget _trackTile(
    String label, {
    required bool selected,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      behavior: HitTestBehavior.opaque,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
        child: Row(
          children: [
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: selected ? FontWeight.w800 : FontWeight.w500,
                  color: selected ? Colors.white : AppColors.textSecondary,
                ),
              ),
            ),
            if (selected)
              const Icon(Icons.check, color: AppColors.brand, size: 20),
          ],
        ),
      ),
    );
  }
}
