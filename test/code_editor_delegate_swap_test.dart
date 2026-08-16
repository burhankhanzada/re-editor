import 'package:flutter/material.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:re_editor/re_editor.dart';

/// A `CodeEditor` adopts its controller by pointing an internal delegate at it,
/// from `initState` and again from `didUpdateWidget` — both of which run inside
/// the build phase. That assignment used to notify the controller's listeners
/// on the spot, and those listeners are widgets: every other editor mounted on
/// the same controller was told to rebuild in the middle of a build, which
/// throws "setState() or markNeedsBuild() called during build" whenever the
/// widget marked is not under whatever the framework is building — an editor
/// offstage in another tab, say.
///
/// So the notification waits for the end of the frame. Nothing has changed
/// about the text by then; only which controller the delegate stands in for.
void main() {
  testWidgets('adopting a controller does not notify during the build phase',
      (WidgetTester tester) async {
    final CodeLineEditingController controller =
        CodeLineEditingController.fromText('void main() {}');
    addTearDown(controller.dispose);

    final List<SchedulerPhase> phases = <SchedulerPhase>[];
    controller.addListener(() {
      phases.add(SchedulerBinding.instance.schedulerPhase);
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 400,
          height: 400,
          child: CodeEditor(controller: controller),
        ),
      ),
    ));

    expect(phases, isNotEmpty, reason: 'adopting the controller must still announce itself');
    expect(
      phases,
      isNot(contains(SchedulerPhase.persistentCallbacks)),
      reason: 'a listener that is a widget cannot be told to rebuild mid-build',
    );

    // Unmount before the test ends, and let the cursor's start-up delay run
    // out: the binding fails a test that leaves a timer pending.
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 200));
  });
}
