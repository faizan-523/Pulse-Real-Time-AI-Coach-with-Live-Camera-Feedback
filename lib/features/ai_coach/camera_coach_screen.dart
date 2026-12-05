import 'dart:io';
import 'dart:math' as math;
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_pose_detection/google_mlkit_pose_detection.dart';
import 'package:flutter_tts/flutter_tts.dart';
import '../../core/theme/app_colors.dart';

class CameraCoachScreen extends StatefulWidget {
  const CameraCoachScreen({super.key});

  @override
  State<CameraCoachScreen> createState() => _CameraCoachScreenState();
}

class _CameraCoachScreenState extends State<CameraCoachScreen> {
  CameraController? _controller;
  final FlutterTts _flutterTts = FlutterTts();

  bool _voiceCoachingEnabled = true;
  bool _voiceReady = false;

  String? _lastVoiceMessage;
  DateTime? _lastVoiceTime;

  final PoseDetector _poseDetector = PoseDetector(
    options: PoseDetectorOptions(
      mode: PoseDetectionMode.stream,
      model: PoseDetectionModel.base,
    ),
  );

  List<CameraDescription> _cameras = [];
  int _selectedCamera = 0;

  bool _isLoading = true;
  bool _isProcessing = false;

  String? _error;
  bool _bodyDetected = false;
  int _landmarkCount = 0;
  List<Pose> _detectedPoses = [];
  Size _imageSize = Size.zero;
  bool _debugPrinted = false;

  // Rule-based form score (0-100) and angle feedback for active exercise
  int _formScore = 0;
  String _formFeedback = 'GET READY - STAND STRAIGHT';

  // Squat tracking
  int _squatFormScore = 0;
  String _squatFeedback = 'GET READY';
  int _squatReps = 0;
  bool _isSquattingDown = false;
  double _kneeAngle = 180;
  String _squatStatus = 'STAND STRAIGHT';

  // Push-up tracking
  int _pushUpReps = 0;
  bool _isPushUpDown = false;
  double _elbowAngle = 180;
  String _pushUpStatus = 'READY';

  // Bicep curl tracking
  int _bicepCurlReps = 0;
  bool _isBicepCurled = false;
  bool _bicepStartedExtended = false;
  String _bicepCurlStatus = 'EXTEND YOUR ARMS';

  // Walking lunge tracking
  int _lungeReps = 0;
  bool _isLungeDown = false;
  double _lungeAngle = 180;
  String _lungeStatus = 'STAND STRAIGHT';

  // Shoulder Press tracking
  int _shoulderPressReps = 0;
  bool _isShoulderPressedUp = false;
  double _shoulderAngle = 0;
  String _shoulderPressStatus = 'READY';

  // Plank tracking
  int _plankSeconds = 0;
  bool _isPlankHolding = false;
  double _plankAngle = 0;
  String _plankStatus = 'GET INTO PLANK POSITION';
  DateTime? _plankStartTime;

  String _selectedExercise = 'Squats';

  DateTime _sessionStartTime = DateTime.now();

  int _formScoreTotal = 0;
  int _formScoreSamples = 0;

  // Heuristic fatigue tracking: rep tempo + recent form-score trend.
  String _fatigueLevel = 'NORMAL';
  String _fatigueMessage = 'Performance looks steady. Keep your pace.';
  final List<double> _baselineRepIntervals = [];
  final List<double> _recentRepIntervals = [];
  final List<int> _initialFormScores = [];
  final List<int> _recentFormScores = [];
  DateTime? _lastRepCompletedAt;
  DateTime? _lastFatigueSampleAt;

  bool _isSaving = false;
  bool _hasSavedSession = false;

