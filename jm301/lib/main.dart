import 'package:flutter/material.dart';
import 'package:google_generative_ai/google_generative_ai.dart';

import 'gemini_config.dart';

void main() => runApp(const TieBreakerApp());

class TieBreakerApp extends StatelessWidget {
  const TieBreakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: Colors.red,
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.red),
        useMaterial3: true,
        fontFamily: 'Roboto',
      ),
      home: const ComparisonScreen(),
    );
  }
}

class ComparisonItem {
  final String title;
  final String optionA;
  final String optionB;
  final String strengthA;
  final String weaknessA;
  final String strengthB;
  final String weaknessB;
  final String analysisA;
  final String analysisB;
  final int votesA;
  final int votesB;
  final IconData iconA;
  final IconData iconB;
  final Map<String, List<String>>? technicalSpecs;
  final List<String> prosA;
  final List<String> consA;
  final List<String> prosB;
  final List<String> consB;

  ComparisonItem({
    required this.title,
    required this.optionA,
    required this.optionB,
    required this.strengthA,
    required this.weaknessA,
    required this.strengthB,
    required this.weaknessB,
    required this.analysisA,
    required this.analysisB,
    required this.votesA,
    required this.votesB,
    required this.iconA,
    required this.iconB,
    this.technicalSpecs,
    required this.prosA,
    required this.consA,
    required this.prosB,
    required this.consB,
  });
}

class _ChatBubble {
  const _ChatBubble({required this.isUser, required this.text});

  final bool isUser;
  final String text;
}

class ComparisonScreen extends StatefulWidget {
  const ComparisonScreen({super.key});

  @override
  State<ComparisonScreen> createState() => _ComparisonScreenState();
}

class _ComparisonScreenState extends State<ComparisonScreen> with TickerProviderStateMixin {
  int _currentIndex = 0;
  String? _selectedOption;
  late TabController _tabController;
  final TextEditingController _chatController = TextEditingController();
  final ScrollController _chatScrollController = ScrollController();
  bool _chatSending = false;

  /// Separate conversation per battle (Laptop/Desktop, Jollibee/McDo, Adidas/Puma).
  late List<List<_ChatBubble>> _chatsPerBattle;

