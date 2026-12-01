import 'package:electrical_department/v2/jobcards/job_flow.dart';
import 'package:electrical_department/v2/ui/status.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('each status sits at its step', () {
    expect(JobFlow.doneSteps(JobStatus.registered), 1); // next: Assessed
    expect(JobFlow.doneSteps(JobStatus.awaitingAssignment), 2);
    expect(JobFlow.doneSteps(JobStatus.assigned), 3);
    expect(JobFlow.doneSteps(JobStatus.accepted), 4);
    expect(JobFlow.doneSteps(JobStatus.inProgress), 4); // working
    expect(JobFlow.doneSteps(JobStatus.onHold), 4); // paused while working
    expect(JobFlow.doneSteps(JobStatus.awaitingReview), 5);
    expect(JobFlow.doneSteps(JobStatus.closed), JobFlow.steps.length);
    expect(JobFlow.doneSteps(JobStatus.reopened), 2);
  });
}
