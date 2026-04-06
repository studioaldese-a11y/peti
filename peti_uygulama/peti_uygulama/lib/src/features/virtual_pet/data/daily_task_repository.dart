import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../domain/daily_task.dart';
import '../../auth/data/auth_repository.dart';

class DailyTaskRepository {
  final FirebaseFirestore _firestore;

  DailyTaskRepository(this._firestore);

  /// Collection reference for user's daily tasks
  CollectionReference<Map<String, dynamic>> _tasksCollection(String userId) =>
      _firestore.collection('users').doc(userId).collection('dailyTasks');

  /// Watch user's daily tasks
  Stream<List<DailyTask>> watchDailyTasks(String userId) {
    return _tasksCollection(userId).snapshots().map((snapshot) {
      if (snapshot.docs.isEmpty) {
        // Return default tasks if none exist
        return _createDefaultTasks();
      }

      final tasks = snapshot.docs
          .map((doc) => DailyTask.fromMap(doc.data()))
          .toList();

      // Check if tasks need reset (new day)
      final needsReset = tasks.any((task) => task.shouldReset());
      if (needsReset) {
        // Will be handled by resetTasksIfNeeded
        return tasks;
      }

      return tasks;
    });
  }

  /// Get daily tasks once
  Future<List<DailyTask>> getDailyTasks(String userId) async {
    final snapshot = await _tasksCollection(userId).get();
    
    if (snapshot.docs.isEmpty) {
      // Initialize default tasks
      await initializeTasks(userId);
      return _createDefaultTasks();
    }

    final tasks = snapshot.docs
        .map((doc) => DailyTask.fromMap(doc.data()))
        .toList();

    // Check and reset if needed
    await resetTasksIfNeeded(userId, tasks);

    return tasks;
  }

  /// Initialize default tasks for new user
  Future<void> initializeTasks(String userId) async {
    final defaultTasks = _createDefaultTasks();
    
    final batch = _firestore.batch();
    for (final task in defaultTasks) {
      final docRef = _tasksCollection(userId).doc(task.id);
      batch.set(docRef, task.toMap());
    }
    await batch.commit();
  }

  /// Reset tasks if it's a new day
  Future<void> resetTasksIfNeeded(String userId, List<DailyTask> currentTasks) async {
    final tasksToReset = currentTasks.where((task) => task.shouldReset()).toList();
    
    if (tasksToReset.isEmpty) return;

    final batch = _firestore.batch();
    for (final task in tasksToReset) {
      final resetTask = task.reset();
      final docRef = _tasksCollection(userId).doc(task.id);
      batch.update(docRef, resetTask.toMap());
    }
    await batch.commit();
  }

  /// Increment task progress
  Future<DailyTask> incrementTaskProgress(String userId, String taskId) async {
    final doc = await _tasksCollection(userId).doc(taskId).get();
    if (!doc.exists) {
      throw Exception('Task not found');
    }

    final task = DailyTask.fromMap(doc.data()!);
    final updatedTask = task.incrementProgress();

    await _tasksCollection(userId).doc(taskId).update(updatedTask.toMap());
    return updatedTask;
  }

  /// Mark task reward as claimed
  Future<DailyTask> claimReward(String userId, String taskId) async {
    final doc = await _tasksCollection(userId).doc(taskId).get();
    if (!doc.exists) {
      throw Exception('Task not found');
    }

    final task = DailyTask.fromMap(doc.data()!);
    if (!task.isCompleted) {
      throw Exception('Task not completed yet');
    }
    if (task.rewardClaimed) {
      throw Exception('Reward already claimed');
    }

    final updatedTask = task.claimReward();
    await _tasksCollection(userId).doc(taskId).update(updatedTask.toMap());
    return updatedTask;
  }

  /// Get unclaimed rewards count
  Future<int> getUnclaimedRewardsCount(String userId) async {
    final tasks = await getDailyTasks(userId);
    return tasks.where((task) => task.isCompleted && !task.rewardClaimed).length;
  }

  /// Get total claimable coins
  Future<int> getTotalClaimableCoins(String userId) async {
    final tasks = await getDailyTasks(userId);
    return tasks
        .where((task) => task.isCompleted && !task.rewardClaimed)
        .fold<int>(0, (sum, task) => sum + task.type.coinReward);
  }

  /// Create default daily tasks
  List<DailyTask> _createDefaultTasks() {
    return [
      DailyTask.initial(TaskType.feedPet),
      DailyTask.initial(TaskType.petPet),
      DailyTask.initial(TaskType.playWithPet),
      DailyTask.initial(TaskType.talkToPet),
      DailyTask.initial(TaskType.customizePet),
      DailyTask.initial(TaskType.visitShop),
    ];
  }
}

// Providers
final dailyTaskRepositoryProvider = Provider<DailyTaskRepository>((ref) {
  return DailyTaskRepository(FirebaseFirestore.instance);
});

final dailyTasksProvider = StreamProvider<List<DailyTask>>((ref) {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) {
    return Stream.value([]);
  }
  final repository = ref.watch(dailyTaskRepositoryProvider);
  return repository.watchDailyTasks(user.uid);
});

final unclaimedRewardsCountProvider = FutureProvider<int>((ref) async {
  final user = ref.watch(authStateChangesProvider).value;
  if (user == null) return 0;
  
  final repository = ref.watch(dailyTaskRepositoryProvider);
  return await repository.getUnclaimedRewardsCount(user.uid);
});
