class PairItem {
  final String left, right;
  PairItem(this.left, this.right);
  factory PairItem.fromJson(Map<String, dynamic> j) => PairItem(j['left'], j['right']);
  Map<String, dynamic> toJson() => {'left': left, 'right': right};
}

class Question {
  /// reorder | match_pairs | fill_code | multiple_choice | categorize | multi_select | lab | show_output | route_predict | topology_drag
  final String type;
  final String prompt, explanation;
  final List<String> items, options;
  final List<int> correctOrder;
  final List<PairItem> pairs;
  final String template, correctAnswer;

  /// multi_select: every correct option ("Choose two" = 2 entries).
  final List<String> correctAnswers;

  /// lab: the whole "lab" object, kept raw so new lab fields never break old files.
  final Map<String, dynamic> lab;

  /// The whole raw JSON of the question: show_output / route_predict / topology_drag read their extra fields here.
  final Map<String, dynamic> raw;

  Question({
    required this.type,
    required this.prompt,
    required this.explanation,
    this.items = const [],
    this.options = const [],
    this.correctOrder = const [],
    this.pairs = const [],
    this.template = '',
    this.correctAnswer = '',
    this.correctAnswers = const [],
    this.lab = const <String, dynamic>{},
    this.raw = const <String, dynamic>{},
  });

  factory Question.fromJson(Map<String, dynamic> j) => Question(
        type: j['type'],
        prompt: j['prompt'] ?? '',
        explanation: j['explanation'] ?? '',
        items: List<String>.from(j['items'] ?? []),
        options: List<String>.from(j['options'] ?? []),
        correctOrder: List<int>.from(j['correct_order'] ?? []),
        pairs: (j['pairs'] as List? ?? []).map((e) => PairItem.fromJson(Map<String, dynamic>.from(e))).toList(),
        template: j['template'] ?? '',
        correctAnswer: '${j['correct_answer'] ?? ''}',
        correctAnswers: (j['correct_answers'] as List? ?? []).map((e) => '$e').toList(),
        lab: j['lab'] is Map ? Map<String, dynamic>.from(j['lab'] as Map) : const <String, dynamic>{},
        raw: Map<String, dynamic>.from(j),
      );

  /// Thẻ lesson liên quan tới câu này (field tùy chọn "lesson_ref", 1 = thẻ đầu tiên). null = không khai báo.
  int? get lessonRef {
    final v = raw['lesson_ref'];
    final n = v is num ? v.toInt() : int.tryParse('$v');
    return (n != null && n >= 1) ? n : null;
  }

  /// Có nội dung tiếng Anh tùy chọn (prompt_en, explanation_en, options_en, items_en, pairs_en, template_en)?
  bool get hasEn =>
      raw.containsKey('prompt_en') ||
      raw.containsKey('explanation_en') ||
      raw.containsKey('options_en') ||
      raw.containsKey('items_en') ||
      raw.containsKey('pairs_en') ||
      raw.containsKey('template_en');

  /// Bản tiếng Anh của câu hỏi. Trường nào không có bản _en (hoặc sai độ dài) thì giữ tiếng Việt.
  /// Các danh sách _en phải CÙNG THỨ TỰ với bản gốc; đáp án đúng tự suy ra theo vị trí.
  Question toEn() {
    if (!hasEn) return this;
    List<String> strs(String k) => ((raw[k] as List?) ?? const []).map((e) => '$e').toList();
    String one(String k, String d) {
      final v = '${raw[k] ?? ''}'.trim();
      return v.isEmpty ? d : v;
    }

    final oEn = strs('options_en');
    final useOpt = oEn.isNotEmpty && oEn.length == options.length;
    String mapOne(String a) {
      final i = options.indexOf(a);
      return (useOpt && i >= 0) ? oEn[i] : a;
    }

    final iEn = strs('items_en');
    final useItems = iEn.isNotEmpty && iEn.length == items.length;
    var pEn = pairs;
    try {
      final pr = raw['pairs_en'];
      if (pr is List && pr.isNotEmpty && pr.length == pairs.length) {
        pEn = pr.map((e) => PairItem.fromJson(Map<String, dynamic>.from(e))).toList();
      }
    } catch (_) {}
    return Question(
      type: type,
      prompt: one('prompt_en', prompt),
      explanation: one('explanation_en', explanation),
      items: useItems ? iEn : items,
      options: useOpt ? oEn : options,
      correctOrder: correctOrder,
      pairs: pEn,
      template: one('template_en', template),
      correctAnswer: mapOne(correctAnswer),
      correctAnswers: correctAnswers.map(mapOne).toList(),
      lab: lab,
      raw: raw,
    );
  }

