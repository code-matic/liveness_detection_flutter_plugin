// import 'dart:async';
// import 'dart:ui' as ui;
// import 'dart:developer' as dev;
// import 'package:collection/collection.dart';
// import 'package:liveness_detection_flutter_plugin/index.dart';

// List<CameraDescription> availableCams = [];

// class LivenessDetectionScreen extends StatefulWidget {
//   final LivenessConfig config;
//   const LivenessDetectionScreen({super.key, required this.config});

//   @override
//   State<LivenessDetectionScreen> createState() =>
//       _LivenessDetectionScreenState();
// }

// class _LivenessDetectionScreenState extends State<LivenessDetectionScreen> {
//   late bool _isInfoStepCompleted;
//   late final List<LivenessDetectionStepItem> steps;
//   CameraController? _cameraController;
//   CustomPaint? _customPaint;
//   int _cameraIndex = 0;
//   int _currentStepIndex = 0;
//   bool _isBusy = false;
//   final GlobalKey<LivenessDetectionStepOverlayState> _stepsKey =
//       GlobalKey<LivenessDetectionStepOverlayState>();
//   bool _isProcessingStep = false;
//   bool _didCloseEyes = false;
//   bool _isTakingPicture = false;
//   Timer? _timerToDetectFace;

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
//     _timerToDetectFace?.cancel();
//     _timerToDetectFace = null;
//     _cameraController?.dispose();
//     super.dispose();
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       body: SafeArea(
//         minimum: const EdgeInsets.all(10),
//         child: _buildBody(),
//       ),
//     );
//   }

//   void _preInitCallBack() {
//     _steps = widget.config.steps;
//     _isInfoStepCompleted = !widget.config.startWithInfoScreen;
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
//     final camera = availableCams[_cameraIndex];
//     _cameraController = CameraController(
//       camera,
//       ResolutionPreset.high,
//       enableAudio: false,
//     );
//     _cameraController?.initialize().then((_) {
//       if (!mounted) {
//         return;
//       }
//       _cameraController?.startImageStream(_processCameraImage);
//       setState(() {});
//     });
//     _startFaceDetectionTimer();
//   }

//   void _startFaceDetectionTimer() {
//     // Create a Timer that runs for 45 seconds and calls _onDetectionCompleted after that.
//     _timerToDetectFace = Timer(const Duration(seconds: 45), () {
//       _onDetectionCompleted(imgToReturn: null); // Pass null or "" as needed.
//     });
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

//   //   final planeData = cameraImage.planes.map(
//   //     (Plane plane) {
//   //       return InputImagePlaneMetadata(
//   //         bytesPerRow: plane.bytesPerRow,
//   //         height: plane.height,
//   //         width: plane.width,
//   //       );
//   //     },
//   //   ).toList();

//   //   final inputImageData = InputImageData(
//   //     size: imageSize,
//   //     imageRotation: imageRotation,
//   //     inputImageFormat: inputImageFormat,
//   //     planeData: planeData,
//   //   );

//   //   final inputImage = InputImage.fromBytes(
//   //     bytes: bytes,
//   //     inputImageData: inputImageData,
//   //   );

//   //   _processImage(inputImage);
//   // }

//   // Future<void> _processImage(InputImage inputImage) async {
//   //   if (_isBusy) {
//   //     return;
//   //   }
//   //   _isBusy = true;
//   //   final faces =
//   //       await MachineLearningHelper.instance.processInputImage(inputImage);

//   //   if (inputImage.inputImageData?.size != null &&
//   //       inputImage.inputImageData?.imageRotation != null) {
//   //     if (faces.isEmpty) {
//   //       _resetSteps();
//   //     } else {
//   //       final firstFace = faces.first;
//   //       final painter = LivenessDetectionPainter(
//   //         firstFace,
//   //         inputImage.inputImageData!.size,
//   //         inputImage.inputImageData!.imageRotation,
//   //       );
//   //       _customPaint = CustomPaint(
//   //         painter: painter,
//   //         child: Container(
//   //           color: Colors.transparent,
//   //           height: double.infinity,
//   //           width: double.infinity,
//   //         ),
//   //       );
//   //       if (_isProcessingStep &&
//   //           _steps[_stepsKey.currentState?.currentIndex ?? 0].step ==
//   //               LivenessDetectionStep.blink) {
//   //         if (_didCloseEyes) {
//   //           if ((faces.first.leftEyeOpenProbability ?? 1.0) < 0.75 &&
//   //               (faces.first.rightEyeOpenProbability ?? 1.0) < 0.75) {
//   //             await _completeStep(
//   //               step: _steps[_stepsKey.currentState?.currentIndex ?? 0].step,
//   //             );
//   //           }
//   //         }
//   //       }
//   //       _detect(
//   //         face: faces.first,
//   //         step: _steps[_stepsKey.currentState?.currentIndex ?? 0].step,
//   //       );
//   //     }
//   //   } else {
//   //     _resetSteps();
//   //   }
//   //   _isBusy = false;
//   //   if (mounted) {
//   //     setState(() {});
//   //   }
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

//     // Corrected code
// // Determine the correct format, defaulting to nv21 for Android
//     final InputImageFormat finalFormat;
//     if (defaultTargetPlatform == TargetPlatform.android) {
//       // On Android, assume nv21 if the format is yuv_420_888 (raw value 35) or nv21 (raw value 17)
//       // You might need to adjust this based on cameraImage.format.raw logs if needed
//       if (cameraImage.format.raw == 35 || cameraImage.format.raw == 17) {
//         finalFormat = InputImageFormat.nv21;
//         print("Android detected, using InputImageFormat.nv21");
//       } else {
//         // If it's not a known YUV format, fallback or log error
//         print(
//             "Warning: Unexpected Android camera format raw value: ${cameraImage.format.raw}. Using originally detected format.");
//         finalFormat = inputImageFormat; // Fallback to originally detected
//       }
//     } else {
//       // On other platforms (iOS), use the detected format
//       finalFormat = inputImageFormat;
//       print("iOS or other platform detected, using format: $finalFormat");
//     }

//     final inputImageData = InputImageMetadata(
//       size: imageSize,
//       rotation: imageRotation,
//       format: finalFormat, // Use the determined format
//       bytesPerRow: cameraImage.planes.first.bytesPerRow,
//     );

//     // final inputImageData = InputImageMetadata(
//     //   size: imageSize,
//     //   rotation: imageRotation,
//     //   format: inputImageFormat,
//     //   bytesPerRow: cameraImage.planes.first.bytesPerRow,
//     // );

//     final inputImage = InputImage.fromBytes(
//       bytes: bytes,
//       metadata: inputImageData,
//     );

//     _processImage(inputImage);
//   }

//   Future<void> _processImage(InputImage inputImage) async {
//     // Prevent processing if already busy
//     if (_isBusy) {
//       return;
//     }
//     _isBusy = true; // Set busy flag

//     // Log start of processing
//     dev.log('Liveness Detection: Processing image frame',
//         name: 'LivenessDetection');

//     // Perform face detection
//     final faces =
//         await MachineLearningHelper.instance.processInputImage(inputImage);

//     // Log number of faces detected
//     dev.log('Liveness Detection: Detected ${faces.length} faces',
//         name: 'LivenessDetection');

//     // Check if component is still mounted and metadata is valid
//     if (mounted &&
//         inputImage.metadata?.size != null &&
//         inputImage.metadata?.rotation != null) {
//       // Handle case where no faces are detected
//       if (faces.isEmpty) {
//         dev.log('Liveness Detection: No faces detected, resetting steps',
//             name: 'LivenessDetection');
//         // Clear the overlay painter if no face is present
//         _customPaint = null;
//         // Consider if resetting all steps immediately is the desired behavior
//         // _resetSteps(); // You might want to delay this or handle transient face loss differently
//       }
//       // Handle case where faces ARE detected
//       else {
//         final firstFace = faces.first;
//         final imageSize = inputImage.metadata!.size;
//         final imageRotation = inputImage.metadata!.rotation;

//         // Log painter creation details
//         dev.log(
//             'Liveness Detection: Creating painter with image size ${imageSize.width}x${imageSize.height}, rotation: $imageRotation',
//             name: 'LivenessDetection');

//         // Create the painter for the face overlay
//         final painter = LivenessDetectionPainter(
//           firstFace,
//           imageSize,
//           imageRotation,
//         );
//         _customPaint = CustomPaint(
//           painter: painter,
//           size: Size(double.infinity,
//               double.infinity), // Ensure CustomPaint tries to fill space
//         );
//         dev.log('Liveness Detection: CustomPaint created successfully',
//             name: 'LivenessDetection');

//         // --- Use the internal state index to determine the current step ---
//         if (_currentStepIndex < _steps.length) {
//           // Check if index is within bounds
//           final currentStepToProcess = _steps[_currentStepIndex].step;
//           dev.log(
//               'Face detected, processing step index: $_currentStepIndex ($currentStepToProcess)',
//               name: 'LivenessDetection');
//           // Call the detection logic for the current step
//           _detect(
//             face: firstFace,
//             step: currentStepToProcess, // Use step from internal index
//           );
//         } else {
//           // This case should ideally not happen if completion logic is correct
//           dev.log(
//               'All steps seem complete according to index, but received another frame?',
//               name: 'LivenessDetection');
//         }
//         // --- End change ---
//       }
//     } else if (mounted) {
//       // If metadata is invalid or component unmounted during async gap
//       dev.log(
//           'Liveness Detection: Metadata invalid or widget unmounted, resetting.',
//           name: 'LivenessDetection');
//       _resetSteps();
//     }

//     // Ensure UI reflects changes (like the painter updating)
//     if (mounted) {
//       setState(() {});
//     }

//     // Release busy flag
//     _isBusy = false;
//   }

// // Make sure you have also updated _completeStep and _resetSteps
// // as described previously to manage _currentStepIndex.
//   // Future<void> _completeStep({
//   //   required LivenessDetectionStep step,
//   // }) async {
//   //   final int indexToUpdate = _steps.indexWhere(
//   //     (p0) => p0.step == step,
//   //   );

//   //   _steps[indexToUpdate] = _steps[indexToUpdate].copyWith(
//   //     isCompleted: true,
//   //   );
//   //   if (mounted) {
//   //     setState(() {});
//   //   }
//   //   await _stepsKey.currentState?.nextPage();
//   //   _stopProcessing();
//   // }

//   Future<void> _completeStep({required LivenessDetectionStep step}) async {
//     final int indexToUpdate = _steps.indexWhere((p0) => p0.step == step);
//     if (indexToUpdate == -1) {
//       dev.log('Error: Could not find step $step to complete.',
//           name: 'LivenessDetection');
//       _stopProcessing();
//       return;
//     }
//     _steps[indexToUpdate] = _steps[indexToUpdate].copyWith(isCompleted: true);
//     _didCloseEyes = false; // Reset blink flag always

//     // Store the next index BEFORE potentially unmounting/rebuilding
//     final nextIndex = _currentStepIndex + 1;

//     if (mounted)
//       setState(() {}); // Update UI to show completed state (optional)

//     // Advance the visual overlay
//     await _stepsKey.currentState?.nextPage();

//     // NOW, update the internal state index if the overlay advanced successfully
//     // and we haven't reached the end
//     if (mounted && nextIndex < _steps.length) {
//       setState(() {
//         _currentStepIndex = nextIndex;
//       });
//       dev.log(
//           'Internal step index updated to: $_currentStepIndex (${_steps[_currentStepIndex].step})',
//           name: 'LivenessDetection');
//     } else if (nextIndex >= _steps.length) {
//       dev.log('All steps completed, overlay should trigger final action.',
//           name: 'LivenessDetection');
//     }

//     _stopProcessing(); // Stop processing flag for the *completed* step
//   }

//   void _takePicture() async {
//     try {
//       if (_cameraController == null) return;
//       if (_isTakingPicture) {
//         return;
//       }
//       setState(
//         () => _isTakingPicture = true,
//       );
//       await _cameraController?.stopImageStream();
//       final XFile? clickedImage = await _cameraController?.takePicture();
//       if (clickedImage == null) {
//         _startLiveFeed();
//         return;
//       }
//       _onDetectionCompleted(imgToReturn: clickedImage);
//     } catch (e) {
//       _startLiveFeed();
//     }
//   }

//   void _onDetectionCompleted({
//     XFile? imgToReturn,
//   }) {
//     final String? imgPath = imgToReturn?.path;
//     Navigator.of(context).pop(imgPath);
//   }

//   void _resetSteps() async {
//     if (!mounted) return;
//     for (var p0 in _steps) {
//       final int index = _steps.indexWhere(
//         (p1) => p1.step == p0.step,
//       );
//       _steps[index] = _steps[index].copyWith(
//         isCompleted: false,
//       );
//     }
//     _customPaint = null;
//     _didCloseEyes = false;
//     _currentStepIndex = 0; // Add this line
//     if (_stepsKey.currentState?.currentIndex != 0) {
//       _stepsKey.currentState?.reset();
//     }
//     setState(() {});
//   }

//   void _startProcessing() {
//     if (!mounted) {
//       return;
//     }
//     setState(
//       () => _isProcessingStep = true,
//     );
//   }

//   void _stopProcessing() {
//     if (!mounted) {
//       return;
//     }
//     setState(
//       () => _isProcessingStep = false,
//     );
//   }

//   // void _detect({
//   //   required Face face,
//   //   required LivenessDetectionStep step,
//   // }) async {
//   //   if (_isProcessingStep) {
//   //     return;
//   //   }
//   //   switch (step) {
//   //     case LivenessDetectionStep.blink:
//   //       final LivenessThresholdBlink? blinkThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdBlink,
//   //       ) as LivenessThresholdBlink?;
//   //       if ((face.leftEyeOpenProbability ?? 1.0) <
//   //               (blinkThreshold?.leftEyeProbability ?? 0.25) &&
//   //           (face.rightEyeOpenProbability ?? 1.0) <
//   //               (blinkThreshold?.rightEyeProbability ?? 0.25)) {
//   //         _startProcessing();
//   //         if (mounted) {
//   //           setState(
//   //             () => _didCloseEyes = true,
//   //           );
//   //         }
//   //       }
//   //       break;
//   //     case LivenessDetectionStep.turnRight:
//   //       final LivenessThresholdHead? headTurnThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdHead,
//   //       ) as LivenessThresholdHead?;
//   //       if ((face.headEulerAngleY ?? 0) <
//   //           (headTurnThreshold?.rotationAngle ?? -30)) {
//   //         _startProcessing();
//   //         await _completeStep(step: step);
//   //       }
//   //       break;
//   //     case LivenessDetectionStep.turnLeft:
//   //       final LivenessThresholdHead? headTurnThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdHead,
//   //       ) as LivenessThresholdHead?;
//   //       if ((face.headEulerAngleY ?? 0) >
//   //           (headTurnThreshold?.rotationAngle ?? 30)) {
//   //         _startProcessing();
//   //         await _completeStep(step: step);
//   //       }
//   //       break;
//   //     case LivenessDetectionStep.lookUp:
//   //       final LivenessThresholdHead? headTurnThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdHead,
//   //       ) as LivenessThresholdHead?;
//   //       if ((face.headEulerAngleX ?? 0) >
//   //           (headTurnThreshold?.rotationAngle ?? 20)) {
//   //         _startProcessing();
//   //         await _completeStep(step: step);
//   //       }
//   //       break;
//   //     case LivenessDetectionStep.lookDown:
//   //       final LivenessThresholdHead? headTurnThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdHead,
//   //       ) as LivenessThresholdHead?;
//   //       if ((face.headEulerAngleX ?? 0) <
//   //           (headTurnThreshold?.rotationAngle ?? -20)) {
//   //         _startProcessing();
//   //         await _completeStep(step: step);
//   //       }
//   //       break;
//   //     case LivenessDetectionStep.smile:
//   //       final LivenessThresholdSmile? smileThreshold =
//   //           LivenessDetectionFlutterPlugin.instance.thresholdConfig
//   //               .firstWhereOrNull(
//   //         (p0) => p0 is LivenessThresholdSmile,
//   //       ) as LivenessThresholdSmile?;
//   //       if ((face.smilingProbability ?? 0) >
//   //           (smileThreshold?.probability ?? 0.75)) {
//   //         _startProcessing();
//   //         await _completeStep(step: step);
//   //       }
//   //       break;
//   //   }
//   // }

//   void _detect({
//     required Face face,
//     required LivenessDetectionStep step,
//   }) async {
//     if (_isProcessingStep) {
//       return; // Don't process if already busy with a step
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
//         // Define thresholds (using defaults if not configured)
//         final thresholdLeftClosed = blinkThreshold?.leftEyeProbability ?? 0.25;
//         final thresholdRightClosed =
//             blinkThreshold?.rightEyeProbability ?? 0.25;
//         const thresholdOpen = 0.85; // Threshold for eyes being open again

//         // Log current state for debugging
//         dev.log(
//             'Blink Check - Left: ${leftEyeProb.toStringAsFixed(3)}, Right: ${rightEyeProb.toStringAsFixed(3)}, ClosedFlag: $_didCloseEyes',
//             name: 'LivenessDetection');

//         // Stage 1: Detect eyes closing if they haven't already closed
//         if (!_didCloseEyes &&
//             leftEyeProb < thresholdLeftClosed &&
//             rightEyeProb < thresholdRightClosed) {
//           dev.log('Eyes closed detected! Setting flag.',
//               name: 'LivenessDetection');
//           // Set the flag within setState to ensure UI updates if needed
//           if (mounted) {
//             setState(() => _didCloseEyes = true);
//           }
//         }
//         // Stage 2: Detect eyes opening *after* they have closed
//         else if (_didCloseEyes &&
//             leftEyeProb > thresholdOpen &&
//             rightEyeProb > thresholdOpen) {
//           dev.log('Eyes reopened after closing - COMPLETE BLINK!',
//               name: 'LivenessDetection');
//           _startProcessing(); // Set processing flag
//           // Reset flag BEFORE completing step to prevent potential race conditions
//           if (mounted) {
//             setState(() => _didCloseEyes = false);
//           }
//           await _completeStep(step: step); // Complete the blink step
//           dev.log('Blink step completed', name: 'LivenessDetection');
//         }
//         break; // End of Blink case

//       case LivenessDetectionStep.smile:
//         final LivenessThresholdSmile? smileThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdSmile,
//         ) as LivenessThresholdSmile?;
//         final smileProb = face.smilingProbability ?? 0.0;
//         final smileThresholdProb = smileThreshold?.probability ?? 0.75;
//         dev.log(
//             'Smile Check - Prob: ${smileProb.toStringAsFixed(3)}, Threshold: $smileThresholdProb',
//             name: 'LivenessDetection');
//         if (smileProb > smileThresholdProb) {
//           dev.log('Smile detected successfully!', name: 'LivenessDetection');
//           _startProcessing();
//           await _completeStep(step: step);
//         }
//         break; // End of Smile case

//       case LivenessDetectionStep.turnRight:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         final headAngleY = face.headEulerAngleY ?? 0;
//         final threshold = headTurnThreshold?.rotationAngle ?? -30;
//         dev.log(
//             'Turn Right Check - Head Y: ${headAngleY.toStringAsFixed(1)}, Threshold: $threshold',
//             name: 'LivenessDetection');
//         if (headAngleY < threshold) {
//           dev.log('Turn Right detected successfully',
//               name: 'LivenessDetection');
//           _startProcessing();
//           await _completeStep(step: step);
//         }
//         break; // End of TurnRight case

//       case LivenessDetectionStep.turnLeft:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         final headAngleY = face.headEulerAngleY ?? 0;
//         final threshold = headTurnThreshold?.rotationAngle ?? 30;
//         dev.log(
//             'Turn Left Check - Head Y: ${headAngleY.toStringAsFixed(1)}, Threshold: $threshold',
//             name: 'LivenessDetection');
//         if (headAngleY > threshold) {
//           dev.log('Turn Left detected successfully', name: 'LivenessDetection');
//           _startProcessing();
//           await _completeStep(step: step);
//         }
//         break; // End of TurnLeft case

//       case LivenessDetectionStep.lookUp:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         final headAngleX = face.headEulerAngleX ?? 0;
//         final threshold = headTurnThreshold?.rotationAngle ?? 20;
//         dev.log(
//             'Look Up Check - Head X: ${headAngleX.toStringAsFixed(1)}, Threshold: $threshold',
//             name: 'LivenessDetection');
//         if (headAngleX > threshold) {
//           dev.log('Look Up detected successfully', name: 'LivenessDetection');
//           _startProcessing();
//           await _completeStep(step: step);
//         }
//         break; // End of LookUp case

//       case LivenessDetectionStep.lookDown:
//         final LivenessThresholdHead? headTurnThreshold =
//             LivenessDetectionFlutterPlugin.instance.thresholdConfig
//                 .firstWhereOrNull(
//           (p0) => p0 is LivenessThresholdHead,
//         ) as LivenessThresholdHead?;
//         final headAngleX = face.headEulerAngleX ?? 0;
//         final threshold = headTurnThreshold?.rotationAngle ?? -20;
//         dev.log(
//             'Look Down Check - Head X: ${headAngleX.toStringAsFixed(1)}, Threshold: $threshold',
//             name: 'LivenessDetection');
//         if (headAngleX < threshold) {
//           dev.log('Look Down detected successfully', name: 'LivenessDetection');
//           _startProcessing();
//           await _completeStep(step: step);
//         }
//         break; // End of LookDown case

//       default:
//         dev.log('No action defined or unknown step: $step',
//             name: 'LivenessDetection');
//         break; // Handle unknown or unimplemented steps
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
//         Align(
//           alignment: Alignment.topRight,
//           child: Padding(
//             padding: const EdgeInsets.only(
//               right: 10,
//               top: 10,
//             ),
//             child: CircleAvatar(
//               radius: 20,
//               backgroundColor: Colors.black,
//               child: IconButton(
//                 onPressed: () => _onDetectionCompleted(
//                   imgToReturn: null,
//                 ),
//                 icon: const Icon(
//                   Icons.close_rounded,
//                   size: 20,
//                   color: Colors.white,
//                 ),
//               ),
//             ),
//           ),
//         ),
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
//         LivenessDetectionStepOverlay(
//           key: _stepsKey,
//           steps: _steps,
//           onCompleted: () => Future.delayed(
//             const Duration(milliseconds: 500),
//             () => _takePicture(),
//           ),
//         ),
//       ],
//     );
//   }
// }
