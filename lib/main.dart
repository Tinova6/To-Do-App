import 'package:flutter/material.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'task_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final dir = await getApplicationDocumentsDirectory();
  await Hive.initFlutter(dir.path);
  Hive.registerAdapter(TaskAdapter());
  await Hive.openBox<Task>('tasks');
  await Hive.openBox('settings');
  runApp(ToDoApp());
}

class ToDoApp extends StatefulWidget {
  @override
  _ToDoAppState createState() => _ToDoAppState();
}

class _ToDoAppState extends State<ToDoApp> {
  late Box<Task> taskBox;
  late Box settingsBox;
  final TextEditingController controller = TextEditingController();

  String selectedPriority = 'Medium';
  int points = 0;
  int streak = 1;
  bool isDarkMode = false;

  @override
  void initState() {
    super.initState();
    taskBox = Hive.box<Task>('tasks');
    settingsBox = Hive.box('settings');

    points = settingsBox.get('points', defaultValue: 0);
    streak = settingsBox.get('streak', defaultValue: 1);
    isDarkMode = settingsBox.get('darkMode', defaultValue: false);
  }

  void saveSettings() {
    settingsBox.put('points', points);
    settingsBox.put('streak', streak);
    settingsBox.put('darkMode', isDarkMode);
  }

  void addTask() {
    if (controller.text.trim().isEmpty) return;
    final task = Task(
      title: controller.text.trim(),
      priority: selectedPriority,
    );
    taskBox.add(task);
    controller.clear();
    setState(() {});
  }

  void markCompleted(Task task) {
    if (!task.isCompleted) {
      task.isCompleted = true;
      task.save();

      int earned = task.priority == 'High'
          ? 20
          : task.priority == 'Medium'
          ? 15
          : 10;

      points += earned;
      streak += 1;
      saveSettings();

      showDialog(
        context: context,
        builder: (_) => AlertDialog(
          title: Text('🎉 Task Completed!'),
          content: Text('You earned $earned points!\n🔥 Streak: $streak days'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: Text('OK'),
            ),
          ],
        ),
      );

      setState(() {});
    }
  }

  void deleteTask(Task task) {
    task.delete();
    setState(() {});
  }

  void toggleTheme() {
    isDarkMode = !isDarkMode;
    saveSettings();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'TaskQuest',
      theme: isDarkMode ? ThemeData.dark() : ThemeData.light(),
      home: Scaffold(
        appBar: AppBar(
          title: Text('TaskQuest'),
          centerTitle: true,
          actions: [
            IconButton(icon: Icon(Icons.brightness_6), onPressed: toggleTheme),
          ],
        ),
        body: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              Row(
                children: [
                  Text(
                    'Priority:',
                    style: TextStyle(fontWeight: FontWeight.bold),
                  ),
                  SizedBox(width: 10),
                  DropdownButton<String>(
                    value: selectedPriority,
                    items: ['High', 'Medium', 'Low']
                        .map(
                          (value) => DropdownMenuItem(
                            value: value,
                            child: Text(value),
                          ),
                        )
                        .toList(),
                    onChanged: (val) => setState(() => selectedPriority = val!),
                  ),
                ],
              ),
              SizedBox(height: 10),
              TextField(
                controller: controller,
                maxLines: 2,
                decoration: InputDecoration(
                  border: OutlineInputBorder(),
                  hintText: 'Enter your task...',
                ),
              ),
              SizedBox(height: 10),
              ElevatedButton(
                onPressed: addTask,
                style: ElevatedButton.styleFrom(backgroundColor: Colors.green),
                child: Text('Add Task'),
              ),
              SizedBox(height: 20),
              Text(
                '⭐ Points: $points',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              Text(
                '🔥 Streak: $streak days',
                style: TextStyle(color: Colors.red),
              ),
              SizedBox(height: 20),
              Expanded(
                child: ValueListenableBuilder(
                  valueListenable: taskBox.listenable(),
                  builder: (context, Box<Task> box, _) {
                    final tasks = box.values.toList();
                    if (tasks.isEmpty) {
                      return Center(child: Text('No tasks yet.'));
                    }
                    return ListView.builder(
                      itemCount: tasks.length,
                      itemBuilder: (context, index) {
                        final task = tasks[index];
                        return Card(
                          child: ListTile(
                            title: Text(
                              task.title,
                              style: TextStyle(
                                decoration: task.isCompleted
                                    ? TextDecoration.lineThrough
                                    : null,
                              ),
                            ),
                            subtitle: Text('Priority: ${task.priority}'),
                            trailing: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                IconButton(
                                  icon: Icon(
                                    Icons.check_circle,
                                    color: task.isCompleted
                                        ? Colors.green
                                        : Colors.grey,
                                  ),
                                  onPressed: () => markCompleted(task),
                                ),
                                IconButton(
                                  icon: Icon(Icons.delete, color: Colors.red),
                                  onPressed: () => deleteTask(task),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