  Map<String, dynamic> toJson() => {
        ...raw,
        'type': type,
        'prompt': prompt,
        'explanation': explanation,
        'items': items,
        'options': options,
        'correct_order': correctOrder,
        'pairs': pairs.map((e) => e.toJson()).toList(),
        'template': template,
        'correct_answer': correctAnswer,
        'correct_answers': correctAnswers,
        'lab': lab,
      };
}

/// One swipeable lesson card. Kept as a raw map so new card types never break old files.
/// type: text | flow | code | compare | tip | warn | diagram
class LessonCard {
  final Map<String, dynamic> m;
  LessonCard(this.m);
  String _s(String k) => (m[k] ?? '').toString();
  String get type => m['type'] == null ? 'text' : m['type'].toString();
  String get title => _s('title');
  String get body => _s('body');
  String get code => _s('code');
  String get note => _s('note');
  List<String> get bullets => ((m['bullets'] as List?) ?? const []).map((e) => '$e').toList();
  List<String> get headers => ((m['headers'] as List?) ?? const []).map((e) => '$e').toList();
  List<List<String>> get rows =>
      ((m['rows'] as List?) ?? const []).map((r) => (r as List).map((e) => '$e').toList()).toList();
  // steps: ["text", ...] or [{"who": "Edge node", "do": "gui Map-Request"}, ...]
  List<MapEntry<String, String>> get steps => ((m['steps'] as List?) ?? const []).map((e) {
        if (e is Map) return MapEntry<String, String>('${e['who'] ?? ''}', '${e['do'] ?? e['text'] ?? ''}');
        return MapEntry<String, String>('', '$e');
      }).toList();
  Map<String, dynamic> toJson() => m;
}

class GlossaryItem {
  final String term, def, cmd, tag;
  GlossaryItem({required this.term, required this.def, this.cmd = '', this.tag = ''});
  factory GlossaryItem.fromJson(Map<String, dynamic> j) => GlossaryItem(
        term: '${j['term'] ?? ''}',
        def: '${j['def'] ?? ''}',
        cmd: '${j['cmd'] ?? ''}',
        tag: '${j['tag'] ?? ''}',
      );
  Map<String, dynamic> toJson() => {'term': term, 'def': def, 'cmd': cmd, 'tag': tag};
}

class CourseNode {
  final String id, title, icon;
  final List<Question> questions;
  final List<LessonCard> lesson;

  /// "extends": true = this node adds its questions/lesson cards to the node with the same node_id from another file.
  final bool extend;
  CourseNode({required this.id, required this.title, required this.icon, required this.questions, this.lesson = const [], this.extend = false});
  factory CourseNode.fromJson(Map<String, dynamic> j) => CourseNode(
        id: j['node_id'],
        title: j['node_title'],
        icon: j['icon'] ?? 'router.svg',
        questions: (j['questions'] as List? ?? []).map((e) => Question.fromJson(Map<String, dynamic>.from(e))).toList(),
        lesson: (j['lesson'] as List? ?? []).map((e) => LessonCard(Map<String, dynamic>.from(e))).toList(),
        extend: j['extends'] == true,
      );
  Map<String, dynamic> toJson() => {
        if (extend) 'extends': true,
        'node_id': id,
        'node_title': title,
        'icon': icon,
        'questions': questions.map((e) => e.toJson()).toList(),
        'lesson': lesson.map((e) => e.toJson()).toList(),
      };
}

