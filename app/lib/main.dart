import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(NotesApp(prefs: prefs));
}

class Note {
  Note({required this.id, required this.title, required this.body,
    required this.color, required this.updatedAt, this.pinned = false});
  final String id;
  String title;
  String body;
  int color;
  DateTime updatedAt;
  bool pinned;

  Map<String, dynamic> toJson() => {
    'id': id, 'title': title, 'body': body, 'color': color,
    'updatedAt': updatedAt.toIso8601String(), 'pinned': pinned,
  };

  factory Note.fromJson(Map<String, dynamic> json) => Note(
    id: json['id'], title: json['title'] ?? '', body: json['body'] ?? '',
    color: json['color'] ?? 0xFFEDE7F6,
    updatedAt: DateTime.tryParse(json['updatedAt'] ?? '') ?? DateTime.now(),
    pinned: json['pinned'] ?? false,
  );
}

class NotesApp extends StatefulWidget {
  const NotesApp({super.key, required this.prefs});
  final SharedPreferences prefs;
  @override
  State<NotesApp> createState() => _NotesAppState();
}

class _NotesAppState extends State<NotesApp> {
  late List<Note> notes;
  late int seedColor;
  late bool darkMode;
  late bool barAtTop;
  late double cornerRadius;

  @override
  void initState() {
    super.initState();
    final raw = widget.prefs.getString('notes');
    notes = raw == null ? _starterNotes() :
      (jsonDecode(raw) as List).map((e) => Note.fromJson(e)).toList();
    seedColor = widget.prefs.getInt('seedColor') ?? 0xFF168BFF;
    darkMode = widget.prefs.getBool('darkMode') ?? true;
    barAtTop = widget.prefs.getBool('barAtTop') ?? false;
    cornerRadius = widget.prefs.getDouble('cornerRadius') ?? 22;
  }

  List<Note> _starterNotes() => [
    Note(id: '1', title: 'Project Ideas', body: 'Add reminders\nShare notes\nWidgets',
      color: 0xFF173B66, updatedAt: DateTime.now(), pinned: true),
    Note(id: '2', title: 'Groceries', body: 'Milk\nEggs\nBread',
      color: 0xFF65402F, updatedAt: DateTime.now()),
    Note(id: '3', title: 'Meeting Notes', body: 'Discussed next steps for the launch.',
      color: 0xFF174E5A, updatedAt: DateTime.now()),
    Note(id: '4', title: 'Travel Plan', body: 'Book tickets and hotel for the trip.',
      color: 0xFF57334F, updatedAt: DateTime.now()),
  ];

  Future<void> persist() async {
    await widget.prefs.setString('notes', jsonEncode(notes.map((n) => n.toJson()).toList()));
    await widget.prefs.setInt('seedColor', seedColor);
    await widget.prefs.setBool('darkMode', darkMode);
    await widget.prefs.setBool('barAtTop', barAtTop);
    await widget.prefs.setDouble('cornerRadius', cornerRadius);
  }

  void update(VoidCallback fn) { setState(fn); persist(); }

  @override
  Widget build(BuildContext context) {
    final scheme = ColorScheme.fromSeed(seedColor: Color(seedColor),
      brightness: darkMode ? Brightness.dark : Brightness.light)
      .copyWith(secondary: const Color(0xFFFF963D), tertiary: const Color(0xFFFF5C9A));
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Notes',
      theme: ThemeData(useMaterial3: true, colorScheme: scheme,
        scaffoldBackgroundColor: const Color(0xFF07152F),
        cardTheme: CardThemeData(
          elevation: 0,
          color: const Color(0xCC102B50),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(cornerRadius),
            side: const BorderSide(color: Color(0x668AD7FF), width: 1),
          ),
        ),
        appBarTheme: AppBarTheme(backgroundColor: scheme.surface,
          foregroundColor: scheme.onSurface, centerTitle: false),
        floatingActionButtonTheme: FloatingActionButtonThemeData(
          backgroundColor: scheme.primary, foregroundColor: scheme.onPrimary)),
      home: MainShell(notes: notes, barAtTop: barAtTop, cornerRadius: cornerRadius,
        onSave: (n) => update(() { final i = notes.indexWhere((x) => x.id == n.id);
          if (i < 0) { notes.insert(0, n); } else { notes[i] = n; } }),
        onDelete: (n) => update(() => notes.removeWhere((x) => x.id == n.id)),
        onPin: (n) => update(() => n.pinned = !n.pinned),
        darkMode: darkMode, seedColor: seedColor,
        onSettings: (top, dark, color, radius) => update(() {
          barAtTop = top; darkMode = dark; seedColor = color; cornerRadius = radius;
        })),
    );
  }
}

