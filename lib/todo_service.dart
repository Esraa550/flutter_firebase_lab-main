import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'todo.dart';
import 'notification_service.dart';

class TodoService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  // Get current user ID
  String? get currentUserId => _auth.currentUser?.uid;

  // Get todos collection reference for current user
  CollectionReference get _todosCollection {
    if (currentUserId == null) throw Exception('User not authenticated');
    return _firestore.collection('users').doc(currentUserId).collection('todos');
  }

  // Stream of todos for current user
  Stream<List<Todo>> getTodos() {
    return _todosCollection
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snapshot) {
      return snapshot.docs.map((doc) {
        return Todo.fromMap(doc.data() as Map<String, dynamic>, doc.id);
      }).toList();
    });
  }

  // Add a new todo
  Future<void> addTodo(String title, String description) async {
    if (currentUserId == null) throw Exception('User not authenticated');

    final todo = Todo(
      id: '', // Firestore will generate the ID
      title: title,
      description: description,
      isCompleted: false,
      createdAt: DateTime.now(),
      userId: currentUserId!,
    );

    await _todosCollection.add(todo.toMap());

    // Show notification for adding todo
    await NotificationService().showTodoNotification(
      title: 'Todo Added',
      body: 'New todo "${title}" has been added to your list.',
    );
  }

  // Update a todo
  Future<void> updateTodo(Todo todo) async {
    await _todosCollection.doc(todo.id).update(todo.toMap());
  }

  // Toggle todo completion
  Future<void> toggleTodoCompletion(Todo todo) async {
    final updatedTodo = todo.copyWith(isCompleted: !todo.isCompleted);
    await updateTodo(updatedTodo);

    // Show notification for toggling completion
    final status = updatedTodo.isCompleted ? 'completed' : 'marked as incomplete';
    await NotificationService().showTodoNotification(
      title: 'Todo Updated',
      body: '"${todo.title}" has been $status.',
    );
  }

  // Delete a todo
  Future<void> deleteTodo(String todoId) async {
    // Get todo details before deletion for notification
    final todoDoc = await _todosCollection.doc(todoId).get();
    if (todoDoc.exists) {
      final todoData = todoDoc.data() as Map<String, dynamic>;
      final title = todoData['title'] ?? 'Unknown todo';

      await _todosCollection.doc(todoId).delete();

      // Show notification for deleting todo
      await NotificationService().showTodoNotification(
        title: 'Todo Deleted',
        body: '"$title" has been removed from your list.',
      );
    } else {
      await _todosCollection.doc(todoId).delete();
    }
  }
}