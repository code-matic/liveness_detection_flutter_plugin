import 'dart:async';
import 'dart:ui' as ui;
import 'dart:developer' as dev;
import 'package:collection/collection.dart';
import 'package:liveness_detection_flutter_plugin/index.dart';

List<CameraDescription> availableCams = [];

class SelfieRegisterUserScreen extends StatefulWidget {
  final LivenessConfig config;
  const SelfieRegisterUserScreen({super.key, required this.config});

  @override
  State<SelfieRegisterUserScreen> createState() =>
      _SelfieRegisterUserScreenState();
}

class _SelfieRegisterUserScreenState extends State<SelfieRegisterUserScreen> {
  late bool _isInfoStepCompleted;
  late final List<LivenessDetectionStepItem> steps;
  CameraController? _cameraController;
  CustomPaint? _customPaint;
  int _cameraIndex = 0;
  int _currentStepIndex = 0; // Track current step index
  bool _isBusy = false;
  final GlobalKey<SelfieRegisterStepsOverlayState> _stepsKey =
      GlobalKey<SelfieRegisterStepsOverlayState>();
  bool _isProcessingStep = false;
  bool _didCloseEyes = false;
  bool _isTakingPicture = false;
  Timer? _timerToDetectFace;
  List<String> imagesPath = [];

  late final List<LivenessDetectionStepItem> _steps;