class MainShell extends StatefulWidget {
  const MainShell({super.key, required this.notes, required this.barAtTop,
    required this.cornerRadius, required this.onSave, required this.onDelete,
    required this.onPin, required this.darkMode, required this.seedColor,
    required this.onSettings});
  final List<Note> notes;
  final bool barAtTop, darkMode;
  final int seedColor;
  final double cornerRadius;
  final ValueChanged<Note> onSave, onDelete, onPin;
  final Function(bool, bool, int, double) onSettings;

  @override
  State<MainShell> createState() => _MainShellState();
}

class _MainShellState extends State<MainShell> {
  int tab = 0;
  String query = '';

  @override
  Widget build(BuildContext context) {
    final pages = [
      NotesPage(notes: widget.notes, query: query, onQuery: (v) => setState(() => query = v),
        onEdit: edit, onPin: widget.onPin),
      NotesPage(notes: widget.notes.where((n) => n.pinned).toList(), query: query,
        onQuery: (v) => setState(() => query = v), onEdit: edit, onPin: widget.onPin),
      SettingsPage(barAtTop: widget.barAtTop, darkMode: widget.darkMode,
        seedColor: widget.seedColor, cornerRadius: widget.cornerRadius,
        onChanged: widget.onSettings),
    ];
    final nav = NavigationBar(selectedIndex: tab,
      onDestinationSelected: (i) => setState(() => tab = i),
      destinations: const [
        NavigationDestination(icon: Icon(Icons.notes_outlined), selectedIcon: Icon(Icons.notes), label: 'Notes'),
        NavigationDestination(icon: Icon(Icons.bookmark_border), selectedIcon: Icon(Icons.bookmark), label: 'Saved'),
        NavigationDestination(icon: Icon(Icons.settings_outlined), selectedIcon: Icon(Icons.settings), label: 'Settings'),
      ]);
    return Scaffold(
      appBar: tab == 0 ? AppBar(title: const Text('Notes'),
        actions: [IconButton(icon: const Icon(Icons.search), onPressed: () async {
          final value = await showSearch<String>(context: context, delegate: NoteSearchDelegate(widget.notes));
          if (value != null) setState(() => query = value);
        })]) : null,
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft, end: Alignment.bottomRight,
            colors: [Color(0xFF07152F), Color(0xFF123C70), Color(0xFF311F4B)],
          ),
        ),
        child: Column(children: [
          if (widget.barAtTop) nav,
          Expanded(child: IndexedStack(index: tab, children: pages)),
          if (!widget.barAtTop) nav,
        ]),
      ),
      floatingActionButton: tab == 0 ? FloatingActionButton(
        onPressed: () => edit(null), child: const Icon(Icons.add)) : null,
    );
  }

  Future<void> edit(Note? note) async {
    final result = await Navigator.push<Note>(context, MaterialPageRoute(
      builder: (_) => NoteEditor(note: note)));
    if (result != null) widget.onSave(result);
  }
}

