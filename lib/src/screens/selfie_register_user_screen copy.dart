// import 'dart:async';
// import 'dart:ui' as ui;
// import 'dart:developer' as dev;
// import 'package:collection/collection.dart';
// import 'package:liveness_detection_flutter_plugin/index.dart';

// List<CameraDescription> availableCams = [];

// class SelfieRegisterUserScreen extends StatefulWidget {
//   final LivenessConfig config;
//   const SelfieRegisterUserScreen({super.key, required this.config});

//   @override
//   State<SelfieRegisterUserScreen> createState() =>
//       _SelfieRegisterUserScreenState();
// }

// class _SelfieRegisterUserScreenState extends State<SelfieRegisterUserScreen> {
//   late bool _isInfoStepCompleted;
//   late final List<LivenessDetectionStepItem> steps;
//   CameraController? _cameraController;
//   CustomPaint? _customPaint;
//   int _cameraIndex = 0;
//   bool _isBusy = false;
//   final GlobalKey<SelfieRegisterStepsOverlayState> _stepsKey =
//       GlobalKey<SelfieRegisterStepsOverlayState>();
//   bool _isProcessingStep = false;
//   bool _didCloseEyes = false;
//   bool _isTakingPicture = false;
//   Timer? _timerToDetectFace;
//   List<String> imagesPath = [];

//   late final List<LivenessDetectionStepItem> _steps;

//   @override
//   void initState() {
//     _preInitCallBack();
//     super.initState();
//     WidgetsBinding.instance.addPostFrameCallback(
//       (_) => _postFrameCallBack(),
//     );
//   }

