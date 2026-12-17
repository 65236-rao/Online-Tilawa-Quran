class StudentReportData {
  final String reportId;
  final String studentName;
  final String teacherName;
  final String courseName;
  final String dateRange;
  final int ayahsRead;
  final double listeningHours;
  final String tajweedGrade;
  final String attendance;
  final String teacherComments;
  final String senderEmail;

  StudentReportData({
    required this.reportId,
    required this.studentName,
    required this.teacherName,
    required this.courseName,
    required this.dateRange,
    required this.ayahsRead,
    required this.listeningHours,
    required this.tajweedGrade,
    required this.attendance,
    required this.teacherComments,
    this.senderEmail = 'info.quransystem@gmail.com',
  });

  Map<String, dynamic> toMap() {
    return {
      'reportId': reportId,
      'studentName': studentName,
      'teacherName': teacherName,
      'courseName': courseName,
      'dateRange': dateRange,
      'ayahsRead': ayahsRead,
      'listeningHours': listeningHours,
      'tajweedGrade': tajweedGrade,
      'attendance': attendance,
      'teacherComments': teacherComments,
      'senderEmail': senderEmail,
    };
  }
}

class PdfReportService {
  PdfReportService._();

  static final PdfReportService instance = PdfReportService._();

  /// Formats evaluation report content into a shareable text document.
  String generateReportText(StudentReportData data) {
    return '''
====================================================
           TILAWA QURAN ACADEMY
      Official Student Progress Report
====================================================

Report ID: ${data.reportId}
Student Name: ${data.studentName}
Assigned Teacher: ${data.teacherName}
Course Name: ${data.courseName}
Evaluation Period: ${data.dateRange}

PERFORMANCE BREAKDOWN:
----------------------------------------------------
• Quran Ayahs Completed: ${data.ayahsRead} Ayahs
• Audio Recitation Duration: ${data.listeningHours} Hours
• Tajweed & Pronunciation Grade: ${data.tajweedGrade}
• Class Attendance Record: ${data.attendance}

TEACHER OBSERVATIONS & RECOMMENDATIONS:
----------------------------------------------------
${data.teacherComments}

Authorized Contact: ${data.senderEmail}
Tilawa Academy • Read • Learn • Grow
====================================================
''';
  }
}