class NotesPage extends StatelessWidget {
  const NotesPage({super.key, required this.notes, required this.query,
    required this.onQuery, required this.onEdit, required this.onPin});
  final List<Note> notes;
  final String query;
  final ValueChanged<String> onQuery;
  final ValueChanged<Note?> onEdit;
  final ValueChanged<Note> onPin;

  @override
  Widget build(BuildContext context) {
    final filtered = notes.where((n) =>
      ('${n.title} ${n.body}').toLowerCase().contains(query.toLowerCase())).toList()
      ..sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0));
    if (filtered.isEmpty) return const Center(child: Text('No notes yet. Tap + to create one.'));
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 88),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2, crossAxisSpacing: 12, mainAxisSpacing: 12,
        childAspectRatio: .88),
      itemCount: filtered.length,
      itemBuilder: (context, i) {
        final n = filtered[i];
        return InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => onEdit(n),
          child: Card(color: Color(n.color).withValues(alpha: .72),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
            side: const BorderSide(color: Color(0x8896DFFF), width: 1),
          ),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(n.title.isEmpty ? 'Untitled' : n.title,
                maxLines: 2, overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700, color: Colors.white))),
                IconButton(padding: EdgeInsets.zero, constraints: const BoxConstraints(),
                  icon: Icon(n.pinned ? Icons.push_pin : Icons.push_pin_outlined, size: 19),
                  onPressed: () => onPin(n))]),
              const SizedBox(height: 8),
              Expanded(child: Text(n.body, maxLines: 7, overflow: TextOverflow.ellipsis,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.white.withValues(alpha: .92)))),
              Text('${n.updatedAt.day}/${n.updatedAt.month}/${n.updatedAt.year}',
                style: Theme.of(context).textTheme.labelSmall?.copyWith(color: Colors.white70),
          )]),
          )),
        );
      },
    );
  }
}

class NoteEditor extends StatefulWidget {
  const NoteEditor({super.key, this.note});
  final Note? note;
  @override
  State<NoteEditor> createState() => _NoteEditorState();
}

class _NoteEditorState extends State<NoteEditor> {
  late final title = TextEditingController(text: widget.note?.title ?? '');
  late final body = TextEditingController(text: widget.note?.body ?? '');
  int color = 0xFFEDE7F6;
  final colors = const [0xFF173B66, 0xFF65402F, 0xFF174E5A, 0xFF57334F, 0xFF203D72];

  @override
  void initState() { super.initState(); color = widget.note?.color ?? colors.first; }

  @override
  void dispose() { title.dispose(); body.dispose(); super.dispose(); }

  void save() {
    final t = title.text.trim(), b = body.text.trim();
    if (t.isEmpty && b.isEmpty) { Navigator.pop(context); return; }
    Navigator.pop(context, Note(id: widget.note?.id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      title: t, body: b, color: color, updatedAt: DateTime.now(), pinned: widget.note?.pinned ?? false));
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(leading: const BackButton(), title: Text(widget.note == null ? 'New note' : 'Edit note'),
      actions: [IconButton(onPressed: save, icon: const Icon(Icons.check))]),
    body: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
      TextField(controller: title, style: Theme.of(context).textTheme.headlineSmall,
        decoration: const InputDecoration(hintText: 'Title', border: InputBorder.none)),
      Expanded(child: TextField(controller: body, expands: true, maxLines: null,
        textAlignVertical: TextAlignVertical.top,
        decoration: const InputDecoration(hintText: 'Start writing...', border: InputBorder.none))),
      Row(children: [const Text('Note color'), const SizedBox(width: 12),
        ...colors.map((c) => GestureDetector(onTap: () => setState(() => color = c),
          child: Container(margin: const EdgeInsets.only(right: 10), width: 28, height: 28,
            decoration: BoxDecoration(color: Color(c), shape: BoxShape.circle,
              border: Border.all(color: color == c ? Theme.of(context).colorScheme.primary : Colors.transparent, width: 2)))))]),
      const SizedBox(height: 12),
    ])),
  );
}

