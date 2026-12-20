import '../core/api_client.dart';
import '../models/user.dart';
import '../models/user_context.dart';

class OnboardingResult {
  const OnboardingResult({required this.user, required this.context});

  final UserModel user;
  final UserContextModel context;
}

class JourneyStartResult {
  const JourneyStartResult({
    required this.journeyStartDate,
    required this.daysSinceStart,
    this.daysUntilStart = 0,
  });

  final DateTime? journeyStartDate;
  final int daysSinceStart;
  final int daysUntilStart;
}

class OnboardingService {
  OnboardingService(this._apiClient);

  final ApiClient _apiClient;

  Future<OnboardingResult> submitOnboarding({
    required String gender,
    required int age,
    required String breakupTimeframe,
    required String rawStory,
    DateTime? journeyStartDate,
  }) async {
    final payload = <String, dynamic>{
      'gender': gender,
      'age': age,
      'breakup_timeframe': breakupTimeframe,
      'raw_story': rawStory.trim(),
    };

    if (journeyStartDate != null) {
      payload['journey_start_date'] = _formatDate(journeyStartDate);
    }

    final response = await _apiClient.post('/onboarding', data: payload);
    final data = response.data as Map<String, dynamic>;

    return OnboardingResult(
      user: UserModel.fromJson(data['user'] as Map<String, dynamic>),
      context: UserContextModel.fromJson(
        data['context'] as Map<String, dynamic>,
      ),
    );
  }

  Future<UserContextHistoryBundle> getContext() async {
    final response = await _apiClient.get('/context');
    return UserContextHistoryBundle.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<UserContextHistoryBundle> updateContext({
    required String rawStory,
    bool force = false,
  }) async {
    final response = await _apiClient.put(
      '/context',
      data: {'raw_story': rawStory.trim(), 'force': force},
    );
    return UserContextHistoryBundle.fromJson(
      response.data as Map<String, dynamic>,
    );
  }

  Future<JourneyStartResult> updateJourneyStartDate(DateTime date) async {
    final response = await _apiClient.post(
      '/journey/start-date',
      data: {'journey_start_date': _formatDate(date)},
    );

    final data = response.data as Map<String, dynamic>;
    return JourneyStartResult(
      journeyStartDate: data['journey_start_date'] != null
          ? DateTime.tryParse(data['journey_start_date'].toString())
          : date,
      daysSinceStart: (data['days_since_start'] is int)
          ? data['days_since_start'] as int
          : int.tryParse('${data['days_since_start']}') ?? 0,
      daysUntilStart: (data['days_until_start'] is int)
          ? data['days_until_start'] as int
          : int.tryParse('${data['days_until_start']}') ?? 0,
    );
  }

  static String _formatDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