//   @override
//   void dispose() {
//     _cameraController?.dispose();
//     _timerToDetectFace?.cancel();
//     _timerToDetectFace = null;
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: SafeArea(
//         child: _buildBody(),
//       ),
//     );
//   }

//   void _preInitCallBack() {
//     _steps = widget.config.steps;
//     _isInfoStepCompleted = !widget.config.startWithInfoScreen;
//     dev.log('Selfie Register: Initialized with ${_steps.length} steps');
//     dev.log(
//         'Selfie Register: Steps - ${_steps.map((s) => s.step.toString()).join(", ")}');
//   }

//   void _postFrameCallBack() async {
//     availableCams = await availableCameras();
//     if (availableCams.any(
//       (element) =>
//           element.lensDirection == CameraLensDirection.front &&
//           element.sensorOrientation == 90,
//     )) {
//       _cameraIndex = availableCams.indexOf(
//         availableCams.firstWhere((element) =>
//             element.lensDirection == CameraLensDirection.front &&
//             element.sensorOrientation == 90),
//       );
//     } else {
//       _cameraIndex = availableCams.indexOf(
//         availableCams.firstWhere(
//           (element) => element.lensDirection == CameraLensDirection.front,
//         ),
//       );
//     }
//     if (!widget.config.startWithInfoScreen) {
//       _startLiveFeed();
//     }
//   }

//   void _startLiveFeed() async {
//     dev.log('Selfie Register: Starting live camera feed');
//     final camera = availableCams[_cameraIndex];
//     dev.log(
//         'Selfie Register: Using camera with lens direction: ${camera.lensDirection}, orientation: ${camera.sensorOrientation}');

//     _cameraController = CameraController(
//       camera,
//       ResolutionPreset.high,
//       enableAudio: false,
//     );

//     try {
//       _cameraController?.initialize().then((_) {
//         if (!mounted) {
//           dev.log(
//               'Selfie Register: Widget not mounted after camera initialization');
//           return;
//         }
//         dev.log('Selfie Register: Camera initialized successfully');
//         _cameraController?.startImageStream(_processCameraImage);
//         setState(() {});
//         dev.log('Selfie Register: Started image stream');
//       });
//     } catch (e) {
//       dev.log('Selfie Register: Error initializing camera: $e');
//     }
//   }

//   // Future<void> _processCameraImage(CameraImage cameraImage) async {
//   //   final WriteBuffer allBytes = WriteBuffer();
//   //   for (final Plane plane in cameraImage.planes) {
//   //     allBytes.putUint8List(plane.bytes);
//   //   }
//   //   final bytes = allBytes.done().buffer.asUint8List();

//   //   final Size imageSize = Size(
//   //     cameraImage.width.toDouble(),
//   //     cameraImage.height.toDouble(),
//   //   );

//   //   final camera = availableCams[_cameraIndex];
//   //   final imageRotation = InputImageRotationValue.fromRawValue(
//   //     camera.sensorOrientation,
//   //   );
//   //   if (imageRotation == null) return;

//   //   final inputImageFormat = InputImageFormatValue.fromRawValue(
//   //     cameraImage.format.raw,
//   //   );
//   //   if (inputImageFormat == null) return;

//   //   // final planeData = cameraImage.planes.map(
//   //   //   (Plane plane) {
//   //   //     return InputImagePlaneMetadata(
//   //   //       bytesPerRow: plane.bytesPerRow,
//   //   //       height: plane.height,
//   //   //       width: plane.width,
//   //   //     );
//   //   //   },
//   //   // ).toList();

//   //   final inputImageData = InputImageMetadata(
//   //     size: imageSize,
//   //     rotation: imageRotation,
//   //     format: inputImageFormat,
//   //     bytesPerRow: cameraImage.planes[0].bytesPerRow,
//   //   );

//   //   final inputImage = InputImage.fromBytes(
//   //     bytes: bytes,
//   //     metadata: inputImageData,
//   //   );

//   //   _processImage(inputImage);
//   // }
//   Future<void> _processCameraImage(CameraImage cameraImage) async {
//     final WriteBuffer allBytes = WriteBuffer();
//     for (final Plane plane in cameraImage.planes) {
//       allBytes.putUint8List(plane.bytes);
//     }
//     final bytes = allBytes.done().buffer.asUint8List();

//     final Size imageSize = Size(
//       cameraImage.width.toDouble(),
//       cameraImage.height.toDouble(),
//     );

//     final camera = availableCams[_cameraIndex];
//     final imageRotation = InputImageRotationValue.fromRawValue(
//       camera.sensorOrientation,
//     );
//     if (imageRotation == null) return;

//     final inputImageFormat = InputImageFormatValue.fromRawValue(
//       cameraImage.format.raw,
//     );
//     if (inputImageFormat == null) return;

//     final inputImageData = InputImageMetadata(
//       size: imageSize,
//       rotation: imageRotation,
//       format: inputImageFormat,
//       bytesPerRow: cameraImage.planes.first.bytesPerRow,
//     );

//     final inputImage = InputImage.fromBytes(
//       bytes: bytes,
//       metadata: inputImageData,
//     );

//     _processImage(inputImage);
//   }

//   Future<void> _processImage(InputImage inputImage) async {
//     if (_isBusy) {
//       return;
//     }
//     _isBusy = true;

//     dev.log('Selfie Register: Processing image frame');
//     final faces =
//         await MachineLearningHelper.instance.processInputImage(inputImage);

//     dev.log('Selfie Register: Detected ${faces.length} faces');

//     if (inputImage.metadata?.size != null &&
//         inputImage.metadata?.rotation != null) {
//       if (faces.isEmpty) {
//         dev.log('Selfie Register: No faces detected, resetting steps');
//         _resetSteps();
//       } else {
//         dev.log(
//             'Selfie Register: Face detected, current step: ${_steps[_stepsKey.currentState?.currentIndex ?? 0].step}');
//         final firstFace = faces.first;
//         final imageSize = inputImage.metadata!.size;
//         final imageRotation = inputImage.metadata!.rotation;
//         dev.log(
//             'Selfie Register: Creating painter with image size ${imageSize.width}x${imageSize.height}, rotation: $imageRotation');
//         final painter = LivenessDetectionPainter(
//           firstFace,
//           imageSize,
//           imageRotation,
//         );
//         dev.log('Selfie Register: Creating CustomPaint with painter');
//         _customPaint = CustomPaint(
//           painter: painter,
//           size: Size(double.infinity, double.infinity), // Explicitly set size
//           child: Container(
//             color: Colors.transparent,
//             height: double.infinity,
//             width: double.infinity,
//           ),
//         );
//         dev.log('Selfie Register: CustomPaint created successfully');
//         // if (_isProcessingStep &&
//         //     _steps[_stepsKey.currentState?.currentIndex ?? 0].step ==
//         //         LivenessDetectionStep.blink) {
//         //   if (_didCloseEyes) {
//         //     if ((faces.first.leftEyeOpenProbability ?? 1.0) < 0.75 &&
//         //         (faces.first.rightEyeOpenProbability ?? 1.0) < 0.75) {
//         //       await _completeStep(
//         //         step: _steps[_stepsKey.currentState?.currentIndex ?? 0].step,
//         //       );
//         //     }
//         //   }
//         // }

//         _detect(
//           face: faces.first,
//           step: _steps[_stepsKey.currentState?.currentIndex ?? 0].step,
//         );
//       }
//     } else {
//       _resetSteps();
//     }
//     _isBusy = false;
//     if (mounted) {
//       setState(() {});
//     }
//   }

//   Future<void> _completeStep({
//     required LivenessDetectionStep step,
//   }) async {
//     dev.log('Selfie Register: Completing step: ${step.toString()}');

//     final int indexToUpdate = _steps.indexWhere(
//       (p0) => p0.step == step,
//     );

//     dev.log('Selfie Register: Updating step at index $indexToUpdate');
//     _steps[indexToUpdate] = _steps[indexToUpdate].copyWith(
//       isCompleted: true,
//     );

//     if (mounted) {
//       setState(() {});
//       dev.log('Selfie Register: State updated after step completion');
//     }

//     dev.log('Selfie Register: Moving to next step');
//     await _stepsKey.currentState?.nextPage();

//     _stopProcessing();
//     dev.log('Selfie Register: Processing stopped for current step');
//   }

//   void _takePicture(int pictureNumber) async {
//     dev.log('Selfie Register: Attempting to take picture #$pictureNumber');
//     try {
//       if (_cameraController == null) {
//         dev.log(
//             'Selfie Register: Cannot take picture - camera controller is null');
//         return;
//       }
//       if (_isTakingPicture) {
//         dev.log(
//             'Selfie Register: Already taking picture, ignoring duplicate request');
//         return;
//       }

//       dev.log('Selfie Register: Setting taking picture flag');
//       setState(() => _isTakingPicture = true);

//       dev.log('Selfie Register: Taking picture #$pictureNumber');
//       final XFile? clickedImage = await _cameraController?.takePicture();

//       if (clickedImage == null) {
//         dev.log('Selfie Register: Failed to take picture, restarting feed');
//         _startLiveFeed();
//         return;
//       }

//       dev.log(
//           'Selfie Register: Picture #$pictureNumber taken successfully: ${clickedImage.path}');
//       imagesPath.add(clickedImage.path);
//       dev.log('Selfie Register: Total pictures taken: ${imagesPath.length}');

//       if (pictureNumber == 5) {
//         dev.log('Selfie Register: Final picture taken, stopping image stream');
//         await _cameraController?.stopImageStream();
//         _onDetectionCompleted();
//       }
//     } catch (e) {
//       dev.log('Selfie Register: Error taking picture: $e');
//       _startLiveFeed();
//     } finally {
//       if (pictureNumber != 5) {
//         dev.log('Selfie Register: Resetting taking picture flag');
//         setState(() => _isTakingPicture = false);
//       }
//     }
//   }

//   void _onDetectionCompleted() {
//     dev.log(
//         'Selfie Register: Detection completed with ${imagesPath.length} images');

//     if (imagesPath.isEmpty) {
//       dev.log(
//           'Selfie Register: Warning - No images captured before completion');
//     } else {
//       dev.log('Selfie Register: Images captured:');
//       for (int i = 0; i < imagesPath.length; i++) {
//         dev.log('Selfie Register:   Image ${i + 1}: ${imagesPath[i]}');
//       }
//     }

//     if (mounted) {
//       dev.log(
//           'Selfie Register: Returning to calling screen with captured images');
//       Navigator.of(context).pop(imagesPath);
//     } else {
//       dev.log('Selfie Register: Cannot return results - widget not mounted');
//     }
//   }

//   // void _resetSteps() async {
//   //   for (var p0 in _steps) {
//   //     final int index = _steps.indexWhere(
//   //       (p1) => p1.step == p0.step,
//   //     );
//   //     _steps[index] = _steps[index].copyWith(
//   //       isCompleted: false,
//   //     );
//   //   }
//   //   _customPaint = null;
//   //   _didCloseEyes = false;
//   //   if (_stepsKey.currentState?.currentIndex != 0) {
//   //     _stepsKey.currentState?.reset();
//   //   }
//   //   if (mounted) {
//   //     setState(() {});
//   //   }
//   // }

//   void _resetSteps() async {
//     dev.log('Selfie Register: Resetting all steps');

//     for (var p0 in _steps) {
//       final int index = _steps.indexWhere(
//         (p1) => p1.step == p0.step,
//       );
//       _steps[index] = _steps[index].copyWith(
//         isCompleted: false,
//       );
//     }

//     dev.log('Selfie Register: Cleared custom paint and flags');
//     _customPaint = null;
//     _didCloseEyes = false;

//     if (_stepsKey.currentState?.currentIndex != 0) {
//       dev.log('Selfie Register: Resetting to first step');
//       _stepsKey.currentState?.reset();
//     }

//     dev.log(
//         'Selfie Register: Clearing image paths, current count: ${imagesPath.length}');
//     imagesPath.clear();

//     if (mounted) {
//       setState(() {});
//       dev.log('Selfie Register: State updated after reset');
//     }
//   }

//   void _startProcessing() {
//     if (!mounted) {
//       dev.log('Selfie Register: Cannot start processing - widget not mounted');
//       return;
//     }
//     dev.log('Selfie Register: Starting processing for current step');
//     setState(
//       () => _isProcessingStep = true,
//     );
//   }

//   void _stopProcessing() {
//     if (!mounted) {
//       dev.log('Selfie Register: Cannot stop processing - widget not mounted');
//       return;
//     }
//     dev.log('Selfie Register: Stopping processing for current step');
//     setState(
//       () => _isProcessingStep = false,
//     );
//   }

//   void _detect({
//     required Face face,
//     required LivenessDetectionStep step,
//   }) async {
//     if (_isProcessingStep) {
//       return;
//     }
//     switch (step) {
//       case LivenessDetectionStep.blink:
//         final LivenessThresholdBlink? blinkThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdBlink,
//         ) as LivenessThresholdBlink?;

//         final leftEyeProb = face.leftEyeOpenProbability ?? 1.0;
//         final rightEyeProb = face.rightEyeOpenProbability ?? 1.0;
//         final thresholdLeft = blinkThreshold?.leftEyeProbability ?? 0.25;
//         final thresholdRight = blinkThreshold?.rightEyeProbability ?? 0.25;

//         dev.log(
//             'Selfie Register: Blink detection - Left eye: $leftEyeProb, Right eye: $rightEyeProb');
//         dev.log(
//             'Selfie Register: Blink thresholds - Left: $thresholdLeft, Right: $thresholdRight');
//         dev.log('Selfie Register: Eyes closed previously: $_didCloseEyes');

//         // First, check if eyes are closed
//         if (leftEyeProb < thresholdLeft && rightEyeProb < thresholdRight) {
//           dev.log('Selfie Register: Eyes closed detected!');
//           // If eyes are closed, set the flag to true
//           if (mounted) {
//             setState(() => _didCloseEyes = true);
//           }
//           dev.log('Selfie Register: Set _didCloseEyes flag to true');
//         } else if (_didCloseEyes && leftEyeProb > 0.8 && rightEyeProb > 0.8) {
//           // After the flag is set, check if eyes are open again to complete the blink
//           dev.log(
//               'Selfie Register: Eyes reopened after closing - COMPLETE BLINK!');
//           if (mounted) {
//             setState(() => _didCloseEyes = false); // Reset the flag
//           }
//           _startProcessing();
//           _takePicture(1); // Take picture for blink step
//           await _completeStep(step: step);
//           dev.log('Selfie Register: Blink step completed');
//         }
//         break;
//       case LivenessDetectionStep.smile:
//         final LivenessThresholdSmile? smileThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdSmile,
//         ) as LivenessThresholdSmile?;
//         if ((face.smilingProbability ?? 0) >
//             (smileThreshold?.probability ?? 0.75)) {
//           _startProcessing();
//           _takePicture(1);
//           await _completeStep(step: step);
//         }
//         break;
//       case LivenessDetectionStep.turnRight:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;

//         final headAngleY = face.headEulerAngleY ?? 0;
//         final threshold = headTurnThreshold?.rotationAngle ?? -25;
//         dev.log(
//             'Selfie Register: Turn Right - Head Y angle: $headAngleY, Threshold: $threshold');

//         if (headAngleY < threshold) {
//           dev.log('Selfie Register: Turn Right detected successfully');
//           _startProcessing();
//           _takePicture(2);
//           await _completeStep(step: step);
//         }
//         break;
//       case LivenessDetectionStep.turnLeft:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         if ((face.headEulerAngleY ?? 0) >
//             (headTurnThreshold?.rotationAngle ?? 25)) {
//           _startProcessing();
//           _takePicture(3);
//           await _completeStep(step: step);
//         }
//         break;
//       case LivenessDetectionStep.lookUp:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         if ((face.headEulerAngleX ?? 0) >
//             (headTurnThreshold?.rotationAngle ?? 15)) {
//           _startProcessing();
//           _takePicture(4);
//           await _completeStep(step: step);
//         }
//         break;
//       case LivenessDetectionStep.lookDown:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         if ((face.headEulerAngleX ?? 0) <
//             (headTurnThreshold?.rotationAngle ?? -15)) {
//           _startProcessing();
//           _takePicture(5);
//           await _completeStep(step: step);
//         }
//         break;
//     }
//   }

//   Widget _buildBody() {
//     return Stack(
//       children: [
//         _isInfoStepCompleted
//             ? _buildDetectionBody()
//             : LivenessDetectionTutorialScreen(
//                 onStartTap: () {
//                   if (mounted) {
//                     setState(
//                       () => _isInfoStepCompleted = true,
//                     );
//                   }
//                   _startLiveFeed();
//                 },
//               ),
//       ],
//     );
//   }

//   Widget _buildDetectionBody() {
//     if (_cameraController == null ||
//         _cameraController?.value.isInitialized == false) {
//       return const Center(
//         child: CircularProgressIndicator.adaptive(),
//       );
//     }
//     final size = MediaQuery.of(context).size;
//     var scale = size.aspectRatio * _cameraController!.value.aspectRatio;
//     if (scale < 1) scale = 1 / scale;
//     final Widget cameraView = CameraPreview(_cameraController!);
//     return Stack(
//       fit: StackFit.expand,
//       children: [
//         Center(
//           child: cameraView,
//         ),
//         BackdropFilter(
//           filter: ui.ImageFilter.blur(
//             sigmaX: 5.0,
//             sigmaY: 5.0,
//           ),
//           child: Container(
//             color: Colors.transparent,
//             width: double.infinity,
//             height: double.infinity,
//           ),
//         ),
//         Center(
//           child: cameraView,
//         ),
//         if (_customPaint != null) _customPaint!,
//         SelfieRegisterStepsOverlay(
//           key: _stepsKey,
//           steps: _steps,
//           onCompleted: () {},
//         ),
//       ],
//     );
//   }
// }
