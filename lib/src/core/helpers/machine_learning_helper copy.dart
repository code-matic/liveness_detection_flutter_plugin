import 'package:liveness_detection_flutter_plugin/index.dart';

import 'dart:developer' as developer;

class MachineLearningHelper {
  MachineLearningHelper._privateConstructor();
  static final MachineLearningHelper instance =
      MachineLearningHelper._privateConstructor();

  final FaceDetector faceDetector = FaceDetector(
    options: FaceDetectorOptions(
      enableContours: true,
      enableClassification: true,
      enableLandmarks: true,
      enableTracking: true,
      performanceMode: FaceDetectorMode.accurate,
    ),
  );

  Future<List<Face>> processInputImage(InputImage imgFile) async {
    for (var i = 0; i < 3; i++) {
      developer.log('Liveness Detection: Starting face detection',
          name:
              'MachineLearningHelper ${imgFile.metadata?.format ?? 'unknown format'}');

      developer.log('Liveness Detection: Processing image, attempt ${i + 1}',
          name:
              'MachineLearningHelper ${imgFile.metadata?.size ?? 'unknown format'}');
      try {
        final List<Face> faces = await faceDetector.processImage(
          imgFile,
        );
        developer.log('Liveness Detection: Faces detected: ${faces.length}',
            name: 'MachineLearningHelper');
        if (faces.isNotEmpty) {
          developer.log('Liveness Detection: Returning detected faces',
              name: 'MachineLearningHelper');
          return faces;
        }
      } on Exception catch (e) {
        developer.log('Liveness Detection: Error during face detection: $e',
            name: 'MachineLearningHelper');
        return [];
      }
    }
    developer.log('Liveness Detection: No faces detected after 3 attempts',
        name: 'MachineLearningHelper');
    return [];
  }
}
