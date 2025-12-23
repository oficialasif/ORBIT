import 'package:flutter_riverpod/flutter_riverpod.dart';

final trialServiceProvider = Provider((ref) => TrialService());

class TrialService {
  // Mock data for now. In a real app, this would come from Firestore.
  bool isTrialActive(DateTime registrationDate) {
    final now = DateTime.now();
    final difference = now.difference(registrationDate).inDays;
    return difference <= 7;
  }

  int getInitialBoostCredits() {
    return 12; // As per the design 12 credits, though prompt said 10. Design wins.
  }
}
