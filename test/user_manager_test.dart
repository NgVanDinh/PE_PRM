import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:user_manager_exam_standard/repositories/in_memory_user_repository.dart';
import 'package:user_manager_exam_standard/screens/user_list_screen.dart';
import 'package:user_manager_exam_standard/viewmodels/user_view_model.dart';
import 'package:user_manager_exam_standard/widgets/avatar_image.dart';

void main() {
  testWidgets('validates required user fields', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.tap(find.byKey(const Key('btn_add_user')));
    await tester.pump();

    expect(find.text('Họ và tên không được để trống'), findsOneWidget);
    expect(find.text('Email không đúng định dạng'), findsOneWidget);
    expect(find.text('Vui lòng chọn ảnh đại diện'), findsOneWidget);
  });

  testWidgets('adds, edits, opens details, and deletes a user', (tester) async {
    await tester.pumpWidget(_buildApp());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.byKey(const Key('input_fullname')),
      'Nguyễn Văn An',
    );
    await tester.enterText(
      find.byKey(const Key('input_email')),
      'an@gmail.com',
    );
    await tester.enterText(
      find.byKey(const Key('input_avatar')),
      defaultAvatarPath,
    );
    await tester.tap(find.byKey(const Key('btn_add_user')));
    await tester.pumpAndSettle();

    expect(find.text('Nguyễn Văn An'), findsOneWidget);
    expect(find.text('an@gmail.com'), findsOneWidget);

    await tester.tap(find.byKey(const Key('user_item_edit_1')));
    await tester.pump();
    await tester.enterText(
      find.byKey(const Key('input_fullname')),
      'Nguyễn Văn Bình',
    );
    await tester.tap(find.byKey(const Key('btn_add_user')));
    await tester.pumpAndSettle();

    expect(find.text('Nguyễn Văn Bình'), findsOneWidget);
    expect(find.text('Nguyễn Văn An'), findsNothing);

    await tester.tap(find.byKey(const Key('user_item_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('detail_fullname')), findsOneWidget);
    expect(find.text('Nguyễn Văn Bình'), findsOneWidget);

    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(const Key('user_item_delete_1')));
    await tester.pumpAndSettle();
    expect(find.byKey(const Key('delete_confirm_dialog')), findsOneWidget);

    await tester.tap(find.byKey(const Key('btn_confirm_delete')));
    await tester.pumpAndSettle();
    expect(find.text('Nguyễn Văn Bình'), findsNothing);
  });
}

Widget _buildApp() {
  return ProviderScope(
    overrides: <Override>[
      userRepositoryProvider.overrideWithValue(InMemoryUserRepository()),
    ],
    child: const MaterialApp(home: UserListScreen()),
  );
}