  @override
  void initState() {
    _preInitCallBack();
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback(
      (_) => _postFrameCallBack(),
    );
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    _timerToDetectFace?.cancel();
    _timerToDetectFace = null;
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: _buildBody(),
      ),
    );
  }

  void _preInitCallBack() {
    _steps = widget.config.steps;
    _isInfoStepCompleted = !widget.config.startWithInfoScreen;
  }

  void _postFrameCallBack() async {
    availableCams = await availableCameras();
    if (availableCams.any(
      (element) =>
          element.lensDirection == CameraLensDirection.front &&
          element.sensorOrientation == 90,
    )) {
      _cameraIndex = availableCams.indexOf(
        availableCams.firstWhere((element) =>
            element.lensDirection == CameraLensDirection.front &&
            element.sensorOrientation == 90),
      );
    } else {
      _cameraIndex = availableCams.indexOf(
        availableCams.firstWhere(
          (element) => element.lensDirection == CameraLensDirection.front,
        ),
      );
    }
    if (!widget.config.startWithInfoScreen) {
      _startLiveFeed();
    }
  }

  void _startLiveFeed() async {
    final camera = availableCams[_cameraIndex];
    _cameraController = CameraController(
      camera,
      ResolutionPreset.high,
      enableAudio: false,
    );
    _cameraController?.initialize().then((_) {
      if (!mounted) {
        return;
      }
      _cameraController?.startImageStream(_processCameraImage);
      setState(() {});
    });
  }

  Future<void> _processCameraImage(CameraImage cameraImage) async {
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in cameraImage.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    final Size imageSize = Size(
      cameraImage.width.toDouble(),
      cameraImage.height.toDouble(),
    );

    final camera = availableCams[_cameraIndex];
    final imageRotation = InputImageRotationValue.fromRawValue(
      camera.sensorOrientation,
    );
    if (imageRotation == null) return;

    final inputImageFormat = InputImageFormatValue.fromRawValue(
      cameraImage.format.raw,
    );
    if (inputImageFormat == null) return;

    // Corrected code
// Determine the correct format, defaulting to nv21 for Android
    final InputImageFormat finalFormat;
    if (defaultTargetPlatform == TargetPlatform.android) {
      // On Android, assume nv21 if the format is yuv_420_888 (raw value 35) or nv21 (raw value 17)
      // You might need to adjust this based on cameraImage.format.raw logs if needed
      if (cameraImage.format.raw == 35 || cameraImage.format.raw == 17) {
        finalFormat = InputImageFormat.nv21;
        print("Android detected, using InputImageFormat.nv21");
      } else {
        // If it's not a known YUV format, fallback or log error
        print(
            "Warning: Unexpected Android camera format raw value: ${cameraImage.format.raw}. Using originally detected format.");
        finalFormat = inputImageFormat; // Fallback to originally detected
      }
    } else {
      // On other platforms (iOS), use the detected format
      finalFormat = inputImageFormat;
      print("iOS or other platform detected, using format: $finalFormat");
    }

    final inputImageData = InputImageMetadata(
      size: imageSize,
      rotation: imageRotation,
      format: finalFormat, // Use the determined format
      bytesPerRow: cameraImage.planes.first.bytesPerRow,
    );

    // final inputImageData = InputImageMetadata(
    //   size: imageSize,
    //   rotation: imageRotation,
    //   format: inputImageFormat,
    //   bytesPerRow: cameraImage.planes.first.bytesPerRow,
    // );

    final inputImage = InputImage.fromBytes(
      bytes: bytes,
      metadata: inputImageData,
    );

    _processImage(inputImage);
  }

  Future<void> _processImage(InputImage inputImage) async {
    if (_isBusy) {
      return;
    }
    _isBusy = true;

    dev.log('Liveness Detection: Processing image frame');
    final faces =
        await MachineLearningHelper.instance.processInputImage(inputImage);

    dev.log('Liveness Detection: Detected ${faces.length} faces');

    if (inputImage.metadata?.size != null &&
        inputImage.metadata?.rotation != null) {
      if (faces.isEmpty) {
        dev.log('Liveness Detection: No faces detected, resetting steps');
        _customPaint = null;
        _resetSteps();
      } else {
        final firstFace = faces.first;
        final imageSize = inputImage.metadata!.size;
        final imageRotation = inputImage.metadata!.rotation;
        dev.log(
            'Liveness Detection: Creating painter with image size ${imageSize.width}x${imageSize.height}, rotation: $imageRotation');
        final painter = LivenessDetectionPainter(
          firstFace,
          imageSize,
          imageRotation,
        );
        _customPaint = CustomPaint(
          painter: painter,
          size: Size(double.infinity, double.infinity),
          child: Container(
            color: Colors.transparent,
            height: double.infinity,
            width: double.infinity,
          ),
        );
        dev.log('Liveness Detection: CustomPaint created successfully');
        // Use internal step index for detection
        if (_currentStepIndex < _steps.length) {
          final currentStepToProcess = _steps[_currentStepIndex].step;
          dev.log(
              'Face detected, processing step index: $_currentStepIndex ($currentStepToProcess)');
          _detect(
            face: firstFace,
            step: currentStepToProcess,
          );
        } else {
          dev.log(
              'All steps seem complete according to index, but received another frame?');
        }
      }
    } else {
      _resetSteps();
    }
    _isBusy = false;
    if (mounted) {
      setState(() {});
    }
  }

  Future<void> _completeStep({
    required LivenessDetectionStep step,
  }) async {
    final int indexToUpdate = _steps.indexWhere(
      (p0) => p0.step == step,
    );
    if (indexToUpdate == -1) {
      dev.log('Error: Could not find step $step to complete.');
      _stopProcessing();
      return;
    }
    _steps[indexToUpdate] = _steps[indexToUpdate].copyWith(
      isCompleted: true,
    );
    // Store the next index BEFORE potentially unmounting/rebuilding
    final nextIndex = _currentStepIndex + 1;
    if (mounted) {
      setState(() {});
    }
    await _stepsKey.currentState?.nextPage();
    // Update the internal state index if the overlay advanced successfully
    if (mounted && nextIndex < _steps.length) {
      setState(() {
        _currentStepIndex = nextIndex;
      });
      dev.log(
          'Internal step index updated to: $_currentStepIndex (${_steps[_currentStepIndex].step})');
    } else if (nextIndex >= _steps.length) {
      dev.log('All steps completed, overlay should trigger final action.');
    }
    _stopProcessing();
  }

  void _takePicture(int pictureNumber) async {
    try {
      if (_cameraController == null) return;
      if (_isTakingPicture) {
        return;
      }
      setState(() => _isTakingPicture = true);
      final XFile? clickedImage = await _cameraController?.takePicture();
      if (clickedImage == null) {
        _startLiveFeed();
        return;
      }
      imagesPath.add(clickedImage.path);
      // If last step, stop image stream and complete
      if (_currentStepIndex == _steps.length - 1) {
        await _cameraController?.stopImageStream();
        _onDetectionCompleted();
      }
    } catch (e) {
      _startLiveFeed();
    } finally {
      if (_currentStepIndex != _steps.length - 1) {
        setState(() => _isTakingPicture = false);
      }
    }
  }

  void _onDetectionCompleted() {
    if (mounted) {
      Navigator.of(context).pop(imagesPath);
    }
  }

  // void _resetSteps() async {
  //   for (var p0 in _steps) {
  //     final int index = _steps.indexWhere(
  //       (p1) => p1.step == p0.step,
  //     );
  //     _steps[index] = _steps[index].copyWith(
  //       isCompleted: false,
  //     );
  //   }
  //   _customPaint = null;
  //   _didCloseEyes = false;
  //   if (_stepsKey.currentState?.currentIndex != 0) {
  //     _stepsKey.currentState?.reset();
  //   }
  //   if (mounted) {
  //     setState(() {});
  //   }
  // }

  void _resetSteps() async {
    for (var p0 in _steps) {
      final int index = _steps.indexWhere(
        (p1) => p1.step == p0.step,
      );
      _steps[index] = _steps[index].copyWith(
        isCompleted: false,
      );
    }
    _customPaint = null;
    _didCloseEyes = false;
    _currentStepIndex = 0;
    if (_stepsKey.currentState?.currentIndex != 0) {
      _stepsKey.currentState?.reset();
    }
    imagesPath.clear();
    if (mounted) {
      setState(() {});
    }
  }

  void _startProcessing() {
    if (!mounted) {
      return;
    }
    setState(
      () => _isProcessingStep = true,
    );
  }

  void _stopProcessing() {
    if (!mounted) {
      return;
    }
    setState(
      () => _isProcessingStep = false,
    );
  }

  void _detect({
    required Face face,
    required LivenessDetectionStep step,
  }) async {
    if (_isProcessingStep) {
      return;
    }
    switch (step) {
      case LivenessDetectionStep.blink:
        final LivenessThresholdBlink? blinkThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdBlink,
        ) as LivenessThresholdBlink?;

        final leftEyeProb = face.leftEyeOpenProbability ?? 1.0;
        final rightEyeProb = face.rightEyeOpenProbability ?? 1.0;
        // Define thresholds (using defaults if not configured)
        final thresholdLeftClosed = blinkThreshold?.leftEyeProbability ?? 0.25;
        final thresholdRightClosed =
            blinkThreshold?.rightEyeProbability ?? 0.25;
        const thresholdOpen = 0.85; // Threshold for eyes being open again

        // Log current state for debugging
        dev.log(
            'Blink Check - Left: ${leftEyeProb.toStringAsFixed(3)}, Right: ${rightEyeProb.toStringAsFixed(3)}, ClosedFlag: $_didCloseEyes',
            name: 'LivenessDetection');

        // Stage 1: Detect eyes closing if they haven't already closed
        if (!_didCloseEyes &&
            leftEyeProb < thresholdLeftClosed &&
            rightEyeProb < thresholdRightClosed) {
          dev.log('Eyes closed detected! Setting flag.',
              name: 'LivenessDetection');
          // Set the flag within setState to ensure UI updates if needed
          if (mounted) {
            setState(() => _didCloseEyes = true);
          }
        }
        // Stage 2: Detect eyes opening *after* they have closed
        else if (_didCloseEyes &&
            leftEyeProb > thresholdOpen &&
            rightEyeProb > thresholdOpen) {
          dev.log('Eyes reopened after closing - COMPLETE BLINK!',
              name: 'LivenessDetection');
          _startProcessing(); // Set processing flag
          _takePicture(_currentStepIndex + 1);
          // Reset flag BEFORE completing step to prevent potential race conditions
          if (mounted) {
            setState(() => _didCloseEyes = false);
          }
          await _completeStep(step: step); // Complete the blink step
          dev.log('Blink step completed', name: 'LivenessDetection');
        }
        break;

      case LivenessDetectionStep.smile:
        final LivenessThresholdSmile? smileThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdSmile,
        ) as LivenessThresholdSmile?;
        if ((face.smilingProbability ?? 0) >
            (smileThreshold?.probability ?? 0.75)) {
          _startProcessing();
          _takePicture(_currentStepIndex + 1);
          await _completeStep(step: step);
        }
        break;
      case LivenessDetectionStep.turnRight:
        final LivenessThresholdHead? headTurnThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdHead,
        ) as LivenessThresholdHead?;
        if ((face.headEulerAngleY ?? 0) <
            (headTurnThreshold?.rotationAngle ?? -25)) {
          _startProcessing();
          _takePicture(_currentStepIndex + 1);
          await _completeStep(step: step);
        }
        break;
      case LivenessDetectionStep.turnLeft:
        final LivenessThresholdHead? headTurnThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdHead,
        ) as LivenessThresholdHead?;
        if ((face.headEulerAngleY ?? 0) >
            (headTurnThreshold?.rotationAngle ?? 25)) {
          _startProcessing();
          _takePicture(_currentStepIndex + 1);
          await _completeStep(step: step);
        }
        break;
      case LivenessDetectionStep.lookUp:
        final LivenessThresholdHead? headTurnThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdHead,
        ) as LivenessThresholdHead?;
        if ((face.headEulerAngleX ?? 0) >
            (headTurnThreshold?.rotationAngle ?? 15)) {
          _startProcessing();
          _takePicture(_currentStepIndex + 1);
          await _completeStep(step: step);
        }
        break;
      case LivenessDetectionStep.lookDown:
        final LivenessThresholdHead? headTurnThreshold =
            LivenessDetectionFlutterPlugin.instance.thresholdConfig
                .firstWhereOrNull(
          (p0) => p0 is LivenessThresholdHead,
        ) as LivenessThresholdHead?;
        if ((face.headEulerAngleX ?? 0) <
            (headTurnThreshold?.rotationAngle ?? -15)) {
          _startProcessing();
          _takePicture(_currentStepIndex + 1);
          await _completeStep(step: step);
        }
        break;
    }
  }

  Widget _buildBody() {
    return Stack(
      children: [
        _isInfoStepCompleted
            ? _buildDetectionBody()
            : LivenessDetectionTutorialScreen(
                onStartTap: () {
                  if (mounted) {
                    setState(
                      () => _isInfoStepCompleted = true,
                    );
                  }
                  _startLiveFeed();
                },
              ),
      ],
    );
  }

  Widget _buildDetectionBody() {
    if (_cameraController == null ||
        _cameraController?.value.isInitialized == false) {
      return const Center(
        child: CircularProgressIndicator.adaptive(),
      );
    }
    final size = MediaQuery.of(context).size;
    var scale = size.aspectRatio * _cameraController!.value.aspectRatio;
    if (scale < 1) scale = 1 / scale;
    final Widget cameraView = CameraPreview(_cameraController!);
    return Stack(
      fit: StackFit.expand,
      children: [
        Center(
          child: cameraView,
        ),
        BackdropFilter(
          filter: ui.ImageFilter.blur(
            sigmaX: 5.0,
            sigmaY: 5.0,
          ),
          child: Container(
            color: Colors.transparent,
            width: double.infinity,
            height: double.infinity,
          ),
        ),
        Center(
          child: cameraView,
        ),
        if (_customPaint != null) _customPaint!,
        SelfieRegisterStepsOverlay(
          key: _stepsKey,
          steps: _steps,
          onCompleted: () {},
        ),
      ],
    );
  }
}
