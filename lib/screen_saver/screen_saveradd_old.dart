import 'dart:async';
import 'package:PatientTabletApp/widgets/navigation_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_player/video_player.dart';
import 'package:visibility_detector/visibility_detector.dart';
import 'package:chewie/chewie.dart';

import '../signin_signup/login_screen.dart';
import '../sliding_Card/Sliding_Card.dart';
import 'widgets/audio_helper.dart';

// Banner model
class BannerItem {
  final String imageUrl;
  final String? title;
  final String? subtitle;

  BannerItem({
    required this.imageUrl,
    this.title,
    this.subtitle,
  });
}

class ImageCarouselOld extends StatefulWidget {
  const ImageCarouselOld({super.key});

  @override
  _ImageCarouselOldState createState() => _ImageCarouselOldState();
}

class _ImageCarouselOldState extends State<ImageCarouselOld>
    with TickerProviderStateMixin, WidgetsBindingObserver {
  // Video URL - you can change this to your desired video
  final String videoUrl = 'assets/videos/videoAd2.mp4';

  // Video controllers
  VideoPlayerController? _videoController;
  ChewieController? _chewieController;

  // Audio state
  bool _isMuted = true;
  bool _isVideoInitialized = false;

  // Animation controllers
  late AnimationController _textAnimationController;
  late Animation<Offset> _slideAnimation;

  // Text animation timer
  Timer? _textTimer;
  int _currentTextIndex = 0;

  // Animated texts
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

  // Banner carousel data

  // Carousel controller

  // Logout functionality
  bool _isLongPressing = false;
  int _longPressTimer = 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initializeAnimations();
    _initializeVideo();
    _startTextAnimation();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _textAnimationController.dispose();
    _textTimer?.cancel();
    _disposeVideo();
    super.dispose();
  }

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
      // ✅ Configure audio session to route audio as media (to loudspeaker)
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());

      _videoController = videoUrl.startsWith('http')
          ? VideoPlayerController.network(videoUrl)
          : VideoPlayerController.asset(videoUrl);

      await _videoController!.initialize();

      // ✅ Ensure video loops
      await _videoController!.setLooping(true);

      // ✅ Apply current mute state
      await _videoController!.setVolume(_isMuted ? 0.0 : 1.0);

      _chewieController = ChewieController(
        videoPlayerController: _videoController!,
        autoPlay: true,
        looping: true, // ✅ double-safety
        showControls: false, // using custom controls
        allowFullScreen: true,
        allowMuting: true,
      );

      if (mounted) {
        setState(() => _isVideoInitialized = true);
      }
    } catch (e) {
      debugPrint('Error initializing video: $e');
      if (mounted) {
        setState(() => _isVideoInitialized = false);
      }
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

  // Logout functionality
  Future<void> _logout() async {
    SharedPreferences prefs = await SharedPreferences.getInstance();
    await prefs.clear();

    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
      (route) => false,
    );

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('Logged out successfully!'),
        backgroundColor: Colors.green,
      ),
    );
  }

  void _startLogoutTimer() {
    setState(() {
      _isLongPressing = true;
      _longPressTimer = 5;
    });

    Timer.periodic(const Duration(seconds: 3), (timer) {
      if (!_isLongPressing) {
        timer.cancel();
        return;
      }

      setState(() {
        _longPressTimer--;
      });

      if (_longPressTimer <= 0) {
        timer.cancel();
        _logout();
      }
    });
  }

  void _cancelLogoutTimer() {
    setState(() {
      _isLongPressing = false;
      _longPressTimer = 0;
    });
  }

  Widget _buildVideoContainer(double width, double height, bool isTablet) {
    return Container(
      margin: EdgeInsets.symmetric(horizontal: 10),
      // width: width,
      height: height,
      // margin: const EdgeInsets.symmetric(horizontal: 10),
      decoration: BoxDecoration(
        // borderRadius: BorderRadius.circular(12),
        // border: Border.all( width: 2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        // borderRadius: BorderRadius.circular(10),
        child: !_isVideoInitialized || _chewieController == null
            ? Container(
                color: Colors.black,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    Container(
                      color: Colors.grey[900],
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(
                            Icons.video_library,
                            color: Colors.white,
                            size: 80,
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Loading Video...',
                            style: GoogleFonts.poppins(
                              color: Colors.white,
                              fontSize: 16,
                            ),
                          ),
                          const SizedBox(height: 16),
                          const CircularProgressIndicator(
                            color: Colors.white,
                          ),
                        ],
                      ),
                    ),
                    Positioned(
                      bottom: 16,
                      right: 16,
                      child: FloatingActionButton.small(
                        onPressed: _initializeVideo,
                        backgroundColor: Colors.white.withOpacity(0.8),
                        child: const Icon(Icons.refresh, color: Colors.black),
                      ),
                    ),
                  ],
                ),
              )
            : VisibilityDetector(
                key: const Key('main-video'),
                onVisibilityChanged: (info) {
                  if (_videoController != null) {
                    if (info.visibleFraction >= 0.6) {
                      if (!_videoController!.value.isPlaying) {
                        _videoController!.play();
                      }
                    } else {
                      if (_videoController!.value.isPlaying) {
                        _videoController!.pause();
                      }
                    }
                  }
                },
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    FittedBox(
                      fit: BoxFit.cover, // fill the container
                      child: SizedBox(
                        width: _videoController!.value.size.width - 60,
                        height: _videoController!.value.size.height - 100,
                        child: Chewie(controller: _chewieController!),
                      ),
                    ),

                    // Custom control overlay
                    Positioned(
                      top: 16,
                      right: 16,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          // Mute/Unmute button
                          FloatingActionButton.small(
                            heroTag: "mute_btn",
                            onPressed: _toggleMute,
                            backgroundColor: Colors.black.withOpacity(0.6),
                            child: Icon(
                              _isMuted ? Icons.volume_off : Icons.volume_up,
                              color: Colors.white,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 8),
                          // Play/Pause button
                        ],
                      ),
                    ),
                  ],
                ),
              ),
      ),
    );
  }

  // Build banner with animated text and floating button
  Widget _buildBannerContainer(double width, double height, bool isTablet) {
    double fontSize = isTablet ? 60 : 18;
    double buttonHeight = isTablet ? 85 : 50;

    return Container(
      padding: const EdgeInsets.only(left: 16, right: 6),
      // width: width,
      height: height,
      margin: const EdgeInsets.only(left: 10, right: 10, top: 4),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            Color(0xFF1E3A8A), // Deep blue
            Color(0xFF3B82F6), // Lighter blue
          ],
        ),
        // borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.2),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Stack(
        children: [
          // Animated text on the left
          Positioned(
            left: 10,
            top: 0,
            bottom: 0,
            right: 20, // leave space for button
            child: Align(
              alignment:
                  Alignment.centerLeft, // ✅ horizontal: left, vertical: center
              child: SlideTransition(
                position: _slideAnimation, // Animation<Offset>
                child: Text(
                  _animatedTexts[_currentTextIndex],
                  style: GoogleFonts.poppins(
                    color: Colors.white,
                    fontSize: fontSize,
                    fontWeight: FontWeight.w900,
                  ),
                  textAlign: TextAlign.left, // ✅ text aligns left
                ),
              ),
            ),
          ),

          // Get Started floating button on the right
          Positioned(
            right: 10,
            top: 0,
            bottom: 0,
            child: Center(
              child: Container(
                width: MediaQuery.of(context).size.width * 0.4,
                height: buttonHeight,
                child: ElevatedButton(
                  onPressed: () {
                    // Navigator.push(
                    //   context,
                    //   MaterialPageRoute(
                    //     builder: (context) => const SpecialitiesScreen(),
                    //   ),
                    // );
                    NavigationService.navigateToLoginOrSpecialities(context);
                  },
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: isTablet
                          ? BorderRadius.circular(16)
                          : BorderRadius.circular(8),
                    ),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        'Get Started >>',
                        // avoids ugly overflow
                        maxLines: 1, // or 2 if you want wrapping
                        style: GoogleFonts.poppins(
                          fontWeight: FontWeight.bold,
                          fontSize: isTablet ? 40 : 15,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        toolbarHeight: 100,
        backgroundColor: Colors.white,
        elevation: 0,
        centerTitle: true,
        automaticallyImplyLeading: false,
        title: SizedBox(
            height: 64, width: 183, child: Image.asset('assets/btclogo.png')),
      ),
      body: GestureDetector(
        onLongPressStart: (_) => _startLogoutTimer(),
        onLongPressEnd: (_) => _cancelLogoutTimer(),
        onLongPressCancel: () => _cancelLogoutTimer(),
        child: Stack(
          children: [
            SafeArea(
              child: LayoutBuilder(
                builder: (context, constraints) {
                  bool isTablet = constraints.maxWidth >= 800;
                  double screenWidth = constraints.maxWidth;
                  double screenHeight = constraints.maxHeight;

                  // Responsive dimensions
                  double videoHeight =
                      isTablet ? screenHeight * 0.85 : screenHeight * 0.8;
                  double bannerHeight = isTablet ? 180 : 90;
                  double spacing = isTablet ? 30 : 20;

                  return SingleChildScrollView(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Video Container
                        _buildVideoContainer(
                          screenWidth * 0.9,
                          videoHeight,
                          isTablet,
                        ),

                        SizedBox(height: spacing),

                        // Banner with animated text and button
                        _buildBannerContainer(
                          screenWidth,
                          bannerHeight,
                          isTablet,
                        ),
                      ],
                    ),
                  );
                },
              ),
            ),

            // Logout timer overlay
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
