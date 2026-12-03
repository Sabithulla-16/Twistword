import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:twistword/core/dictionary/definition_repository.dart';
import 'package:twistword/core/theme/app_theme.dart';
import 'package:twistword/features/gameplay/widgets/meaning_card.dart';

void main() {
  testWidgets(
    'MeaningCardSlot renders fixed height, POS, meaning, and actions',
    (tester) async {
      var dismissed = false;
      var spoken = false;
      const def = WordDefinition(
        word: 'STAR',
        pos: 'noun',
        meaning: 'A celestial body of hot gases.',
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.light,
          home: Scaffold(
            body: MeaningCardSlot(
              definition: def,
              visible: true,
              onDismiss: () => dismissed = true,
              onSpeak: () => spoken = true,
            ),
          ),
        ),
      );

      expect(find.text('STAR'), findsOneWidget);
      expect(find.text('noun'), findsOneWidget);
      expect(find.text('A celestial body of hot gases.'), findsOneWidget);
      final box = tester.getSize(find.byType(MeaningCardSlot));
      expect(box.height, MeaningCardSlot.slotHeight);

      await tester.tap(find.byIcon(Icons.volume_up_rounded));
      expect(spoken, isTrue);
      await tester.tap(find.byIcon(Icons.close_rounded));
      expect(dismissed, isTrue);

      // Hidden state preserves exact same reserved height (zero layout shift)
      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.dark,
          home: Scaffold(
            body: MeaningCardSlot(
              definition: def,
              visible: false,
              onDismiss: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('STAR'), findsNothing);
      expect(
        tester.getSize(find.byType(MeaningCardSlot)).height,
        MeaningCardSlot.slotHeight,
      );
    },
  );
}
