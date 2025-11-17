// lib/screens/image_carousel_ad_screen.dart
import 'dart:async';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'package:chewie/chewie.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:google_fonts/google_fonts.dart';
import '../services/eyeball_tracking_service.dart';
import '../signin_signup/login_screen.dart';
import '../sliding_Card/Sliding_Card.dart';
import '../widgets/navigation_service.dart';
import '../sliding_Card/Sliding_Card.dart';

// Make sure to import your AudioHelper if you need speaker forcing
import 'widgets/audio_helper.dart';

class ImageCarousel extends StatefulWidget {
  final String? remoteVideoUrl; // pass network URL or null to use local
  final String reportUrl; // backend endpoint for headcount reports

  const ImageCarousel({
    Key? key,
    this.remoteVideoUrl,
    required this.reportUrl,
  }) : super(key: key);

  @override
  _ImageCarouselState createState() => _ImageCarouselState();
}

class _ImageCarouselState extends State<ImageCarousel>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // video
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;
  bool _isMuted = true;
  bool _isVideoInitialized = false;

  // animation banner
  late AnimationController _textAnimationController;
  late Animation<Offset> _slideAnimation;
  Timer? _textTimer;
  int _currentTextIndex = 0;
  final List<String> _animatedTexts = [
    "99 में Dr.",
    "सर दर्द? Dr.",
    "मुहाँसे? Dr.",
    "पीसीओएस? Dr.",
    "दवा से पहले Dr.",
    "जुकाम-बुखार? Dr.",
    "BP हाई? Dr.",
    "त्वचा पर दाने? Dr."
  ];

  // logout
  bool _isLongPressing = false;
  int _longPressTimer = 0;
  Timer? _logoutTicker;

  // eyeball tracking
  late EyeballTrackingService _trackingService;
  int _peopleTotal = 0; // currently detected faces (live)
  int _peopleLooking = 0; // currently watching (live)

  int _totalViews = 0; // cumulative "views" (counts re-appearances)
  final Map<int, DateTime> _lastSeenMap =
      {}; // last seen timestamp per trackingId
  final Duration _viewResetThreshold =
      Duration(seconds: 30); // re-appear after this = new view

  // Video source (local fallback)
  final String _localVideoAsset = 'assets/videos/videoAd2.mp4';

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // lock to portrait
    SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

    _initializeAnimations();
    _initializeVideo();
    _startTextAnimation();

    _initTracking();
  }

  Future<void> _initTracking() async {
    _trackingService = EyeballTrackingService(
      viewDuration: const Duration(seconds: 3), // or your value
      disappearDuration: const Duration(seconds: 2), // or your value
      eyeOpenThreshold: 0.3,
      yawTolerance: 25,
    );

    try {
      await _trackingService.initialize();

      _trackingService.stream.listen((map) {
        setState(() {
          _peopleLooking = map['watching'] ?? 0;
          _totalViews = map['totalViews'] ?? 0;
        });
      });
    } catch (e) {
      debugPrint('Tracking init failed: $e');
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textAnimationController.dispose();
    _textTimer?.cancel();
    _disposeVideo();
    _trackingService.dispose();
    _logoutTicker?.cancel();
    // unlock orientation if desired
    SystemChrome.setPreferredOrientations(DeviceOrientation.values);
    super.dispose();
  }

  // preserve app lifecycle video pause
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.inactive) {
      if (_videoController != null && _videoController!.value.isPlaying) {
        _videoController!.pause();
      }
    }
  }

  void _initializeAnimations() {
    _textAnimationController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 1.0),
      end: const Offset(0.0, 0.0),
    ).animate(CurvedAnimation(
      parent: _textAnimationController,
      curve: Curves.easeOutCubic,
    ));
  }

  Future<void> _initializeVideo() async {
    try {
      await AudioHelper.forceSpeaker();
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
    } catch (_) {}

    final String? remote = widget.remoteVideoUrl;
    _videoController = (remote != null && remote.isNotEmpty)
        ? VideoPlayerController.network(remote)
        : VideoPlayerController.asset(_localVideoAsset);

    await _videoController!.initialize();
    await _videoController!.setLooping(true);
    await _videoController!.setVolume(_isMuted ? 0.0 : 1.0);

    _chewieController = ChewieController(
      videoPlayerController: _videoController!,
      autoPlay: true,
      looping: true,
      showControls: false,
      allowFullScreen: true,
      allowMuting: true,
    );

    if (mounted) {
      setState(() {
        _isVideoInitialized = true;
      });
    }
  }

  void _disposeVideo() {
    _chewieController?.dispose();
    _videoController?.dispose();
  }

  void _toggleMute() {
    if (_videoController != null) {
      setState(() {
        _isMuted = !_isMuted;
        _videoController!.setVolume(_isMuted ? 0.0 : 1.0);
      });
    }
  }

  void _startTextAnimation() {
    _textAnimationController.forward();

    _textTimer = Timer.periodic(const Duration(seconds: 3), (timer) {
      _textAnimationController.reverse().then((_) {
        setState(() {
          _currentTextIndex = (_currentTextIndex + 1) % _animatedTexts.length;
        });
        _textAnimationController.forward();
      });
    });
  }

  // logout
  void _startLogoutTimer() {
    setState(() {
      _isLongPressing = true;
      _longPressTimer = 5;
    });

    _logoutTicker?.cancel();
    _logoutTicker = Timer.periodic(const Duration(seconds: 1), (t) {
      if (!_isLongPressing) {
        t.cancel();
        return;
      }
      setState(() => _longPressTimer--);
      if (_longPressTimer <= 0) {
        t.cancel();
        _performLogout();
      }
    });
  }

  void _cancelLogoutTimer() {
    setState(() {
      _isLongPressing = false;
      _longPressTimer = 0;
    });
    _logoutTicker?.cancel();
  }

  Future<void> _performLogout() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (r) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Logged out successfully!')),
    );
  }

  Widget _buildVideoArea(BuildContext context, double availableHeight) {
    // Use 16:9 aspect and make it fill the provided availableHeight (max ~85%)
    final aspect = 16 / 9;
    final width = MediaQuery.of(context).size.width;
    final height = availableHeight;
    final desiredHeight = height;
    final widgetHeight = desiredHeight;
    final widgetWidth = widgetHeight * aspect;

    return Container(
      color: Colors.black,
      width: double.infinity,
      height: widgetHeight,
      child: Stack(
        fit: StackFit.expand,
        children: [
          if (!_isVideoInitialized || _chewieController == null)
            const Center(child: CircularProgressIndicator())
          else
            FittedBox(
              fit: BoxFit.cover,
              child: SizedBox(
                width: _videoController!.value.size.width,
                height: _videoController!.value.size.height,
                child: Chewie(controller: _chewieController!),
              ),
            ),

          // mute button
          Positioned(
            top: 16,
            right: 16,
            child: FloatingActionButton.small(
              heroTag: "mute_btn",
              onPressed: _toggleMute,
              backgroundColor: Colors.black.withOpacity(0.6),
              child: Icon(
                _isMuted ? Icons.volume_off : Icons.volume_up,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),

          // eyeball overlay
          // eyeball overlay (Watching Now / Total Views / Unique Views)
          Positioned(
            top: 16,
            left: 16,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.55),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      const Icon(Icons.remove_red_eye,
                          color: Colors.white, size: 18),
                      const SizedBox(width: 8),
                      Text(
                        'Watching: $_peopleLooking',
                        style: GoogleFonts.poppins(
                          color: Colors.white,
                          fontWeight: FontWeight.w600,
                          fontSize: 14,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Views: $_totalViews',
                    style: GoogleFonts.poppins(
                      color: Colors.white70,
                      fontWeight: FontWeight.w500,
                      fontSize: 13,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBanner(BuildContext context, double height) {
    final isTablet = MediaQuery.of(context).size.width >= 800;
    final buttonHeight = isTablet ? 85.0 : 50.0;
    final fontSize = isTablet ? 40.0 : 16.0;

    return Container(
      height: height,
      padding: const EdgeInsets.only(left: 16, right: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF1E3A8A), Color(0xFF3B82F6)],
        ),
        boxShadow: [
          BoxShadow(color: Colors.black.withOpacity(0.2), blurRadius: 10)
        ],
      ),
      child: Stack(
        children: [
          Positioned.fill(
            left: 10,
            right: 120,
            child: Align(
              alignment: Alignment.centerLeft,
              child: SlideTransition(
                position: _slideAnimation,
                child: Text(
                  _animatedTexts[_currentTextIndex],
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
          Positioned(
            right: 10,
            top: 0,
            bottom: 0,
            child: Center(
              child: SizedBox(
                width: MediaQuery.of(context).size.width * 0.36,
                height: buttonHeight,
                child: ElevatedButton(
                  onPressed: () {
                    NavigationService.navigateToLoginOrSpecialities(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    'Get Started >>',
                    style: GoogleFonts.poppins(
                      fontWeight: FontWeight.bold,
                      fontSize: isTablet ? 28 : 14,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // portrait layout: top logo (100), video (~80% of remaining), banner (fixed 90)
    final totalHeight = MediaQuery.of(context).size.height;
    final topHeight = 100.0;
    final bannerHeight = 90.0;
    final videoHeight = totalHeight -
        topHeight -
        bannerHeight -
        MediaQuery.of(context).padding.top;

    return Scaffold(
      backgroundColor: Colors.white,
      body: GestureDetector(
        onLongPressStart: (_) => _startLogoutTimer(),
        onLongPressEnd: (_) => _cancelLogoutTimer(),
        onLongPressCancel: () => _cancelLogoutTimer(),
        child: Stack(
          children: [
            Column(
              children: [
                Expanded(child: _buildVideoArea(context, videoHeight)),
                _buildBanner(context, bannerHeight),
              ],
            ),

            // logout overlay
            if (_isLongPressing)
              Container(
                color: Colors.black.withOpacity(0.5),
                child: Center(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        CircularProgressIndicator(
                          value: (5 - _longPressTimer) / 5,
                          valueColor:
                              const AlwaysStoppedAnimation<Color>(Colors.red),
                          strokeWidth: 6,
                        ),
                        const SizedBox(height: 20),
                        Text(
                          'Logging out in $_longPressTimer seconds...',
                          style: GoogleFonts.poppins(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          'Release to cancel',
                          style: GoogleFonts.poppins(
                            color: Colors.grey[600],
                            fontSize: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
