
import 'package:flutter/material.dart';

final TodoStore store = TodoStore();
final GlobalKey<ScaffoldMessengerState> messengerKey =
    GlobalKey<ScaffoldMessengerState>();

void main() {
  runApp(const TodoApp());
}

class Todo {
  final String id;
  String title;
  String note;
  DateTime? dueDate;
  bool isDone;

  Todo({
    required this.id,
    required this.title,
    this.note = '',
    this.dueDate,
    this.isDone = false,
  });
}

class DeletedTodo {
  final Todo todo;
  final int index;

  DeletedTodo(this.todo, this.index);
}

class TodoStore extends ChangeNotifier {
  final List<Todo> todos = [];
  bool darkMode = false;

  Todo? find(String id) {
    for (final todo in todos) {
      if (todo.id == id) return todo;
    }
    return null;
  }

  void add(Todo todo) {
    todos.add(todo);
    notifyListeners();
  }

  void update(Todo todo) {
    final index = todos.indexWhere((t) => t.id == todo.id);
    if (index != -1) {
      todos[index] = todo;
      notifyListeners();
    }
  }

  DeletedTodo? remove(String id) {
    final index = todos.indexWhere((t) => t.id == id);
    if (index == -1) return null;

    final deleted = DeletedTodo(todos[index], index);
    todos.removeAt(index);
    notifyListeners();
    return deleted;
  }

  void undo(DeletedTodo deleted) {
    todos.insert(
      deleted.index.clamp(0, todos.length),
      deleted.todo,
    );
    notifyListeners();
  }

  void toggle(Todo todo) {
    todo.isDone = !todo.isDone;
    notifyListeners();
  }

  void changeTheme() {
    darkMode = !darkMode;
    notifyListeners();
  }
}

void showUndo(DeletedTodo deleted) {
  messengerKey.currentState?.showSnackBar(
    SnackBar(
      content: const Text('Todo deleted'),
      action: SnackBarAction(
        label: 'UNDO',
        onPressed: () => store.undo(deleted),
      ),
    ),
  );
}

class TodoApp extends StatelessWidget {
  const TodoApp({super.key});

  Route<dynamic> generateRoute(RouteSettings settings) {
    final path = settings.name ?? '/';
    Widget page;

    if (path == '/') {
      page = const TodoListPage();
    } else if (path == '/todo/new') {
      page = const TodoDetailPage();
    } else if (path.startsWith('/todo/')) {
      final id = path.substring('/todo/'.length);
      final todo = store.find(id);
      page = todo == null
          ? const NotFoundPage()
          : TodoDetailPage(todo: todo);
    } else {
      page = const NotFoundPage();
    }

    return PageRouteBuilder(
      settings: settings,
      pageBuilder: (_, animation, secondaryAnimation) => page,
      transitionsBuilder: (_, animation, secondaryAnimation, child) {
        return FadeTransition(
          opacity: animation,
          child: SlideTransition(
            position: Tween<Offset>(
              begin: const Offset(0.08, 0),
              end: Offset.zero,
            ).animate(animation),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          scaffoldMessengerKey: messengerKey,
          title: 'My Todo App',
          theme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
            ),
            useMaterial3: true,
          ),
          darkTheme: ThemeData(
            colorScheme: ColorScheme.fromSeed(
              seedColor: Colors.deepPurple,
              brightness: Brightness.dark,
            ),
            useMaterial3: true,
          ),
          themeMode: store.darkMode ? ThemeMode.dark : ThemeMode.light,
          initialRoute: '/',
          onGenerateRoute: generateRoute,
        );
      },
    );
  }
}

class TodoListPage extends StatelessWidget {
  const TodoListPage({super.key});