class SettingsPage extends StatelessWidget {
  const SettingsPage({super.key, required this.barAtTop, required this.darkMode,
    required this.seedColor, required this.cornerRadius, required this.onChanged});
  final bool barAtTop, darkMode;
  final int seedColor;
  final double cornerRadius;
  final Function(bool, bool, int, double) onChanged;
  static const palette = [0xFF168BFF, 0xFF00B8D9, 0xFFFF963D, 0xFFFF5C9A, 0xFF7657FF, 0xFF14B8A6];

  @override
  Widget build(BuildContext context) => ListView(padding: const EdgeInsets.all(16), children: [
    Text('Settings', style: Theme.of(context).textTheme.headlineMedium),
    const SizedBox(height: 16),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Appearance', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      SegmentedButton<bool>(segments: const [
        ButtonSegment(value: false, label: Text('Light'), icon: Icon(Icons.light_mode)),
        ButtonSegment(value: true, label: Text('Dark'), icon: Icon(Icons.dark_mode)),
      ], selected: {darkMode}, onSelectionChanged: (v) => onChanged(barAtTop, v.first, seedColor, cornerRadius)),
      const SizedBox(height: 18),
      const Text('Primary color'),
      const SizedBox(height: 10),
      Wrap(spacing: 12, children: palette.map((c) => GestureDetector(
        onTap: () => onChanged(barAtTop, darkMode, c, cornerRadius),
        child: CircleAvatar(radius: 17, backgroundColor: Color(c),
          child: seedColor == c ? const Icon(Icons.check, color: Colors.white, size: 18) : null))).toList()),
      const SizedBox(height: 18),
      Text('Card corner radius · ${cornerRadius.round()}'),
      Slider(min: 8, max: 30, value: cornerRadius,
        onChanged: (v) => onChanged(barAtTop, darkMode, seedColor, v)),
    ]))),
    const SizedBox(height: 12),
    Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('Layout', style: Theme.of(context).textTheme.titleLarge),
      const SizedBox(height: 12),
      const Text('Attach this bar to'),
      const SizedBox(height: 8),
      SegmentedButton<bool>(segments: const [
        ButtonSegment(value: false, label: Text('Bottom'), icon: Icon(Icons.vertical_align_bottom)),
        ButtonSegment(value: true, label: Text('Top'), icon: Icon(Icons.vertical_align_top)),
      ], selected: {barAtTop}, onSelectionChanged: (v) => onChanged(v.first, darkMode, seedColor, cornerRadius)),
      const SizedBox(height: 8),
      Text('Move the Notes / Saved / Settings navigation bar to the ${barAtTop ? 'top' : 'bottom'} of the screen.',
        style: Theme.of(context).textTheme.bodySmall),
    ]))),
    const SizedBox(height: 12),
    const Card(child: ListTile(leading: Icon(Icons.info_outline), title: Text('Flutter Notes'),
      subtitle: Text('A simple, customizable note-taking app. Notes and preferences are stored on this device.'))),
  ]);
}

class NoteSearchDelegate extends SearchDelegate<String> {
  NoteSearchDelegate(this.notes);
  final List<Note> notes;
  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(onPressed: () => query = '', icon: const Icon(Icons.clear))];
  @override
  Widget? buildLeading(BuildContext context) => BackButton(onPressed: () => close(context, query));
  @override
  Widget buildResults(BuildContext context) => _results(context);
  @override
  Widget buildSuggestions(BuildContext context) => _results(context);
  Widget _results(BuildContext context) {
    final matches = notes.where((n) => ('${n.title} ${n.body}').toLowerCase().contains(query.toLowerCase())).toList();
    return ListView(children: matches.map((n) => ListTile(title: Text(n.title), subtitle: Text(n.body, maxLines: 1),
      onTap: () => close(context, query))).toList());
  }
}