  final List<ComparisonItem> _items = [
    ComparisonItem(
      title: "Tech Battle",
      optionA: "Laptop",
      optionB: "Desktop",
      iconA: Icons.laptop,
      iconB: Icons.computer,
      strengthA: "Portability",
      weaknessA: "Overheating",
      strengthB: "High Performance",
      weaknessB: "High Electricity",
      analysisA: "Bibilhin ko ang Laptop dahil bilang IT student, kailangan ko ng flexibility.",
      analysisB: "Ito ang dapat mong bilhin kung habol mo ay long-term investment.",
      votesA: 65,
      votesB: 35,
      prosA: ["Dala mo kahit saan", "May built-in battery", "Space-saver"],
      consA: ["Mahal i-repair", "Limited upgrade options", "Madaling uminit"],
      prosB: ["Madaling i-upgrade", "Mas mabilis sa gaming/render", "Mura ang parts"],
      consB: ["Hindi nadadala sa labas", "Malakas sa kuryente", "Maraming cables"],
      technicalSpecs: {
        "Processor": ["Core i5/i7 (Mobile)", "Core i5/i7 (Desktop)"],
        "Memory": ["8GB/16GB (Soldered)", "16GB/32GB+ (Modular)"],
      },
    ),
    ComparisonItem(
      title: "Fast Food Wars",
      optionA: "Jollibee",
      optionB: "McDo",
      iconA: Icons.fastfood,
      iconB: Icons.restaurant,
      strengthA: "Filipino Sweetness",
      weaknessA: "Long Lines",
      strengthB: "Iconic Fries",
      weaknessB: "Generic Chicken",
      analysisA: "Sa panlasang Pinoy, Jollibee ang hari.",
      analysisB: "McDo ang go-to kapag midnight cravings.",
      votesA: 80,
      votesB: 20,
      prosA: ["The best Chickenjoy", "Panlasang Pinoy (Sweet)", "Family favorite"],
      consA: ["Laging mahaba ang pila", "Minsan inconsistent ang size", "Limited healthy options"],
      prosB: ["World-class Fries", "Consistent ang lasa", "Mabilis ang service"],
      consB: ["Boring ang manok", "Maliit ang rice servings", "Medyo maalat"],
    ),
    ComparisonItem(
      title: "Sneaker Battle",
      optionA: "Adidas",
      optionB: "Puma",
      iconA: Icons.directions_run,
      iconB: Icons.pets,
      strengthA: "Boost Tech",
      weaknessA: "Yellowing Soles",
      strengthB: "Retro Style",
      weaknessB: "Narrow Fit",
      analysisA: "Adidas is king of comfort.",
      analysisB: "Puma is the king of street style.",
      votesA: 55,
      votesB: 45,
      prosA: ["Pinaka-comfy (Boost)", "Kahit anong porma bagay", "Maraming hype release"],
      consA: ["Naninilaw ang swelas", "Mahal ang retail price", "Mabilis mapudpod"],
      prosB: ["Affordable pricing", "Vintage/Retro aesthetic", "Solid build quality"],
      consB: ["Masyadong makitid (Narrow)", "Kaunti lang ang hype", "Mabigat ang ibang model"],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
    _chatsPerBattle = List.generate(_items.length, (_) => <_ChatBubble>[]);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _chatController.dispose();
    _chatScrollController.dispose();
    super.dispose();
  }

  GenerativeModel _geminiModel({String? modelName}) {
    return GenerativeModel(
      model: modelName ?? GeminiConfig.primaryModelName,
      apiKey: GeminiConfig.apiKey,
      systemInstruction: Content.system(
        'You are "Pinoy Tie-Breaker Bot", a friendly assistant. '
        'Answer in Taglish or Filipino when it fits the user. '
        'Answer about the current battle options shown to the user. '
        'Do not invent medical or legal claims. '
        'Be concise, helpful, and compare the two options fairly using the facts given.',
      ),
    );
  }

  String _itemContextBlock(ComparisonItem item) {
    final specs = item.technicalSpecs;
    final specsLine = specs == null || specs.isEmpty
        ? ''
        : '\nTechnical notes:\n${specs.entries.map((e) => '- ${e.key}: ${e.value.join(" / ")}').join("\n")}';
    return '''
Battle: ${item.title}
Option A — ${item.optionA}: strength "${item.strengthA}", weakness "${item.weaknessA}".
  Pros: ${item.prosA.join('; ')}
  Cons: ${item.consA.join('; ')}
Option B — ${item.optionB}: strength "${item.strengthB}", weakness "${item.weaknessB}".
  Pros: ${item.prosB.join('; ')}
  Cons: ${item.consB.join('; ')}$specsLine
Sample community poll: ${item.optionA} ${item.votesA}% vs ${item.optionB} ${item.votesB}%.
User's current pick (if any): ${_selectedOption == null ? 'not chosen yet' : (_selectedOption == 'A' ? item.optionA : item.optionB)}
''';
  }

  Future<void> _sendChatMessage() async {
    final text = _chatController.text.trim();
    if (text.isEmpty || _chatSending) return;

    final item = _items[_currentIndex];
    final history = _chatsPerBattle[_currentIndex];

    setState(() {
      history.add(_ChatBubble(isUser: true, text: text));
      _chatController.clear();
      _chatSending = true;
    });
    _scrollChatToEnd();

    final transcript = StringBuffer()
      ..writeln(_itemContextBlock(item))
      ..writeln('Conversation so far:');
    for (final m in history) {
      transcript.writeln(m.isUser ? 'User: ${m.text}' : 'Assistant: ${m.text}');
    }
    transcript.writeln('Reply as Assistant to the last User message only:');

    try {
      final model = _geminiModel();
      final response = await model.generateContent([Content.text(transcript.toString())]);
      final reply = response.text?.trim() ?? 'Walang sagot mula sa AI. Subukan ulit.';
      if (!mounted) return;
      setState(() {
        history.add(_ChatBubble(isUser: false, text: reply));
        _chatSending = false;
      });
    } catch (e) {
      if (!mounted) return;

      final err = e.toString().toLowerCase();
      final is503 = err.contains('503') || err.contains('unavailable');

      // Minimal fix for temporary model issues: retry using fallback model.
      if (is503) {
        try {
          final fallbackModel = _geminiModel(modelName: GeminiConfig.fallbackModelName);
          final response = await fallbackModel.generateContent([Content.text(transcript.toString())]);
          final reply = response.text?.trim() ?? 'Walang sagot mula sa AI. Subukan ulit.';
          if (!mounted) return;
          setState(() {
            history.add(_ChatBubble(isUser: false, text: reply));
            _chatSending = false;
          });
          _scrollChatToEnd();
          return;
        } catch (_) {
          // fall through to showing the original error below
        }
      }

      setState(() {
        history.add(
          _ChatBubble(
            isUser: false,
            text: 'Error: $e',
          ),
        );
        _chatSending = false;
      });
    }
    _scrollChatToEnd();
  }

  void _scrollChatToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_chatScrollController.hasClients) return;
      _chatScrollController.animateTo(
        _chatScrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    var item = _items[_currentIndex];
    return Scaffold(
      appBar: AppBar(
        title: const Text("Pinoy Tie-Breaker Pro"),
        centerTitle: true,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabs: const [
            Tab(text: "Comparison"),
            Tab(text: "AI Analysis"),
            Tab(text: "AI Chat"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _buildComparisonTab(item),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: _buildAnalysisTab(item),
          ),
          _buildChatTab(item),
        ],
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(15),
        child: ElevatedButton.icon(
          onPressed: () => setState(() {
            _currentIndex = (_currentIndex + 1) % _items.length;
            _selectedOption = null;
          }),
          icon: const Icon(Icons.skip_next),
          label: const Text("Next Battle"),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.redAccent,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 50),
          ),
        ),
      ),
    );
  }

  Widget _buildComparisonTab(ComparisonItem item) {
    return Column(
      children: [
        Text(item.title, style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        const SizedBox(height: 20),
        Row(
          children: [
            Expanded(
              child: _buildChoiceCard(
                item.optionA,
                item.iconA,
                _selectedOption == 'A',
                () => setState(() => _selectedOption = 'A'),
              ),
            ),
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: Text("VS"),
            ),
            Expanded(
              child: _buildChoiceCard(
                item.optionB,
                item.iconB,
                _selectedOption == 'B',
                () => setState(() => _selectedOption = 'B'),
              ),
            ),
          ],
        ),
        if (_selectedOption != null) ...[
          const SizedBox(height: 25),
          _buildProsConsSection(item),
          const SizedBox(height: 25),
          _buildVoteGraph(item),
        ] else ...[
          const SizedBox(height: 50),
          const Opacity(opacity: 0.5, child: Text("Tap an icon to see Pros and Cons")),
        ],
        const SizedBox(height: 16),
        const Row(
          children: [
            Icon(Icons.chat_bubble_outline, size: 18, color: Colors.purple),
            SizedBox(width: 8),
            Expanded(
              child: Text(
                'AI Chat bot per battle. Ask about the two options on this screen.',
                style: TextStyle(fontSize: 12, height: 1.3),
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildProsConsSection(ComparisonItem item) {
    List<String> pros = _selectedOption == 'A' ? item.prosA : item.prosB;
    List<String> cons = _selectedOption == 'A' ? item.consA : item.consB;

    return Column(
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(child: _buildListCard("Pros (Kalamangan)", pros, Colors.green)),
            const SizedBox(width: 10),
            Expanded(child: _buildListCard("Cons (Kahinaan)", cons, Colors.red)),
          ],
        ),
      ],
    );
  }

  Widget _buildListCard(String title, List<String> list, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: color, fontSize: 14)),
          const Divider(),
          ...list.map(
            (e) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Text("• $e", style: const TextStyle(fontSize: 12)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalysisTab(ComparisonItem item) {
    if (_selectedOption == null) {
      return const Center(
        child: Text("Select an option first! (Puwede ring diretso sa AI Chat tab.)"),
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildAnalysisBox(
          'Quick take: pumunta sa AI Chat tab para kumausap ng live AI tungkol sa ${item.optionA} vs ${item.optionB}.',
          color: Colors.purple[50]!,
          icon: Icons.smart_toy,
        ),
        const SizedBox(height: 20),
        _buildAnalysisBox(
          _selectedOption == 'A' ? item.analysisA : item.analysisB,
          color: Colors.blue[50]!,
          icon: Icons.person,
        ),
      ],
    );
  }

  Widget _buildAnalysisBox(String text, {required Color color, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(15)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20),
          const SizedBox(width: 10),
          Expanded(child: Text(text, style: const TextStyle(height: 1.5))),
        ],
      ),
    );
  }

  Widget _buildChatTab(ComparisonItem item) {
    final history = _chatsPerBattle[_currentIndex];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '${item.title}: ${item.optionA} vs ${item.optionB}',
            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 6),
          Text(
            'Tanungin ang AI tungkol sa dalawang options. Iba-iba ang chat history per battle.',
            style: TextStyle(fontSize: 12, color: Colors.grey[700]),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: Colors.grey[100],
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.grey[300]!),
              ),
              child: history.isEmpty
                  ? Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          'Magsimula ng tanong — hal. "Ano mas OK: ${item.optionA} o ${item.optionB}?"',
                          textAlign: TextAlign.center,
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                      ),
                    )
                  : ListView.builder(
                      controller: _chatScrollController,
                      padding: const EdgeInsets.all(12),
                      itemCount: history.length + (_chatSending ? 1 : 0),
                      itemBuilder: (context, i) {
                        if (_chatSending && i == history.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 8),
                            child: Row(
                              children: [
                                SizedBox(
                                  width: 18,
                                  height: 18,
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                                SizedBox(width: 12),
                                Text('AI sumasagot…', style: TextStyle(fontSize: 12)),
                              ],
                            ),
                          );
                        }
                        final m = history[i];
                        return Align(
                          alignment: m.isUser ? Alignment.centerRight : Alignment.centerLeft,
                          child: Container(
                            margin: const EdgeInsets.only(bottom: 10),
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            constraints: BoxConstraints(maxWidth: MediaQuery.sizeOf(context).width * 0.82),
                            decoration: BoxDecoration(
                              color: m.isUser ? Colors.red[100] : Colors.white,
                              borderRadius: BorderRadius.circular(14).copyWith(
                                bottomRight: m.isUser ? const Radius.circular(4) : null,
                                bottomLeft: m.isUser ? null : const Radius.circular(4),
                              ),
                              border: Border.all(
                                color: m.isUser ? Colors.red[200]! : Colors.grey[300]!,
                              ),
                            ),
                            child: Text(
                              m.text,
                              style: const TextStyle(height: 1.35, fontSize: 14),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: TextField(
                  controller: _chatController,
                  minLines: 1,
                  maxLines: 4,
                  textInputAction: TextInputAction.send,
                  onSubmitted: (_) => _sendChatMessage(),
                  decoration: InputDecoration(
                    hintText: 'Mag-type ng tanong…',
                    filled: true,
                    fillColor: Colors.white,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              FilledButton(
                onPressed: _chatSending ? null : _sendChatMessage,
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Icon(Icons.send),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildVoteGraph(ComparisonItem item) {
    return Column(
      children: [
        _barRow(item.optionA, item.votesA, Colors.blue),
        const SizedBox(height: 10),
        _barRow(item.optionB, item.votesB, Colors.orange),
      ],
    );
  }

  Widget _barRow(String label, int pct, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "$label ($pct%)",
          style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 4),
        Container(
          height: 8,
          width: double.infinity,
          decoration: BoxDecoration(
            color: Colors.grey[200],
            borderRadius: BorderRadius.circular(4),
          ),
          child: FractionallySizedBox(
            alignment: Alignment.centerLeft,
            widthFactor: pct / 100,
            child: Container(
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildChoiceCard(String label, IconData icon, bool isSelected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: isSelected ? Colors.red[50] : Colors.white,
          border: Border.all(
            color: isSelected ? Colors.red : Colors.grey[300]!,
            width: 2,
          ),
          borderRadius: BorderRadius.circular(15),
        ),
        child: Column(
          children: [
            Icon(icon, size: 30, color: isSelected ? Colors.red : Colors.grey),
            const SizedBox(height: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 14,
                fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
