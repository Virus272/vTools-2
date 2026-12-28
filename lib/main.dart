import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'core/app_database.dart';
import 'core/calculation_engine.dart';
import 'features/education_api/gutendex.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(VToolsApp(prefs: prefs));
}

class VToolsApp extends StatefulWidget {
  const VToolsApp({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<VToolsApp> createState() => _VToolsAppState();
}

class _VToolsAppState extends State<VToolsApp> {
  late ThemeMode mode = ThemeMode.values[widget.prefs.getInt('themeMode') ?? 0];
  void changeMode(ThemeMode value) {
    setState(() => mode = value);
    widget.prefs.setInt('themeMode', value.index);
  }

  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'vTools',
    debugShowCheckedModeBanner: false,
    themeMode: mode,
    theme: ThemeData(
      colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xff6750a4)),
      useMaterial3: true,
    ),
    darkTheme: ThemeData(
      colorScheme: ColorScheme.fromSeed(
        seedColor: const Color(0xffc9b9ff),
        brightness: Brightness.dark,
      ),
      useMaterial3: true,
    ),
    home: HomeShell(mode: mode, onThemeChanged: changeMode),
  );
}

class HomeShell extends StatefulWidget {
  const HomeShell({
    super.key,
    required this.mode,
    required this.onThemeChanged,
  });
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onThemeChanged;
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int index = 0;
  @override
  Widget build(BuildContext context) {
    final pages = [
      const TasksPage(),
      const ToolsPage(),
      const EducationPage(),
      SettingsPage(mode: widget.mode, onThemeChanged: widget.onThemeChanged),
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('vTools'), centerTitle: false),
      body: IndexedStack(index: index, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: index,
        onDestinationSelected: (i) => setState(() => index = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.checklist),
            label: 'Dashboard',
          ),
          NavigationDestination(
            icon: Icon(Icons.widgets_outlined),
            label: 'Workspace',
          ),
          NavigationDestination(
            icon: Icon(Icons.menu_book_outlined),
            label: 'Education',
          ),
          NavigationDestination(
            icon: Icon(Icons.settings_outlined),
            label: 'Settings',
          ),
        ],
      ),
    );
  }
}

class TasksPage extends StatefulWidget {
  const TasksPage({super.key});
  @override
  State<TasksPage> createState() => _TasksPageState();
}

class _TasksPageState extends State<TasksPage> {
  Future<List<Map<String, Object?>>> future = AppDatabase.instance.tasks();
  void refresh() => setState(() => future = AppDatabase.instance.tasks());
  Future<void> addTask() async {
    final title = TextEditingController(), subject = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('New study task'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: title,
              autofocus: true,
              decoration: const InputDecoration(labelText: 'Task title'),
            ),
            TextField(
              controller: subject,
              decoration: const InputDecoration(
                labelText: 'Subject (optional)',
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (ok != true) {
      return;
    }
    try {
      await AppDatabase.instance.addTask(title.text, subject.text, null);
      refresh();
    } on ArgumentError catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(e.message.toString())));
      }
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: FutureBuilder<List<Map<String, Object?>>>(
      future: future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Center(child: Text('Could not load tasks: ${snapshot.error}'));
        }
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        final rows = snapshot.data!;
        if (rows.isEmpty) {
          return const _Empty(
            icon: Icons.task_alt,
            title: 'No study tasks yet',
            subtitle:
                'Add a task to begin. Your list is stored on this device.',
          );
        }
        return ListView(
          children: [
            const Padding(
              padding: EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Study tasks',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
            ),
            ...rows.map((row) {
              final id = row['id'] as int;
              final done = row['is_done'] == 1;
              return Dismissible(
                key: ValueKey(id),
                background: Container(
                  color: Theme.of(context).colorScheme.errorContainer,
                  alignment: Alignment.centerRight,
                  padding: const EdgeInsets.only(right: 20),
                  child: const Icon(Icons.delete_outline),
                ),
                confirmDismiss: (_) async =>
                    await showDialog<bool>(
                      context: context,
                      builder: (c) => AlertDialog(
                        title: const Text('Delete task?'),
                        content: Text('Delete “${row['title']}”?'),
                        actions: [
                          TextButton(
                            onPressed: () => Navigator.pop(c, false),
                            child: const Text('Cancel'),
                          ),
                          FilledButton(
                            onPressed: () => Navigator.pop(c, true),
                            child: const Text('Delete'),
                          ),
                        ],
                      ),
                    ) ??
                    false,
                onDismissed: (_) async {
                  final saved = await AppDatabase.instance.deleteTask(id);
                  refresh();
                  if (saved != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: const Text('Task deleted'),
                        action: SnackBarAction(
                          label: 'UNDO',
                          onPressed: () async {
                            await AppDatabase.instance.restoreTask(saved);
                            refresh();
                          },
                        ),
                      ),
                    );
                  }
                },
                child: ListTile(
                  leading: Checkbox(
                    value: done,
                    onChanged: (value) async {
                      await AppDatabase.instance.setTaskDone(
                        id,
                        value ?? false,
                      );
                      refresh();
                    },
                  ),
                  title: Text(
                    '${row['title']}',
                    style: TextStyle(
                      decoration: done ? TextDecoration.lineThrough : null,
                    ),
                  ),
                  subtitle: (row['subject'] as String).isEmpty
                      ? null
                      : Text('${row['subject']}'),
                ),
              );
            }),
          ],
        );
      },
    ),
    floatingActionButton: FloatingActionButton.extended(
      onPressed: addTask,
      icon: const Icon(Icons.add),
      label: const Text('Add task'),
    ),
  );
}