  int get _totalPlankSeconds {
    if (_isPlankHolding && _plankStartTime != null) {
      final currentElapsed =
          DateTime.now().difference(_plankStartTime!).inSeconds;
      return _plankSeconds + (currentElapsed > 0 ? currentElapsed : 0);
    }
    return _plankSeconds;
  }

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _initializeVoiceCoach();
  }

  Future<void> _initializeVoiceCoach() async {
    try {
      await _flutterTts.setLanguage('en-US');
      await _flutterTts.setSpeechRate(0.48);
      await _flutterTts.setPitch(1.0);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.awaitSpeakCompletion(false);

      _voiceReady = true;
    } catch (e) {
      debugPrint('Voice Coach initialization error: $e');
    }
  }

  Future<void> _speakCoach(String message) async {
    if (!_voiceCoachingEnabled || !_voiceReady) return;

    final now = DateTime.now();

    if (_lastVoiceMessage == message &&
        _lastVoiceTime != null &&
        now.difference(_lastVoiceTime!).inSeconds < 2) {
      return;
    }

    _lastVoiceMessage = message;
    _lastVoiceTime = now;

    try {
      await _flutterTts.stop();
      await _flutterTts.speak(message);
    } catch (e) {
      debugPrint('Voice Coach error: $e');
    }
  }

  Future<void> _initializeCamera() async {
    try {
      _cameras = await availableCameras();

      if (_cameras.isEmpty) {
        throw Exception('No camera found.');
      }

      final backCamera = _cameras.indexWhere(
            (camera) => camera.lensDirection == CameraLensDirection.back,
      );

      _selectedCamera = backCamera == -1 ? 0 : backCamera;
      await _startCamera();
    } catch (e) {
      if (!mounted) return;

      setState(() {
        _error = e.toString();
        _isLoading = false;
      });
    }
  }

  Future<void> _startCamera() async {
    final previousController = _controller;
    _controller = null;

    if (previousController != null) {
      await previousController.dispose();
    }

    if (!mounted) return;

    final controller = CameraController(
      _cameras[_selectedCamera],
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: Platform.isAndroid
          ? ImageFormatGroup.nv21
          : ImageFormatGroup.bgra8888,
    );

    _controller = controller;

    try {
      await controller.initialize();

      if (!mounted || _controller != controller) return;

      await controller.startImageStream(_processCameraImage);

      if (!mounted) return;

      setState(() {
        _isLoading = false;
        _error = null;
      });
    } catch (e) {
      await controller.dispose();

      if (!mounted) return;

      setState(() {
        _error = 'Camera error: $e';
        _isLoading = false;
      });
    }
  }

  double? _calculateAngle(
      PoseLandmark? first,
      PoseLandmark? middle,
      PoseLandmark? last,
      ) {
    if (first == null || middle == null || last == null) {
      return null;
    }

    if (first.likelihood < 0.5 ||
        middle.likelihood < 0.5 ||
        last.likelihood < 0.5) {
      return null;
    }

    final radians = math.atan2(
      first.y - middle.y,
      first.x - middle.x,
    ) -
        math.atan2(
          last.y - middle.y,
          last.x - middle.x,
        );

    var degrees = radians.abs() * 180 / math.pi;

    if (degrees > 180) {
      degrees = 360 - degrees;
    }

    return degrees;
  }

  double? _calculateKneeAngle(Pose pose) {
    final leftAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.leftHip],
      pose.landmarks[PoseLandmarkType.leftKnee],
      pose.landmarks[PoseLandmarkType.leftAnkle],
    );

    final rightAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.rightHip],
      pose.landmarks[PoseLandmarkType.rightKnee],
      pose.landmarks[PoseLandmarkType.rightAnkle],
    );

    if (leftAngle != null && rightAngle != null) {
      return (leftAngle + rightAngle) / 2;
    }

    return leftAngle ?? rightAngle;
  }

  double? _calculateLungeKneeAngle(Pose pose) {
    final leftAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.leftHip],
      pose.landmarks[PoseLandmarkType.leftKnee],
      pose.landmarks[PoseLandmarkType.leftAnkle],
    );

    final rightAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.rightHip],
      pose.landmarks[PoseLandmarkType.rightKnee],
      pose.landmarks[PoseLandmarkType.rightAnkle],
    );

    if (leftAngle != null && rightAngle != null) {
      return math.min(leftAngle, rightAngle);
    }

    return leftAngle ?? rightAngle;
  }

  double? _calculateShoulderPressAngle(Pose pose) {
    final leftAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.leftHip],
      pose.landmarks[PoseLandmarkType.leftShoulder],
      pose.landmarks[PoseLandmarkType.leftElbow],
    );

    final rightAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.rightHip],
      pose.landmarks[PoseLandmarkType.rightShoulder],
      pose.landmarks[PoseLandmarkType.rightElbow],
    );

    if (leftAngle != null && rightAngle != null) {
      return (leftAngle + rightAngle) / 2;
    }

    return leftAngle ?? rightAngle;
  }

  double? _calculatePlankAngle(Pose pose) {
    final leftAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.leftShoulder],
      pose.landmarks[PoseLandmarkType.leftHip],
      pose.landmarks[PoseLandmarkType.leftAnkle],
    );

    final rightAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.rightShoulder],
      pose.landmarks[PoseLandmarkType.rightHip],
      pose.landmarks[PoseLandmarkType.rightAnkle],
    );

    if (leftAngle != null && rightAngle != null) {
      return (leftAngle + rightAngle) / 2;
    }

    return leftAngle ?? rightAngle;
  }

  double? _calculateElbowAngle(Pose pose) {
    final leftAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.leftShoulder],
      pose.landmarks[PoseLandmarkType.leftElbow],
      pose.landmarks[PoseLandmarkType.leftWrist],
    );

    final rightAngle = _calculateAngle(
      pose.landmarks[PoseLandmarkType.rightShoulder],
      pose.landmarks[PoseLandmarkType.rightElbow],
      pose.landmarks[PoseLandmarkType.rightWrist],
    );

    if (leftAngle != null && rightAngle != null) {
      return (leftAngle + rightAngle) / 2;
    }

    return leftAngle ?? rightAngle;
  }

  (int, String) _evaluateSquatForm(double angle) {
    if (angle >= 160) {
      return (100, 'GOOD STANDING POSITION');
    } else if (angle >= 100 && angle < 160) {
      return (85, 'CONTROL YOUR MOVEMENT');
    } else if (angle >= 70 && angle < 100) {
      return (100, 'GOOD SQUAT DEPTH');
    } else {
      return (60, 'CHECK YOUR KNEE POSITION');
    }
  }

  (int, String) _evaluatePushUpForm(double angle) {
    if (angle >= 160) {
      return (95, 'STRONG PLANK LOCKOUT');
    } else if (angle >= 90 && angle < 160) {
      return (85, 'LOWER CHEST TOWARD FLOOR');
    } else if (angle >= 65 && angle < 90) {
      return (100, 'DEEP PUSH-UP ELBOW ANGLE');
    } else {
      return (65, 'ELBOWS BENT TOO FAR - RAISE SLIGHTLY');
    }
  }

  (int, String) _evaluateBicepCurlForm(double angle) {
    if (angle > 150) {
      return (95, 'ARMS EXTENDED - READY TO CURL');
    } else if (angle >= 65 && angle <= 150) {
      return (80, 'KEEP ELBOWS TUCKED AND CURL UP');
    } else if (angle >= 30 && angle < 65) {
      return (100, 'STRONG PEAK BICEP CONTRACTION');
    } else {
      return (70, 'OVER-CURLED - CONTROL LOWERING');
    }
  }

  (int, String) _evaluateLungeForm(double angle) {
    if (angle >= 155) {
      return (95, 'UPRIGHT STANCE - STEP INTO LUNGE');
    } else if (angle >= 110 && angle < 155) {
      return (80, 'SINK DEEPER TOWARD 90 DEGREES');
    } else if (angle >= 75 && angle < 110) {
      return (100, 'SOLID FRONT KNEE LUNGE ANGLE');
    } else {
      return (65, 'FRONT KNEE BENT TOO FAR - KEEP TORSO TALL');
    }
  }

  (int, String) _evaluateShoulderPressForm(double angle) {
    if (angle >= 150) {
      return (100, 'FULL OVERHEAD PRESS EXTENSION');
    } else if (angle >= 100 && angle < 150) {
      return (85, 'PRESS ARMS HIGHER OVERHEAD');
    } else if (angle >= 65 && angle < 100) {
      return (90, 'GOOD RACKED START POSITION');
    } else {
      return (60, 'RAISE ELBOWS TO SHOULDER HEIGHT');
    }
  }

  (int, String) _evaluatePlankForm(double? angle) {
    if (angle == null) {
      return (0, 'MOVE INTO CAMERA VIEW');
    }
    if (angle >= 165 && angle <= 180) {
      return (100, 'STRAIGHT BODY LINE - CORE ENGAGED');
    } else if (angle >= 155 && angle < 165) {
      return (85, 'SLIGHT HIP DIP - TIGHTEN CORE');
    } else if (angle > 180 && angle <= 190) {
      return (85, 'HIPS SLIGHTLY HIGH - LEVEL OUT');
    } else {
      return (40, 'FORM BROKEN - TIMER PAUSED');
    }
  }

  String _initialFeedbackForExercise(String exercise) {
    switch (exercise) {
      case 'Squats':
        return 'GET READY';
      case 'Push-ups':
        return 'GET IN PLANK - LOWER CHEST';
      case 'Bicep Curls':
        return 'EXTEND ARMS TO START';
      case 'Lunges':
        return 'STAND TALL - STEP FORWARD';
      case 'Shoulder Press':
        return 'BRING ARMS TO SHOULDER LEVEL';
      case 'Plank':
        return 'ALIGN SHOULDERS, HIPS, AND ANKLES';
      default:
        return 'GET READY';
    }
  }

  void _commitAndFreezePlankTimer() {
    if (_isPlankHolding && _plankStartTime != null) {
      final elapsed = DateTime.now().difference(_plankStartTime!).inSeconds;
      if (elapsed > 0) {
        _plankSeconds += elapsed;
      }
    }
    _isPlankHolding = false;
    _plankStartTime = null;
  }

  void _handleMissingJointData() {
    _formScore = 0;
    _formFeedback = 'MOVE INTO CAMERA VIEW';

    if (_selectedExercise == 'Squats') {
      _squatFormScore = 0;
      _squatFeedback = 'MOVE INTO CAMERA VIEW';
      _isSquattingDown = false;
      _squatStatus = 'POSITION IN VIEW';
    } else if (_selectedExercise == 'Push-ups') {
      _isPushUpDown = false;
      _pushUpStatus = 'POSITION IN VIEW';
    } else if (_selectedExercise == 'Bicep Curls') {
      _isBicepCurled = false;
      _bicepStartedExtended = false;
      _bicepCurlStatus = 'POSITION IN VIEW';
    } else if (_selectedExercise == 'Lunges') {
      _isLungeDown = false;
      _lungeStatus = 'POSITION IN VIEW';
    } else if (_selectedExercise == 'Shoulder Press') {
      _isShoulderPressedUp = false;
      _shoulderPressStatus = 'POSITION IN VIEW';
    } else if (_selectedExercise == 'Plank') {
      _commitAndFreezePlankTimer();
      _plankStatus = 'TIMER PAUSED - MOVE INTO VIEW';
    }
  }

  void _recordRepCompletion() {
    final now = DateTime.now();
    if (_lastRepCompletedAt != null) {
      final interval = now.difference(_lastRepCompletedAt!).inMilliseconds / 1000;
      if (interval > 0.25 && interval < 120) {
        if (_baselineRepIntervals.length < 3) {
          _baselineRepIntervals.add(interval);
        }
        _recentRepIntervals.add(interval);
        if (_recentRepIntervals.length > 3) {
          _recentRepIntervals.removeAt(0);
        }
      }
    }
    _lastRepCompletedAt = now;
  }

  void _updateFatigueAssessment() {
    final now = DateTime.now();

    // Sample form once per second rather than on every camera frame.
    if (_lastFatigueSampleAt == null ||
        now.difference(_lastFatigueSampleAt!).inSeconds >= 1) {
      _lastFatigueSampleAt = now;
      if (_formScore > 0) {
        if (_initialFormScores.length < 5) {
          _initialFormScores.add(_formScore);
        }
        _recentFormScores.add(_formScore);
        if (_recentFormScores.length > 5) {
          _recentFormScores.removeAt(0);
        }
      }
    }

    double average(List<num> values) {
      if (values.isEmpty) return 0;
      return values.reduce((a, b) => a + b) / values.length;
    }

    final baselineTempo = average(_baselineRepIntervals);
    final recentTempo = average(_recentRepIntervals);
    final tempoRatio = baselineTempo > 0 && recentTempo > 0
        ? recentTempo / baselineTempo
        : 1.0;

    final initialForm = average(_initialFormScores);
    final recentForm = average(_recentFormScores);
    final formDrop = initialForm > 0 && recentForm > 0
        ? initialForm - recentForm
        : 0.0;

    final hasTempoData =
        _baselineRepIntervals.length >= 3 && _recentRepIntervals.length >= 3;
    final highFatigue = (hasTempoData && tempoRatio >= 1.8) ||
        (_recentFormScores.length >= 3 &&
            (formDrop >= 35 || recentForm < 55));
    final moderateFatigue = (hasTempoData && tempoRatio >= 1.5) ||
        (_initialFormScores.length >= 5 &&
            _recentFormScores.length >= 3 &&
            formDrop >= 20);

    String nextLevel = 'NORMAL';
    String nextMessage = 'Performance looks steady. Keep your pace.';

    if (highFatigue) {
      nextLevel = 'HIGH';
      nextMessage =
      'High fatigue signs detected. Stop and rest for 60 to 90 seconds.';
    } else if (moderateFatigue) {
      nextLevel = 'MODERATE';
      nextMessage =
      'Your pace or form is declining. Slow down and consider a short rest.';
    }

    if (nextLevel != _fatigueLevel) {
      _fatigueLevel = nextLevel;
      _fatigueMessage = nextMessage;

      if (nextLevel == 'HIGH') {
        _speakCoach('High fatigue signs detected. Please rest for 60 to 90 seconds.');
      } else if (nextLevel == 'MODERATE') {
        _speakCoach('Your performance is slowing. Take a short rest if needed.');
      } else if (nextLevel == 'NORMAL') {
        _fatigueMessage = 'Performance looks steady. Keep your pace.';
      }
    } else {
      _fatigueMessage = nextMessage;
    }
  }

  void _resetFatigueTracking() {
    _fatigueLevel = 'NORMAL';
    _fatigueMessage = 'Performance looks steady. Keep your pace.';
    _baselineRepIntervals.clear();
    _recentRepIntervals.clear();
    _initialFormScores.clear();
    _recentFormScores.clear();
    _lastRepCompletedAt = null;
    _lastFatigueSampleAt = null;
  }

  Future<void> _processCameraImage(CameraImage image) async {
    if (_isProcessing) return;

    _isProcessing = true;

    if (!_debugPrinted) {
      debugPrint('IMAGE SIZE: ${image.width} x ${image.height}');
      debugPrint('PREVIEW SIZE: ${_controller?.value.previewSize}');
      debugPrint(
        'DEVICE ORIENTATION: ${_controller?.value.deviceOrientation}',
      );
      _debugPrinted = true;
    }

    try {
      final inputImage = _inputImageFromCameraImage(image);

      if (inputImage == null) return;

      final poses = await _poseDetector.processImage(inputImage);
      if (!mounted) return;

      final pose = poses.isNotEmpty ? poses.first : null;
      final detected = pose != null;
      final count = pose?.landmarks.length ?? 0;

      final kneeAngle =
      pose == null ? null : _calculateKneeAngle(pose);
      final elbowAngle =
      pose == null ? null : _calculateElbowAngle(pose);
      final lungeAngle =
      pose == null ? null : _calculateLungeKneeAngle(pose);
      final shoulderPressAngle =
      pose == null ? null : _calculateShoulderPressAngle(pose);
      final plankAngle =
      pose == null ? null : _calculatePlankAngle(pose);

      setState(() {
        _detectedPoses = poses;
        _bodyDetected = detected;
        _landmarkCount = count;

        // The camera image is landscape-sized while the preview is portrait.
        _imageSize = Size(
          image.height.toDouble(),
          image.width.toDouble(),
        );

        if (_selectedExercise == 'Squats') {
          if (!detected || kneeAngle == null) {
            _handleMissingJointData();
          } else {
            _kneeAngle = kneeAngle;

            final evaluation = _evaluateSquatForm(kneeAngle);
            _squatFormScore = evaluation.$1;
            _squatFeedback = evaluation.$2;
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            if (kneeAngle < 100 && !_isSquattingDown) {
              _isSquattingDown = true;
              _squatStatus = 'GOING DOWN';
              _speakCoach('Lower into the squat');
            } else if (kneeAngle > 160 && _isSquattingDown) {
              _squatReps++;
              _recordRepCompletion();
              _isSquattingDown = false;
              _squatStatus = 'REP COMPLETED';
              _speakCoach('Rep completed. Stand tall.');
            } else if (!_isSquattingDown) {
              _squatStatus = 'STAND STRAIGHT';
            }
          }
        } else if (_selectedExercise == 'Push-ups') {
          if (!detected || elbowAngle == null) {
            _handleMissingJointData();
          } else {
            _elbowAngle = elbowAngle;

            final evaluation = _evaluatePushUpForm(elbowAngle);
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            if (elbowAngle < 90 && !_isPushUpDown) {
              _isPushUpDown = true;
              _pushUpStatus = 'GOING DOWN';
              _speakCoach('Lower your chest');
            } else if (elbowAngle > 160 && _isPushUpDown) {
              _pushUpReps++;
              _recordRepCompletion();
              _isPushUpDown = false;
              _pushUpStatus = 'REP COMPLETED';
              _speakCoach('Push up. Rep completed.');
            } else if (_isPushUpDown) {
              _pushUpStatus = 'PUSHING UP';
            } else {
              _pushUpStatus = 'READY';
            }
          }
        } else if (_selectedExercise == 'Bicep Curls') {
          if (!detected || elbowAngle == null) {
            _handleMissingJointData();
          } else {
            _elbowAngle = elbowAngle;

            final evaluation = _evaluateBicepCurlForm(elbowAngle);
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            // First establish a fully extended starting position.
            if (elbowAngle > 150 && !_isBicepCurled) {
              _bicepStartedExtended = true;
              _bicepCurlStatus = 'READY TO CURL';
            }

            // The curl is registered when the elbow bends sufficiently.
            if (_bicepStartedExtended &&
                elbowAngle < 65 &&
                !_isBicepCurled) {
              _isBicepCurled = true;
              _bicepCurlStatus = 'CONTRACTED';
              _speakCoach('Squeeze your biceps');
            } else if (_isBicepCurled && elbowAngle > 150) {
              _bicepCurlReps++;
              _recordRepCompletion();
              _isBicepCurled = false;
              _bicepStartedExtended = true;
              _bicepCurlStatus = 'REP COMPLETED';
              _speakCoach('Rep completed. Lower slowly.');
            } else if (_isBicepCurled) {
              _bicepCurlStatus = 'LOWER SLOWLY';
            } else if (!_bicepStartedExtended) {
              _bicepCurlStatus = 'EXTEND YOUR ARMS';
            }
          }
        } else if (_selectedExercise == 'Lunges') {
          if (!detected || lungeAngle == null) {
            _handleMissingJointData();
          } else {
            _lungeAngle = lungeAngle;

            final evaluation = _evaluateLungeForm(lungeAngle);
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            if (lungeAngle < 110 && !_isLungeDown) {
              _isLungeDown = true;
              _lungeStatus = 'LOWER POSITION';
              _speakCoach('Lower into the lunge');
            } else if (lungeAngle > 155 && _isLungeDown) {
              _lungeReps++;
              _recordRepCompletion();
              _isLungeDown = false;
              _lungeStatus = 'REP COMPLETED';
              _speakCoach('Rep completed. Stand tall.');
            } else if (_isLungeDown) {
              _lungeStatus = 'PUSH BACK UP';
            } else {
              _lungeStatus = 'STAND STRAIGHT';
            }
          }
        } else if (_selectedExercise == 'Shoulder Press') {
          if (!detected || shoulderPressAngle == null) {
            _handleMissingJointData();
          } else {
            _shoulderAngle = shoulderPressAngle;

            final evaluation =
            _evaluateShoulderPressForm(shoulderPressAngle);
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            if (shoulderPressAngle > 145 &&
                !_isShoulderPressedUp) {
              _isShoulderPressedUp = true;
              _shoulderPressStatus = 'ARMS UP';
              _speakCoach('Press overhead');
            } else if (shoulderPressAngle < 100 &&
                _isShoulderPressedUp) {
              _shoulderPressReps++;
              _recordRepCompletion();
              _isShoulderPressedUp = false;
              _shoulderPressStatus = 'REP COMPLETED';
              _speakCoach('Rep completed. Lower your arms.');
            } else if (_isShoulderPressedUp) {
              _shoulderPressStatus = 'LOWER ARMS';
            } else {
              _shoulderPressStatus = 'PRESS UP';
            }
          }
        } else if (_selectedExercise == 'Plank') {
          if (!detected || plankAngle == null) {
            _handleMissingJointData();
          } else {
            _plankAngle = plankAngle;

            final evaluation = _evaluatePlankForm(plankAngle);
            _formScore = evaluation.$1;
            _formFeedback = evaluation.$2;

            if (plankAngle >= 155 && plankAngle <= 180) {
              if (!_isPlankHolding) {
                _isPlankHolding = true;
                _plankStartTime = DateTime.now();
                _speakCoach('Good plank position. Keep holding.');
              }

              _plankStatus = 'GREAT FORM - HOLD';
            } else {
              final wasHolding = _isPlankHolding;
              _commitAndFreezePlankTimer();
              if (wasHolding) {
                _speakCoach('Your plank form needs adjustment. Align your body.');
              }
              _plankStatus = 'FORM INVALID - TIMER PAUSED';
            }
          }
        }
        if (detected && _formScore > 0) {
          _formScoreTotal += _formScore;
          _formScoreSamples++;
          _updateFatigueAssessment();
        }
      });
    } catch (e) {
      debugPrint('Pose detection error: $e');
    } finally {
      _isProcessing = false;
    }
  }

  InputImage? _inputImageFromCameraImage(CameraImage image) {
    final controller = _controller;

    if (controller == null || !controller.value.isInitialized) {
      return null;
    }

    final camera = _cameras[_selectedCamera];

    const orientations = {
      DeviceOrientation.portraitUp: 0,
      DeviceOrientation.landscapeLeft: 90,
      DeviceOrientation.portraitDown: 180,
      DeviceOrientation.landscapeRight: 270,
    };

    final sensorOrientation = camera.sensorOrientation;
    InputImageRotation? rotation;

    if (Platform.isIOS) {
      rotation = InputImageRotationValue.fromRawValue(
        sensorOrientation,
      );
    } else if (Platform.isAndroid) {
      var rotationCompensation =
      orientations[controller.value.deviceOrientation];

      if (rotationCompensation == null) return null;

      if (camera.lensDirection == CameraLensDirection.front) {
        rotationCompensation =
            (sensorOrientation + rotationCompensation) % 360;
      } else {
        rotationCompensation =
            (sensorOrientation - rotationCompensation + 360) % 360;
      }

      rotation = InputImageRotationValue.fromRawValue(
        rotationCompensation,
      );
    }

    if (rotation == null) return null;

    final format = InputImageFormatValue.fromRawValue(
      image.format.raw,
    );

    if (format == null) return null;

    if (Platform.isAndroid && format != InputImageFormat.nv21) {
      return null;
    }

    if (Platform.isIOS && format != InputImageFormat.bgra8888) {
      return null;
    }

    if (image.planes.length != 1) return null;

    final plane = image.planes.first;

    return InputImage.fromBytes(
      bytes: plane.bytes,
      metadata: InputImageMetadata(
        size: Size(
          image.width.toDouble(),
          image.height.toDouble(),
        ),
        rotation: rotation,
        format: format,
        bytesPerRow: plane.bytesPerRow,
      ),
    );
  }

  Future<void> _saveWorkout() async {
    if (_isSaving || _hasSavedSession) return;

    if (_currentReps <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Complete at least one rep or hold first.'),
        ),
      );
      return;
    }

    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Please login before saving your workout.'),
        ),
      );
      return;
    }

    setState(() {
      _isSaving = true;
    });

    try {
      _commitAndFreezePlankTimer();

      final durationSeconds =
          DateTime.now().difference(_sessionStartTime).inSeconds;

      final minutes = durationSeconds ~/ 60;
      final seconds = durationSeconds % 60;

      final formattedDuration =
          '$minutes:${seconds.toString().padLeft(2, '0')}';

      final averageFormScore = _formScoreSamples > 0
          ? (_formScoreTotal / _formScoreSamples).round()
          : 0;

      final isPlank = _selectedExercise == 'Plank';

      await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('workout_history')
          .add({
        'exercise_name': _selectedExercise,
        'duration': formattedDuration,
        'duration_seconds': durationSeconds,
        'reps': isPlank ? 0 : _currentReps,
        'hold_seconds': isPlank ? _currentReps : 0,
        'form_score': averageFormScore,
        'average_form_score': averageFormScore,
        'form_feedback': _formFeedback,
        'fatigue_level': _fatigueLevel,
        'fatigue_message': _fatigueMessage,
        'completed_at': FieldValue.serverTimestamp(),
        'source': 'ai_camera_coach',
      });

      if (!mounted) return;

      setState(() {
        _hasSavedSession = true;
      });

      await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => WorkoutSummaryScreen(
            exercise: _selectedExercise,
            duration: formattedDuration,
            durationSeconds: durationSeconds,
            reps: isPlank ? 0 : _currentReps,
            holdSeconds: isPlank ? _currentReps : 0,
            formScore: averageFormScore,
            feedback: _formFeedback,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to save workout: $e'),
          backgroundColor: AppColors.error,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isSaving = false;
        });
      }
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2 || _isLoading) return;

    setState(() {
      _isLoading = true;
      _bodyDetected = false;
      _landmarkCount = 0;
      _detectedPoses = [];
    });

    _selectedCamera = (_selectedCamera + 1) % _cameras.length;
    await _startCamera();
  }

  void _selectExercise(String exercise) {
    if (exercise == _selectedExercise) return;

    setState(() {
      _selectedExercise = exercise;

      _sessionStartTime = DateTime.now();
      _formScoreTotal = 0;
      _formScoreSamples = 0;
      _resetFatigueTracking();
      _hasSavedSession = false;

      _formScore = 0;
      _formFeedback = _initialFeedbackForExercise(exercise);

      _squatFormScore = 0;
      _squatFeedback = 'GET READY';
      _squatReps = 0;
      _isSquattingDown = false;
      _kneeAngle = 180;
      _squatStatus = 'STAND STRAIGHT';

      _pushUpReps = 0;
      _isPushUpDown = false;
      _elbowAngle = 180;
      _pushUpStatus = 'READY';

      _bicepCurlReps = 0;
      _isBicepCurled = false;
      _bicepStartedExtended = false;
      _bicepCurlStatus = 'EXTEND YOUR ARMS';

      _lungeReps = 0;
      _isLungeDown = false;
      _lungeAngle = 180;
      _lungeStatus = 'STAND STRAIGHT';

      _shoulderPressReps = 0;
      _isShoulderPressedUp = false;
      _shoulderAngle = 0;
      _shoulderPressStatus = 'READY';

      _plankSeconds = 0;
      _isPlankHolding = false;
      _plankAngle = 0;
      _plankStatus = 'GET INTO PLANK POSITION';
      _plankStartTime = null;
    });

    _lastVoiceMessage = null;
    _lastVoiceTime = null;
    _speakCoach('$exercise selected. ${_initialFeedbackForExercise(exercise)}');
  }

  int get _currentReps {
    if (_selectedExercise == 'Squats') return _squatReps;
    if (_selectedExercise == 'Push-ups') return _pushUpReps;
    if (_selectedExercise == 'Bicep Curls') return _bicepCurlReps;
    if (_selectedExercise == 'Lunges') return _lungeReps;
    if (_selectedExercise == 'Shoulder Press') {
      return _shoulderPressReps;
    }
    if (_selectedExercise == 'Plank') return _totalPlankSeconds;
    return 0;
  }

  double get _currentAngle {
    if (_selectedExercise == 'Squats') return _kneeAngle;
    if (_selectedExercise == 'Push-ups') return _elbowAngle;
    if (_selectedExercise == 'Bicep Curls') return _elbowAngle;
    if (_selectedExercise == 'Lunges') return _lungeAngle;
    if (_selectedExercise == 'Shoulder Press') {
      return _shoulderAngle;
    }
    if (_selectedExercise == 'Plank') return _plankAngle;
    return 0;
  }

  String get _currentStatus {
    if (_selectedExercise == 'Squats') return _squatStatus;
    if (_selectedExercise == 'Push-ups') return _pushUpStatus;
    if (_selectedExercise == 'Bicep Curls') return _bicepCurlStatus;
    if (_selectedExercise == 'Lunges') return _lungeStatus;
    if (_selectedExercise == 'Shoulder Press') {
      return _shoulderPressStatus;
    }
    if (_selectedExercise == 'Plank') return _plankStatus;
    return 'TRACKING COMING SOON';
  }

  String get _angleLabel {
    if (_selectedExercise == 'Squats') return 'KNEE ANGLE';
    if (_selectedExercise == 'Push-ups' ||
        _selectedExercise == 'Bicep Curls') {
      return 'ELBOW ANGLE';
    }
    if (_selectedExercise == 'Lunges') return 'KNEE ANGLE';
    if (_selectedExercise == 'Shoulder Press') {
      return 'SHOULDER ANGLE';
    }
    if (_selectedExercise == 'Plank') return 'BODY ALIGNMENT';
    return 'ANGLE';
  }

  bool get _supportsRepTracking =>
      _selectedExercise == 'Squats' ||
          _selectedExercise == 'Push-ups' ||
          _selectedExercise == 'Bicep Curls' ||
          _selectedExercise == 'Lunges' ||
          _selectedExercise == 'Shoulder Press';

  @override
  void dispose() {
    _flutterTts.stop();
    _controller?.dispose();
    _poseDetector.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final controller = _controller;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'AI CAMERA COACH',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: Container(
                margin: const EdgeInsets.all(16),
                width: double.infinity,
                clipBehavior: Clip.antiAlias,
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.divider),
                ),
                child: _isLoading
                    ? const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                )
                    : _error != null
                    ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.camera_alt_outlined,
                          color: AppColors.error,
                          size: 45,
                        ),
                        const SizedBox(height: 15),
                        Text(
                          _error!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(
                            color: AppColors.textPrimary,
                          ),
                        ),
                        const SizedBox(height: 15),
                        ElevatedButton(
                          onPressed: () {
                            setState(() {
                              _isLoading = true;
                              _error = null;
                            });
                            _initializeCamera();
                          },
                          child: const Text('Try Again'),
                        ),
                      ],
                    ),
                  ),
                )
                    : controller != null &&
                    controller.value.isInitialized
                    ? Stack(
                  fit: StackFit.expand,
                  children: [
                    CameraPreview(controller),
                    Positioned.fill(
                      child: CustomPaint(
                        painter: SkeletonPainter(
                          poses: _detectedPoses,
                          imageSize: _imageSize,
                          mirror: _cameras[_selectedCamera]
                              .lensDirection ==
                              CameraLensDirection.front,
                        ),
                      ),
                    ),
                    Positioned(
                      left: 16,
                      right: 16,
                      bottom: 16,
                      child: _buildStatsPanel(),
                    ),
                    Positioned(
                      top: 15,
                      left: 15,
                      child: _detectionBadge(),
                    ),
                  ],
                )
                    : const Center(
                  child: Text(
                    'Camera unavailable',
                    style: TextStyle(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 5, 20, 25),
              child: Column(
                children: [
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        'Squats',
                        'Push-ups',
                        'Bicep Curls',
                        'Lunges',
                        'Shoulder Press',
                        'Plank',
                      ].map((exercise) {
                        final isSelected =
                            _selectedExercise == exercise;

                        return Padding(
                          padding: const EdgeInsets.only(right: 8),
                          child: ChoiceChip(
                            label: Text(exercise),
                            selected: isSelected,
                            onSelected: (selected) {
                              if (selected) {
                                _selectExercise(exercise);
                              }
                            },
                            selectedColor: AppColors.primary,
                            backgroundColor: AppColors.surface,
                            labelStyle: TextStyle(
                              color: isSelected
                                  ? AppColors.background
                                  : AppColors.textPrimary,
                              fontWeight: FontWeight.w600,
                              fontSize: 12,
                            ),
                            side: BorderSide(
                              color: isSelected
                                  ? AppColors.primary
                                  : AppColors.divider,
                            ),
                            showCheckmark: false,
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    _bodyDetected
                        ? 'BODY DETECTED'
                        : 'POSITION YOUR FULL BODY IN CAMERA',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: _bodyDetected
                          ? AppColors.success
                          : AppColors.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.7,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    _bodyDetected
                        ? '$_landmarkCount body landmarks detected'
                        : 'Stand a little away from your phone.',
                    style: const TextStyle(
                      color: AppColors.textSecondary,
                      fontSize: 11,
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.surface,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(color: AppColors.divider),
                    ),
                    child: Row(
                      children: [
                        const Icon(
                          Icons.record_voice_over_rounded,
                          color: AppColors.primary,
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'VOICE COACHING',
                                style: TextStyle(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 12,
                                ),
                              ),
                              Text(
                                _voiceCoachingEnabled ? 'Enabled' : 'Disabled',
                                style: const TextStyle(
                                  color: AppColors.textSecondary,
                                  fontSize: 11,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: _voiceCoachingEnabled,
                          activeColor: AppColors.primary,
                          onChanged: (value) async {
                            setState(() {
                              _voiceCoachingEnabled = value;
                            });
                            if (value) {
                              _speakCoach('Voice coaching enabled');
                            } else {
                              await _flutterTts.stop();
                            }
                          },
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isLoading ? null : _switchCamera,
                      icon: const Icon(
                        Icons.flip_camera_android_rounded,
                      ),
                      label: const Text('SWITCH CAMERA'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.background,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton.icon(
                      onPressed: _isSaving || _hasSavedSession
                          ? null
                          : _saveWorkout,
                      icon: _isSaving
                          ? const SizedBox(
                        height: 18,
                        width: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                        ),
                      )
                          : Icon(
                        _hasSavedSession
                            ? Icons.check_circle
                            : Icons.save_rounded,
                      ),
                      label: Text(
                        _isSaving
                            ? 'SAVING WORKOUT...'
                            : _hasSavedSession
                            ? 'WORKOUT SAVED'
                            : 'SAVE WORKOUT',
                      ),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.success,
                        foregroundColor: Colors.white,
                        disabledBackgroundColor: AppColors.surfaceLight,
                        padding: const EdgeInsets.symmetric(
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatsPanel() {
    final activeScore =
    _selectedExercise == 'Squats' ? _squatFormScore : _formScore;
    final activeFeedback =
    _selectedExercise == 'Squats' ? _squatFeedback : _formFeedback;
    final clampedProgress = (activeScore.clamp(0, 100)) / 100.0;

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: AppColors.divider),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                _selectedExercise == 'Plank'
                    ? 'PLANK HOLD TIME'
                    : '${_selectedExercise.toUpperCase()} REPS',
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
              Text(
                _angleLabel,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 1.2,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Text(
                _selectedExercise == 'Plank'
                    ? '$_totalPlankSeconds'
                    : _supportsRepTracking
                    ? '$_currentReps'
                    : '--',
                style: const TextStyle(
                  color: AppColors.primary,
                  fontSize: 42,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Text(
                (_supportsRepTracking || _selectedExercise == 'Plank')
                    ? '${_currentAngle.toStringAsFixed(0)}°'
                    : '--',
                style: const TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.surfaceLight,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.divider),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'RULE-BASED FORM SCORE',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 1,
                      ),
                    ),
                    Text(
                      '$activeScore/100',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: clampedProgress,
                    minHeight: 8,
                    backgroundColor: AppColors.divider,
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  activeFeedback,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              _currentStatus,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: AppColors.primary,
                fontWeight: FontWeight.bold,
                letterSpacing: 1.3,
              ),
            ),
          ),
          const SizedBox(height: 10),
          _buildFatigueIndicator(),
        ],
      ),
    );
  }

  Widget _buildFatigueIndicator() {
    final Color indicatorColor;
    final IconData indicatorIcon;

    switch (_fatigueLevel) {
      case 'HIGH':
        indicatorColor = AppColors.error;
        indicatorIcon = Icons.warning_rounded;
        break;
      case 'MODERATE':
        indicatorColor = AppColors.warning;
        indicatorIcon = Icons.hourglass_bottom_rounded;
        break;
      default:
        indicatorColor = AppColors.success;
        indicatorIcon = Icons.check_circle_rounded;
    }

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: indicatorColor.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: indicatorColor.withValues(alpha: 0.45)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(indicatorIcon, color: indicatorColor, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'FATIGUE: $_fatigueLevel',
                  style: TextStyle(
                    color: indicatorColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 0.8,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _fatigueMessage,
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontSize: 11,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _detectionBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 12,
        vertical: 9,
      ),
      decoration: BoxDecoration(
        color: AppColors.background.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.divider),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            height: 8,
            width: 8,
            decoration: BoxDecoration(
              color: _bodyDetected
                  ? AppColors.success
                  : AppColors.warning,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            _bodyDetected ? 'BODY TRACKING' : 'SEARCHING',
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }
}


class WorkoutSummaryScreen extends StatelessWidget {
  final String exercise;
  final String duration;
  final int durationSeconds;
  final int reps;
  final int holdSeconds;
  final int formScore;
  final String feedback;

  const WorkoutSummaryScreen({
    super.key,
    required this.exercise,
    required this.duration,
    required this.durationSeconds,
    required this.reps,
    required this.holdSeconds,
    required this.formScore,
    required this.feedback,
  });

  @override
  Widget build(BuildContext context) {
    final isPlank = exercise == 'Plank';
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        backgroundColor: AppColors.background,
        title: const Text(
          'WORKOUT SUMMARY',
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w800,
            letterSpacing: 1,
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(22, 18, 22, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 12),
              Container(
                height: 92,
                width: 92,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: AppColors.success.withValues(alpha: 0.14),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.emoji_events_rounded,
                  color: AppColors.success,
                  size: 48,
                ),
              ),
              const SizedBox(height: 22),
              const Text(
                'SESSION COMPLETED!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: AppColors.textPrimary,
                  fontSize: 23,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 0.5,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                '$exercise workout saved successfully.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 30),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(22),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  children: [
                    Text(
                      isPlank ? 'TOTAL HOLD TIME' : 'TOTAL REPS',
                      style: const TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      isPlank ? '$holdSeconds sec' : '$reps',
                      style: const TextStyle(
                        color: AppColors.primary,
                        fontSize: 48,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _summaryMetric(
                            Icons.timer_outlined,
                            'DURATION',
                            duration,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: _summaryMetric(
                            Icons.accessibility_new_rounded,
                            'FORM SCORE',
                            '$formScore/100',
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 18),
              Container(
                padding: const EdgeInsets.all(18),
                decoration: BoxDecoration(
                  color: AppColors.surfaceLight,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: AppColors.divider),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'COACH FEEDBACK',
                      style: TextStyle(
                        color: AppColors.textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Text(
                      feedback,
                      style: const TextStyle(
                        color: AppColors.textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                height: 54,
                child: ElevatedButton.icon(
                  onPressed: () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.arrow_back_rounded),
                  label: const Text('BACK TO AI COACH'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.background,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Duration: $minutes min ${seconds.toString().padLeft(2, '0')} sec',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.textSecondary,
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryMetric(IconData icon, String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, color: AppColors.primary, size: 22),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(
              color: AppColors.textSecondary,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            value,
            style: const TextStyle(
              color: AppColors.textPrimary,
              fontSize: 18,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class SkeletonPainter extends CustomPainter {
  final List<Pose> poses;
  final Size imageSize;
  final bool mirror;

  SkeletonPainter({
    required this.poses,
    required this.imageSize,
    required this.mirror,
  });

  static const connections = [
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.rightShoulder],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftElbow],
    [PoseLandmarkType.leftElbow, PoseLandmarkType.leftWrist],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightElbow],
    [PoseLandmarkType.rightElbow, PoseLandmarkType.rightWrist],
    [PoseLandmarkType.leftShoulder, PoseLandmarkType.leftHip],
    [PoseLandmarkType.rightShoulder, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.rightHip],
    [PoseLandmarkType.leftHip, PoseLandmarkType.leftKnee],
    [PoseLandmarkType.leftKnee, PoseLandmarkType.leftAnkle],
    [PoseLandmarkType.rightHip, PoseLandmarkType.rightKnee],
    [PoseLandmarkType.rightKnee, PoseLandmarkType.rightAnkle],
  ];

  @override
  void paint(Canvas canvas, Size size) {
    if (poses.isEmpty || imageSize.isEmpty) return;

    final scaleX = size.width / imageSize.width;
    final scaleY = size.height / imageSize.height;
    final scale = scaleX > scaleY ? scaleX : scaleY;

    final offsetX = (size.width - imageSize.width * scale) / 2;
    final offsetY = (size.height - imageSize.height * scale) / 2;

    Offset position(PoseLandmark landmark) {
      final x = mirror ? imageSize.width - landmark.x : landmark.x;

      return Offset(
        x * scale + offsetX,
        landmark.y * scale + offsetY,
      );
    }

    final linePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 4
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;

    final jointPaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;

    final outlinePaint = Paint()
      ..color = AppColors.primary
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    for (final pose in poses) {
      for (final connection in connections) {
        final first = pose.landmarks[connection[0]];
        final second = pose.landmarks[connection[1]];

        if (first != null &&
            second != null &&
            first.likelihood > 0.4 &&
            second.likelihood > 0.4) {
          canvas.drawLine(
            position(first),
            position(second),
            linePaint,
          );
        }
      }

      for (final landmark in pose.landmarks.values) {
        if (landmark.likelihood > 0.4) {
          final point = position(landmark);
          canvas.drawCircle(point, 6, jointPaint);
          canvas.drawCircle(point, 6, outlinePaint);
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant SkeletonPainter oldDelegate) {
    return oldDelegate.poses != poses ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.mirror != mirror;
  }
}