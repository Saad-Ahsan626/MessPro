class StudentMealInfo {
  final String studentId;
  final String name;
  final String rollNumber;

  const StudentMealInfo({
    required this.studentId,
    required this.name,
    required this.rollNumber,
  });
}

class MealCountModel {
  final String date;           // yyyy-MM-dd
  final int lunchCount;
  final int dinnerCount;
  final List<StudentMealInfo> lunchStudents;
  final List<StudentMealInfo> dinnerStudents;

  const MealCountModel({
    required this.date,
    required this.lunchCount,
    required this.dinnerCount,
    required this.lunchStudents,
    required this.dinnerStudents,
  });

  factory MealCountModel.empty(String date) {
    return MealCountModel(
      date: date,
      lunchCount: 0,
      dinnerCount: 0,
      lunchStudents: [],
      dinnerStudents: [],
    );
  }
}

/// Lightweight model for week summary — counts only, no student list
class DayCountSummary {
  final String date;        // yyyy-MM-dd
  final DateTime dateTime;
  final int lunchCount;
  final int dinnerCount;

  const DayCountSummary({
    required this.date,
    required this.dateTime,
    required this.lunchCount,
    required this.dinnerCount,
  });
}