class ToolsPage extends StatelessWidget {
  const ToolsPage({super.key});
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Workspace', style: Theme.of(context).textTheme.headlineMedium),
      const Padding(
        padding: EdgeInsets.only(top: 6, bottom: 18),
        child: Text('Tools implemented in this build'),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.calculate_outlined),
          title: const Text('Scientific calculator'),
          subtitle: const Text('Safe expression parser with saved history'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const CalculatorPage()),
          ),
        ),
      ),
      Card(
        child: ListTile(
          leading: const Icon(Icons.swap_horiz),
          title: const Text('Unit converter'),
          subtitle: const Text('Dimension-aware conversion catalog'),
          trailing: const Icon(Icons.chevron_right),
          onTap: () => Navigator.push(
            context,
            MaterialPageRoute(builder: (_) => const ConverterPage()),
          ),
        ),
      ),
      const Card(
        child: ListTile(
          leading: Icon(Icons.storage_outlined),
          title: Text('Local storage'),
          subtitle: Text(
            'Study tasks and calculation history use SQLite on this device.',
          ),
        ),
      ),
    ],
  );
}

class CalculatorPage extends StatefulWidget {
  const CalculatorPage({super.key});
  @override
  State<CalculatorPage> createState() => _CalculatorPageState();
}

class _CalculatorPageState extends State<CalculatorPage> {
  final input = TextEditingController();
  String? result, error;
  bool degrees = true;
  Future<void> calculate() async {
    try {
      final value = const CalculationEngine().evaluate(
        input.text,
        degrees: degrees,
      );
      result = value.toStringAsPrecision(12).replaceAll(RegExp(r'\.?0+$'), '');
      error = null;
      await AppDatabase.instance.saveCalculation(input.text, result!);
    } on Object catch (e) {
      error = 'Invalid expression: $e';
      result = null;
    }
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('Scientific calculator')),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        TextField(
          controller: input,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Expression',
            hintText: 'e.g. sqrt(81) + sin(30)',
            border: OutlineInputBorder(),
          ),
        ),
        SwitchListTile(
          title: Text('Angle mode: ${degrees ? 'degrees' : 'radians'}'),
          value: degrees,
          onChanged: (v) => setState(() => degrees = v),
        ),
        Wrap(
          spacing: 8,
          children: ['sin(', 'cos(', 'tan(', 'sqrt(', 'pi', '^', '(', ')']
              .map(
                (t) => ActionChip(
                  label: Text(t),
                  onPressed: () => input.text += t,
                ),
              )
              .toList(),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: calculate,
          icon: const Icon(Icons.functions),
          label: const Text('Calculate'),
        ),
        if (result != null)
          SelectableText(
            '= $result',
            style: Theme.of(context).textTheme.headlineMedium,
          ),
        if (error != null)
          Text(
            error!,
            style: TextStyle(color: Theme.of(context).colorScheme.error),
          ),
        const SizedBox(height: 14),
        const Text(
          'Supports arithmetic, parentheses, powers, square roots, trigonometry, logs and constants supported by the expression parser.',
        ),
      ],
    ),
  );
}

