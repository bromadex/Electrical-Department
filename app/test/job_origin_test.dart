import 'package:electrical_department/v2/jobcards/register_screen.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('where a job comes from, and what its card says', () {
    expect(JobOrigin.parse('fault'), JobOrigin.fault);
    expect(JobOrigin.parse('work'), JobOrigin.works); // older links
    expect(JobOrigin.parse(null), isNull); // the form asks
    expect(workTypeLabel('reactive'), 'Fault');
    expect(workTypeLabel('emergency'), 'Response / call-out');
    expect(workTypeLabel('installation'), 'Electrical works · Installation');
    expect(workTypeLabel('preventive'), 'Maintenance');
    expect(workTypeLabel('inspection'), 'Maintenance · Inspection or testing');
    expect(JobOrigin.works.planned && JobOrigin.maintenance.planned, isTrue);
    expect(JobOrigin.response.planned, isFalse);
  });
}