class Chapter {
  final String id, title;
  final List<CourseNode> nodes;

  /// "extends": true = this chapter continues the chapter with the same chapter_id from another file.
  final bool extend;
  Chapter({required this.id, required this.title, required this.nodes, this.extend = false});
  factory Chapter.fromJson(Map<String, dynamic> j) => Chapter(
        id: j['chapter_id'],
        title: j['chapter_title'],
        nodes: (j['nodes'] as List? ?? []).map((e) => CourseNode.fromJson(Map<String, dynamic>.from(e))).toList(),
        extend: j['extends'] == true,
      );
  Map<String, dynamic> toJson() => {
        if (extend) 'extends': true,
        'chapter_id': id,
        'chapter_title': title,
        'nodes': nodes.map((e) => e.toJson()).toList(),
      };
}

class Course {
  final String id, title;
  final List<Chapter> chapters;
  final List<GlossaryItem> glossary;
  Course({required this.id, required this.title, required this.chapters, this.glossary = const []});
  factory Course.fromJson(Map<String, dynamic> j) => Course(
        id: '${j['course_id'] ?? 'course'}',
        title: '${j['course_title'] ?? 'Course'}',
        chapters: (j['chapters'] as List? ?? []).map((e) => Chapter.fromJson(Map<String, dynamic>.from(e))).toList(),
        glossary: (j['glossary'] as List? ?? []).map((e) => GlossaryItem.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
  Map<String, dynamic> toJson() => {
        'course_id': id,
        'course_title': title,
        'chapters': chapters.map((e) => e.toJson()).toList(),
        'glossary': glossary.map((e) => e.toJson()).toList(),
      };
  List<CourseNode> get allNodes => chapters.expand((c) => c.nodes).toList();
}

/// Folds "extends" chapters/nodes (from later files) into the chapters they continue.
/// Order-independent: normal chapters keep their place; extending chapters are applied afterwards, in list order.
/// An extending chapter whose chapter_id does not exist is kept as a normal chapter (appended at the end).
/// Questions of an extending node that already exist in the base node (same type + prompt) are skipped.
List<Chapter> foldChapters(List<Chapter> input) {
  final base = <Chapter>[];
  final at = <String, int>{};
  final ext = <Chapter>[];
  for (final ch in input) {
    if (ch.extend) {
      ext.add(ch);
    } else {
      at.putIfAbsent(ch.id, () => base.length);
      base.add(ch);
    }
  }
  if (ext.isEmpty) return input;
  for (final ch in ext) {
    final i = at[ch.id];
    if (i == null) {
      at[ch.id] = base.length;
      base.add(ch);
    } else {
      base[i] = _mergeChapter(base[i], ch);
    }
  }
  return base;
}

Chapter _mergeChapter(Chapter a, Chapter b) {
  final nodes = [...a.nodes];
  final idx = <String, int>{};
  for (var i = 0; i < nodes.length; i++) {
    idx.putIfAbsent(nodes[i].id, () => i);
  }
  for (final n in b.nodes) {
    final i = idx[n.id];
    if (n.extend && i != null) {
      final x = nodes[i];
      final keys = <String>{for (final q in x.questions) '${q.type}|${q.prompt}'};
      nodes[i] = CourseNode(
        id: x.id,
        title: x.title,
        icon: x.icon,
        questions: [...x.questions, ...n.questions.where((q) => keys.add('${q.type}|${q.prompt}'))],
        lesson: [...x.lesson, ...n.lesson],
        extend: x.extend,
      );
    } else {
      idx.putIfAbsent(n.id, () => nodes.length);
      nodes.add(n);
    }
  }
  return Chapter(id: a.id, title: a.title, nodes: nodes, extend: a.extend);
}
