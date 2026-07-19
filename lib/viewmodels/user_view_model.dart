import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../models/user.dart';
import '../repositories/sqlite_user_repository.dart';
import '../repositories/user_repository.dart';

part 'user_view_model.g.dart';

class UserState {
  final List<UserModel> items;
  final bool isLoading;

  const UserState({
    this.items = const <UserModel>[],
    this.isLoading = false,
  });

  UserState copyWith({
    List<UserModel>? items,
    bool? isLoading,
  }) {
    return UserState(
      items: items ?? this.items,
      isLoading: isLoading ?? this.isLoading,
    );
  }
}

class UserViewModel extends StateNotifier<UserState> {
  UserViewModel(this.repository) : super(const UserState(isLoading: true)) {
    loadUsers();
  }

  final UserRepository repository;

  Future<void> loadUsers() async {
    final users = await repository.getUsers();
    state = UserState(items: users, isLoading: false);
  }

  Future<void> addUser({
    required String fullName,
    required String email,
    required String avatar,
  }) async {
    final greatestId = state.items.fold<int>(
      0,
      (current, user) => user.id > current ? user.id : current,
    );
    final user = UserModel(
      id: greatestId + 1,
      fullName: fullName.trim(),
      email: email.trim(),
      avatar: avatar.trim(),
    );

    await repository.addUser(user);
    state = state.copyWith(items: <UserModel>[...state.items, user]);
  }

  Future<void> updateUser(UserModel user) async {
    await repository.updateUser(user);
    state = state.copyWith(
      items: state.items
          .map((item) => item.id == user.id ? user : item)
          .toList(growable: false),
    );
  }

  Future<void> deleteUser(int id) async {
    await repository.deleteUser(id);
    state = state.copyWith(
      items: state.items.where((user) => user.id != id).toList(growable: false),
    );
  }
}

@Riverpod(keepAlive: true)
UserRepository userRepository(UserRepositoryRef ref) {
  return SqliteUserRepository();
}

final userViewModelProvider =
    StateNotifierProvider<UserViewModel, UserState>((ref) {
  return UserViewModel(ref.watch(userRepositoryProvider));
});