class ConverterPage extends StatefulWidget {
  const ConverterPage({super.key});
  @override
  State<ConverterPage> createState() => _ConverterPageState();
}

class _ConverterPageState extends State<ConverterPage> {
  String? from, to, error;
  String output = '';
  final value = TextEditingController(text: '1');
  List<String> get compatible {
    final dim = UnitConverter.units[from]?.dimension;
    return UnitConverter.units.entries
        .where((e) => e.value.dimension == dim)
        .map((e) => e.key)
        .toList();
  }

  void convert() {
    try {
      final number = double.parse(value.text);
      final result = UnitConverter.convert(number, from!, to!);
      setState(() {
        output = result.toStringAsPrecision(12);
        error = null;
      });
    } on Object catch (e) {
      setState(() {
        error = '$e';
        output = '';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final categories = UnitConverter.units.keys.toList();
    from ??= categories.first;
    to ??= 'Kilometer';
    if (!compatible.contains(to)) to = compatible.first;
    return Scaffold(
      appBar: AppBar(title: const Text('Unit converter')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          TextField(
            controller: value,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            decoration: const InputDecoration(
              labelText: 'Value',
              border: OutlineInputBorder(),
            ),
            onChanged: (_) {
              if (to != null) convert();
            },
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: from,
            decoration: const InputDecoration(labelText: 'From'),
            items: categories
                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                .toList(),
            onChanged: (v) => setState(() {
              from = v;
              if (!compatible.contains(to)) to = compatible.first;
              if (output.isNotEmpty) convert();
            }),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            initialValue: to,
            decoration: const InputDecoration(labelText: 'To'),
            items: compatible
                .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                .toList(),
            onChanged: (v) => setState(() {
              to = v;
              if (output.isNotEmpty) convert();
            }),
          ),
          const SizedBox(height: 16),
          FilledButton.icon(
            onPressed: convert,
            icon: const Icon(Icons.swap_horiz),
            label: const Text('Convert'),
          ),
          if (output.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 16),
              child: SelectableText(
                output,
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
          if (error != null)
            Text(
              error!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          const Padding(
            padding: EdgeInsets.only(top: 18),
            child: Text(
              'Supported categories: length, area, volume, mass, temperature, time, speed and decimal/binary digital storage. Conversion constants are centralized in the domain layer.',
            ),
          ),
        ],
      ),
    );
  }
}

class EducationPage extends StatefulWidget {
  const EducationPage({super.key});
  @override
  State<EducationPage> createState() => _EducationPageState();
}

class _EducationPageState extends State<EducationPage> {
  final client = GutendexClient();
  final query = TextEditingController();
  BookPage? page;
  bool loading = false;
  String? error;
  String? language;
  Future<void> search({String? next}) async {
    setState(() {
      loading = true;
      error = null;
    });
    try {
      final found = await client.search(
        query: query.text,
        language: language,
        nextUrl: next,
      );
      setState(() {
        page = found;
      });
    } on Object catch (e) {
      setState(() {
        error = '$e';
      });
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  @override
  Widget build(BuildContext context) => Column(
    children: [
      Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: query,
              onSubmitted: (_) => search(),
              decoration: InputDecoration(
                labelText: 'Search public-domain books',
                hintText: 'Title or author',
                prefixIcon: const Icon(Icons.search),
                suffixIcon: IconButton(
                  icon: const Icon(Icons.arrow_forward),
                  onPressed: () => search(),
                ),
              ),
            ),
            const SizedBox(height: 8),
            DropdownButtonFormField<String?>(
              initialValue: language,
              decoration: const InputDecoration(labelText: 'Language filter'),
              items: const [
                DropdownMenuItem(value: null, child: Text('Any language')),
                DropdownMenuItem(value: 'en', child: Text('English')),
                DropdownMenuItem(value: 'ar', child: Text('Arabic')),
                DropdownMenuItem(value: 'fr', child: Text('French')),
                DropdownMenuItem(value: 'es', child: Text('Spanish')),
              ],
              onChanged: (v) {
                language = v;
                search();
              },
            ),
          ],
        ),
      ),
      if (loading) const LinearProgressIndicator(),
      if (error != null)
        Expanded(
          child: _Empty(
            icon: Icons.cloud_off,
            title: 'Could not load books',
            subtitle: error!,
            action: TextButton(
              onPressed: () => search(),
              child: const Text('Retry'),
            ),
          ),
        ),
      if (!loading && error == null && page == null)
        Expanded(
          child: _Empty(
            icon: Icons.menu_book,
            title: 'Discover public-domain books',
            subtitle: 'Search live Project Gutenberg metadata via Gutendex.',
          ),
        ),
      if (page != null && error == null)
        Expanded(
          child: ListView(
            children: [
              if (page!.books.isEmpty)
                const ListTile(title: Text('No books match this search.')),
              ...page!.books.map(
                (book) => ListTile(
                  leading: const Icon(Icons.book_outlined),
                  title: Text(book.title),
                  subtitle: Text(
                    '${book.authors.join(', ')}\n${book.languages.join(', ')} · ${book.subjects.take(2).join(', ')}',
                  ),
                  isThreeLine: true,
                  trailing: book.downloadCount == null
                      ? null
                      : Text('${book.downloadCount} downloads'),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    TextButton(
                      onPressed: page!.previous == null
                          ? null
                          : () => search(next: page!.previous),
                      child: const Text('Previous'),
                    ),
                    TextButton(
                      onPressed: page!.next == null
                          ? null
                          : () => search(next: page!.next),
                      child: const Text('Next page'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ],
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({
    super.key,
    required this.mode,
    required this.onThemeChanged,
  });
  final ThemeMode mode;
  final ValueChanged<ThemeMode> onThemeChanged;
  @override
  Widget build(BuildContext context) => ListView(
    padding: const EdgeInsets.all(16),
    children: [
      Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
      const ListTile(
        title: Text('Appearance'),
        subtitle: Text('Theme is saved on this device.'),
      ),
      SegmentedButton<ThemeMode>(
        segments: const [
          ButtonSegment(value: ThemeMode.system, label: Text('System')),
          ButtonSegment(value: ThemeMode.light, label: Text('Light')),
          ButtonSegment(value: ThemeMode.dark, label: Text('Dark')),
        ],
        selected: {mode},
        onSelectionChanged: (values) => onThemeChanged(values.first),
      ),
      const Divider(),
      const ListTile(
        title: Text('Privacy'),
        subtitle: Text(
          'Study tasks and calculator history are stored locally. Book discovery sends search terms to the public Gutendex API; no API key is used.',
        ),
      ),
      const ListTile(
        title: Text('About vTools'),
        subtitle: Text(
          'A.J Labs · vTools 0.1.0 · Android application ID: com.ajlabs.vtools',
        ),
      ),
      const ListTile(
        title: Text('Implemented scope'),
        subtitle: Text(
          'Study task organizer, expression calculator, unit conversion, and live Gutendex book search. Device-media tools and remaining product modules are not included in this build.',
        ),
      ),
    ],
  );
}

class _Empty extends StatelessWidget {
  const _Empty({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.action,
  });
  final IconData icon;
  final String title, subtitle;
  final Widget? action;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(28),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 48, color: Theme.of(context).colorScheme.primary),
          const SizedBox(height: 12),
          Text(
            title,
            style: Theme.of(context).textTheme.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(subtitle, textAlign: TextAlign.center),
          ?action,
        ],
      ),
    ),
  );
}
