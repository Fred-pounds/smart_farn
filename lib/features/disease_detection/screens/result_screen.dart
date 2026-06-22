import 'dart:io';

import 'package:flutter/material.dart';
import '../../../core/widgets/animated_reveal.dart';
import '../../../core/widgets/app_background.dart';
import '../../../core/widgets/section_header.dart';
import '../models/disease_detection_result.dart';
import '../services/disease_detection_service.dart';
import '../widgets/disease_result_card.dart';

class DiseaseResultScreen extends StatefulWidget {
  final File imageFile;

  const DiseaseResultScreen({super.key, required this.imageFile});

  @override
  State<DiseaseResultScreen> createState() => _DiseaseResultScreenState();
}

class _DiseaseResultScreenState extends State<DiseaseResultScreen> {
  late Future<DiseaseDetectionResult> _resultFuture;

  @override
  void initState() {
    super.initState();
    _resultFuture = DiseaseDetectionService().detectDisease(widget.imageFile);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Diagnosis Result')),
      backgroundColor: Colors.transparent,
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AnimatedReveal(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.file(
                    widget.imageFile,
                    height: 200,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
              ),
              const SizedBox(height: 20),
              const AnimatedReveal(
                delay: Duration(milliseconds: 100),
                child: SectionHeader(title: 'Diagnosis Summary'),
              ),
              const SizedBox(height: 12),
              FutureBuilder<DiseaseDetectionResult>(
                future: _resultFuture,
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Padding(
                      padding: EdgeInsets.symmetric(vertical: 24),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }

                  if (snapshot.hasError || !snapshot.hasData) {
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 8),
                      child: DiseaseResultCard(
                        title: 'Detection Error',
                        content:
                            snapshot.error?.toString() ??
                            'Could not analyze the image. Try another photo.',
                      ),
                    );
                  }

                  final result = snapshot.data!;
                  return Column(
                    children: [
                      AnimatedReveal(
                        delay: const Duration(milliseconds: 150),
                        child: DiseaseResultCard(
                          title: 'Detected Condition',
                          content: result.diseaseName,
                        ),
                      ),
                      AnimatedReveal(
                        delay: const Duration(milliseconds: 200),
                        child: DiseaseResultCard(
                          title: 'Confidence',
                          content: result.confidencePercent,
                        ),
                      ),
                      AnimatedReveal(
                        delay: const Duration(milliseconds: 250),
                        child: DiseaseResultCard(
                          title: 'Description',
                          content: result.description,
                        ),
                      ),
                      AnimatedReveal(
                        delay: const Duration(milliseconds: 300),
                        child: DiseaseResultCard(
                          title: 'Treatment',
                          content: result.treatment,
                        ),
                      ),
                      AnimatedReveal(
                        delay: const Duration(milliseconds: 350),
                        child: DiseaseResultCard(
                          title: 'Prevention Tips',
                          content: result.preventionTips,
                        ),
                      ),
                      if (!result.isHealthy)
                        AnimatedReveal(
                          delay: const Duration(milliseconds: 400),
                          child: DiseaseResultCard(
                            title: 'Note',
                            content:
                                'This is an automated visual assessment. Confirm with a local agronomist for treatment decisions.',
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