  String formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('My Tasks'),
        actions: [
          IconButton(
            tooltip: 'Change theme',
            icon: Icon(
              store.darkMode ? Icons.light_mode : Icons.dark_mode,
            ),
            onPressed: store.changeTheme,
          ),
        ],
      ),
      body: AnimatedBuilder(
        animation: store,
        builder: (context, child) {
          if (store.todos.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.check_circle_outline,
                    size: 70,
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Nothing to do yet',
                    style: TextStyle(fontSize: 22),
                  ),
                  const SizedBox(height: 8),
                  const Text('Add your first todo'),
                  const SizedBox(height: 16),
                  ElevatedButton.icon(
                    onPressed: () =>
                        Navigator.pushNamed(context, '/todo/new'),
                    icon: const Icon(Icons.add),
                    label: const Text('Add your first todo'),
                  ),
                ],
              ),
            );
          }

          return AnimatedSwitcher(
            duration: const Duration(milliseconds: 350),
            child: ListView.builder(
              key: ValueKey(store.todos.length),
              padding: const EdgeInsets.all(12),
              itemCount: store.todos.length,
              itemBuilder: (context, index) {
                final todo = store.todos[index];

                return Card(
                  child: ListTile(
                    leading: Checkbox(
                      value: todo.isDone,
                      onChanged: (_) => store.toggle(todo),
                    ),
                    title: Text(
                      todo.title,
                      style: TextStyle(
                        decoration: todo.isDone
                            ? TextDecoration.lineThrough
                            : TextDecoration.none,
                      ),
                    ),
                    subtitle: todo.dueDate == null
                        ? null
                        : Text('Due: ${formatDate(todo.dueDate!)}'),
                    onTap: () => Navigator.pushNamed(
                      context,
                      '/todo/${todo.id}',
                    ),
                    trailing: IconButton(
                      icon: const Icon(Icons.delete_outline),
                      onPressed: () {
                        final deleted = store.remove(todo.id);
                        if (deleted != null) showUndo(deleted);
                      },
                    ),
                  ),
                );
              },
            ),
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () =>
            Navigator.pushNamed(context, '/todo/new'),
        child: const Icon(Icons.add),
      ),
    );
  }
}

class TodoDetailPage extends StatefulWidget {
  final Todo? todo;

  const TodoDetailPage({super.key, this.todo});

  @override
  State<TodoDetailPage> createState() => _TodoDetailPageState();
}

class _TodoDetailPageState extends State<TodoDetailPage> {
  late final TextEditingController titleController;
  late final TextEditingController noteController;
  DateTime? dueDate;

  @override
  void initState() {
    super.initState();
    titleController = TextEditingController(
      text: widget.todo?.title ?? '',
    );
    noteController = TextEditingController(
      text: widget.todo?.note ?? '',
    );
    dueDate = widget.todo?.dueDate;
  }

  @override
  void dispose() {
    titleController.dispose();
    noteController.dispose();
    super.dispose();
  }

  Future<void> chooseDate() async {
    final selected = await showDatePicker(
      context: context,
      initialDate: dueDate ?? DateTime.now(),
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
    );

    if (selected != null) {
      setState(() => dueDate = selected);
    }
  }

  void saveTodo() {
    final title = titleController.text.trim();
    if (title.isEmpty) return;

    if (widget.todo == null) {
      store.add(
        Todo(
          id: DateTime.now().microsecondsSinceEpoch.toString(),
          title: title,
          note: noteController.text.trim(),
          dueDate: dueDate,
        ),
      );
    } else {
      widget.todo!
        ..title = title
        ..note = noteController.text.trim()
        ..dueDate = dueDate;
      store.update(widget.todo!);
    }

    Navigator.pop(context);
  }

  void deleteTodo() {
    final deleted = store.remove(widget.todo!.id);
    Navigator.pop(context);
    if (deleted != null) showUndo(deleted);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.todo == null ? 'New Todo' : 'Edit Todo'),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: titleController,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                labelText: 'Title *',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 18),
            TextField(
              controller: noteController,
              maxLines: 4,
              decoration: const InputDecoration(
                labelText: 'Note (optional)',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dueDate == null
                        ? 'No due date selected'
                        : 'Due: ${dueDate!.day}/${dueDate!.month}/${dueDate!.year}',
                  ),
                ),
                TextButton.icon(
                  onPressed: chooseDate,
                  icon: const Icon(Icons.calendar_month),
                  label: const Text('Choose date'),
                ),
              ],
            ),
            const SizedBox(height: 25),
            ElevatedButton(
              onPressed: titleController.text.trim().isEmpty
                  ? null
                  : saveTodo,
              child: const Text('Save Todo'),
            ),
            if (widget.todo != null) ...[
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: deleteTodo,
                icon: const Icon(Icons.delete),
                label: const Text('Delete Todo'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class NotFoundPage extends StatelessWidget {
  const NotFoundPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Todo')),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.error_outline, size: 60),
            const SizedBox(height: 12),
            const Text(
              'Todo not found',
              style: TextStyle(fontSize: 22),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () => Navigator.pushNamedAndRemoveUntil(
                context,
                '/',
                (route) => false,
              ),
              child: const Text('Back to Home'),
            ),
          ],
        ),
      ),
    );
  }
}
